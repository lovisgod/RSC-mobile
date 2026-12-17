import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/services/socket_service.dart';
import '../../../../core/storage/local_storage.dart';
import '../../../home/domain/repositories/home_repository.dart';
import '../../../profile/domain/entities/order_history_entity.dart';
import '../../../profile/domain/usecases/get_order_by_id_usecase.dart';
import '../../../profile/presentation/cubit/order_history_cubit.dart';
import '../../../profile/presentation/cubit/rating_prompt_cubit.dart';
import '../../domain/entities/order_event_entity.dart';
import '../../domain/entities/rider_location_entity.dart';
import '../../domain/usecases/stream_rider_location_usecase.dart';
import 'track_state.dart';

class TrackCubit extends Cubit<TrackState> {
  TrackCubit(
    this._orderHistoryCubit,
    this._getOrderByIdUseCase,
    this._homeRepository,
    this._socketService,
    this._streamRiderLocationUsecase,
    this._localStorage,
    this._ratingPromptCubit,
  ) : super(TrackState.empty()) {
    _socketService.isConnectedNotifier.addListener(_onSocketConnectionChanged);
  }

  final OrderHistoryCubit _orderHistoryCubit;
  final GetOrderByIdUseCase _getOrderByIdUseCase;
  final HomeRepository _homeRepository;
  final SocketService _socketService;
  final StreamRiderLocationUsecase _streamRiderLocationUsecase;
  final LocalStorage _localStorage;
  final RatingPromptCubit _ratingPromptCubit;

  /// Order currently subscribed to on the socket, if any.
  String? _trackedOrderId;
  Timer? _resetTimer;

  /// SSE fallback — runs only while the socket is disconnected, never
  /// alongside it.
  StreamSubscription<RiderLocationEntity>? _riderLocationStreamSubscription;

  static const _deliveredResetDelay = Duration(seconds: 30);
  static const _cancelledResetDelay = Duration(seconds: 10);

  /// Loads the customer's orders and tracks the first active one. With
  /// [keepCurrent], an order that is already being tracked stays selected.
  Future<void> loadActiveOrder({bool keepCurrent = false}) async {
    // Orders are an authenticated endpoint — never call it for guests.
    final userId = await _localStorage.getUserId();
    if (userId == null) {
      debugPrint('[RSC Track] Skipping loadActiveOrder — guest user');
      return;
    }

    emit(state.copyWith(isLoading: true, clearError: true));

    await _orderHistoryCubit.loadOrders();
    final orders = _orderHistoryCubit.state.orders;
    final trackableOrders = await _hydrateTrackableOrders(
      _trackableOrders(orders),
    );

    debugPrint(
      '[RSC Track] Looking for active order in ${orders.length} orders',
    );

    if (keepCurrent && _trackedOrderId != null) {
      final active = state.activeOrder;
      emit(
        state.copyWith(
          trackedOrders: [
            if (active != null &&
                trackableOrders.every((order) => order.id != active.id))
              active,
            ...trackableOrders,
          ],
          // Still loading if the selected order's details aren't in yet.
          isLoading: active?.id != _trackedOrderId && state.error == null,
        ),
      );
      return;
    }

    final summary = trackableOrders.firstOrNull;
    debugPrint('[RSC Track] Active order found: ${summary?.id ?? 'none'}');

    if (summary == null) {
      stopTrackingOrder();
      emit(
        state.copyWith(
          hasActiveOrder: false,
          isLoading: false,
          clearActiveOrder: true,
          trackedOrders: const [],
        ),
      );
      return;
    }

    emit(state.copyWith(trackedOrders: trackableOrders));
    await startTrackingOrder(summary.id);
  }

  /// Explicitly loads one chosen order (e.g. the user tapped "Track" on a
  /// specific order in their history) rather than auto-detecting the most
  /// recent active one. Tracking continues for that order via the socket
  /// until it reaches a completed status.
  Future<void> loadSpecificOrder(String orderId) async {
    final userId = await _localStorage.getUserId();
    if (userId == null) {
      debugPrint('[RSC Track] Skipping loadSpecificOrder — guest user');
      return;
    }

    // Never leave a different order on screen while this one loads.
    final isOtherOrder = state.activeOrder?.id != orderId;
    emit(
      state.copyWith(
        isLoading: true,
        clearError: true,
        hasActiveOrder: isOtherOrder ? false : null,
        clearActiveOrder: isOtherOrder,
      ),
    );
    await startTrackingOrder(orderId);
  }

  Future<void> selectTrackedOrder(String orderId) async {
    if (_trackedOrderId == orderId) return;
    _resetTimer?.cancel();
    emit(state.copyWith(isLoading: true, clearError: true));
    await startTrackingOrder(orderId);
  }

  /// Subscribes to the order's socket room (if not already tracking it) and
  /// loads its current state via REST.
  Future<void> startTrackingOrder(String orderId) async {
    final userId = await _localStorage.getUserId();
    if (userId == null) {
      debugPrint('[RSC Track] Skipping startTrackingOrder — guest user');
      return;
    }

    if (_trackedOrderId != orderId) {
      stopTrackingOrder();
      _trackedOrderId = orderId;
      _socketService.subscribeToRoom('order:$orderId');
      _socketService.on('order:status_update', _onOrderStatusUpdate);
      _socketService.on('rider:location_update', _onRiderLocationUpdate);
      debugPrint(
        '[RSC Track] Listening for rider:location_update in '
        'order:$orderId room',
      );
      if (!_socketService.isConnected) {
        startRiderLocationStream(orderId);
      }
    }
    await _loadOrderDetail(orderId);
  }

  void stopTrackingOrder() {
    _resetTimer?.cancel();
    stopRiderLocationStream();
    final orderId = _trackedOrderId;
    if (orderId == null) return;
    _socketService.unsubscribeFromRoom('order:$orderId');
    _socketService.off('order:status_update', _onOrderStatusUpdate);
    _socketService.off('rider:location_update', _onRiderLocationUpdate);
    _trackedOrderId = null;
  }

  // ── Rider-location SSE fallback ─────────────────────────────────────────────

  /// Socket dropped → stream; socket back → refresh once for anything missed
  /// in between, then socket pushes take over again.
  void _onSocketConnectionChanged() {
    final orderId = _trackedOrderId;
    if (orderId == null) return;
    if (_socketService.isConnectedNotifier.value) {
      stopRiderLocationStream();
      _refreshOrderData(orderId);
    } else {
      startRiderLocationStream(orderId);
    }
  }

  void startRiderLocationStream(String orderId) {
    if (_riderLocationStreamSubscription != null) return;
    debugPrint('[RSC Track] Socket down — streaming rider location via SSE');
    _riderLocationStreamSubscription = _streamRiderLocationUsecase(
      orderId,
    ).listen((location) {
      if (isClosed || _trackedOrderId != orderId) return;
      emit(state.copyWith(riderLocation: location));
    });
  }

  void stopRiderLocationStream() {
    _riderLocationStreamSubscription?.cancel();
    _riderLocationStreamSubscription = null;
  }

  Future<void> _loadOrderDetail(String orderId) async {
    try {
      final detail = await _getOrderByIdUseCase(orderId);
      final outlets = await _homeRepository.getOutlets();
      emit(
        state.copyWith(
          hasActiveOrder: true,
          activeOrder: detail,
          trackedOrders: _upsertTrackedOrder(detail),
          orderEvents: _sortedEvents(detail),
          isLoading: false,
          outlets: outlets,
          riderInfo: detail.rider,
          clearRiderInfo: detail.rider == null,
          riderLocation: detail.latestRiderLocation,
          clearRiderLocation: detail.latestRiderLocation == null,
        ),
      );
      _applyStatusTransition(detail.status);
      _scheduleRatingPrompt(detail);
    } catch (_) {
      emit(
        state.copyWith(
          isLoading: false,
          error: 'Failed to load your active order.',
        ),
      );
    }
  }

  /// Handles a live `order:status_update` push. Applies the new status
  /// immediately for a snappy UI, then silently refetches the full order via
  /// REST to pick up the fresh events timeline / rider info.
  void _onOrderStatusUpdate(dynamic data) {
    if (isClosed || data is! Map<String, dynamic>) return;

    final masterOrderId = data['masterOrderId'] as String?;
    final newStatus = data['status'] as String?;
    if (masterOrderId == null || masterOrderId != _trackedOrderId) return;
    if (newStatus == null) return;

    debugPrint('[RSC Socket] Order status: $newStatus');

    final current = state.activeOrder;

    if (current != null) {
      final updated = current.copyWith(status: newStatus);
      emit(
        state.copyWith(
          activeOrder: updated,
          trackedOrders: _upsertTrackedOrder(updated),
        ),
      );
      _applyStatusTransition(newStatus);
    }

    _refreshOrderData(masterOrderId);
  }

  /// Handles a live `rider:location_update` GPS ping from the order's room —
  /// updates only [TrackState.riderLocation], no REST refetch.
  void _onRiderLocationUpdate(dynamic data) {
    if (isClosed) return;
    try {
      final payload = data as Map<String, dynamic>;
      final masterOrderId = payload['masterOrderId'] as String?;
      if (masterOrderId == null || masterOrderId != _trackedOrderId) return;

      final latitude = (payload['latitude'] as num?)?.toDouble();
      final longitude = (payload['longitude'] as num?)?.toDouble();
      if (latitude == null || longitude == null) return;

      debugPrint('[RSC Track] 📍 Rider location: $latitude, $longitude');

      emit(
        state.copyWith(
          riderLocation: RiderLocationEntity(
            riderId: payload['riderId'] as String? ?? '',
            masterOrderId: masterOrderId,
            latitude: latitude,
            longitude: longitude,
            recordedAt:
                DateTime.tryParse(payload['recordedAt'] as String? ?? '') ??
                DateTime.now(),
            etaMinutes: (payload['etaMinutes'] as num?)?.toInt(),
            distanceKm: (payload['distanceKm'] as num?)?.toDouble(),
            etaProvider: payload['etaProvider'] as String?,
          ),
        ),
      );
    } catch (e) {
      debugPrint('[RSC Track] rider:location_update parse error: $e');
    }
  }

  /// Refreshes a Track hub order after an order-related push notification.
  /// Expanded orders refresh the visible UI; collapsed cached orders update
  /// silently. A new order not already in the hub becomes the expanded order.
  Future<void> refreshFromOrderNotification({String? orderId}) async {
    final targetOrderId = (orderId != null && orderId.isNotEmpty)
        ? orderId
        : _trackedOrderId;

    if (targetOrderId == null) {
      await loadActiveOrder();
      return;
    }

    final isKnownCollapsed = state.trackedOrders.any(
      (order) => order.id == targetOrderId,
    );

    if (_trackedOrderId == targetOrderId || isKnownCollapsed) {
      await _refreshOrderData(targetOrderId);
    } else {
      await startTrackingOrder(targetOrderId);
    }
  }

  /// Silently re-reads the order on screen. Run periodically by the tracking
  /// page so progress shows even when no push arrives for it.
  Future<void> refreshCurrentOrder() async {
    final orderId = _trackedOrderId;
    if (orderId != null) await _refreshOrderData(orderId);
  }

  /// Silent background refresh — no loading state, no UI flicker.
  Future<void> _refreshOrderData(String orderId) async {
    try {
      final detail = await _getOrderByIdUseCase(orderId);
      if (isClosed) return;

      final isExpanded = _trackedOrderId == orderId;
      emit(
        isExpanded
            ? state.copyWith(
                activeOrder: detail,
                trackedOrders: _upsertTrackedOrder(detail),
                orderEvents: _sortedEvents(detail),
                riderInfo: detail.rider,
                clearRiderInfo: detail.rider == null,
                riderLocation: detail.latestRiderLocation,
                clearRiderLocation: detail.latestRiderLocation == null,
              )
            : state.copyWith(trackedOrders: _upsertTrackedOrder(detail)),
      );
      _scheduleRatingPrompt(detail);
    } catch (_) {
      // Silent failure — never disrupt the active tracking UI over one bad
      // background refresh.
    }
  }

  Future<void> manualRefresh() async {
    _resetTimer?.cancel();
    final orderId = _trackedOrderId;
    if (orderId == null) {
      await loadActiveOrder();
      return;
    }

    emit(state.copyWith(isLoading: true, clearError: true));
    await _loadOrderDetail(orderId);
  }

  void cancelTracking() {
    stopTrackingOrder();
    emit(TrackState.empty());
  }

  // ── Private helpers ────────────────────────────────────────────────────────

  List<OrderEventEntity> _sortedEvents(OrderHistoryEntity order) =>
      [...order.events]..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  List<OrderHistoryEntity> _trackableOrders(List<OrderHistoryEntity> orders) =>
      orders.where((order) => order.isActive).toList();

  Future<List<OrderHistoryEntity>> _hydrateTrackableOrders(
    List<OrderHistoryEntity> orders,
  ) async {
    return Future.wait(
      orders.map((order) async {
        try {
          return await _getOrderByIdUseCase(order.id);
        } catch (_) {
          return order;
        }
      }),
    );
  }

  List<OrderHistoryEntity> _upsertTrackedOrder(OrderHistoryEntity order) {
    final existing = state.trackedOrders;
    final index = existing.indexWhere((tracked) => tracked.id == order.id);
    if (index == -1) return [order, ...existing];

    final updated = [...existing];
    updated[index] = order;
    return updated;
  }

  /// Lets the rating prompt time itself from this delivery while the app
  /// stays open.
  void _scheduleRatingPrompt(OrderHistoryEntity order) {
    if (order.isDelivered) unawaited(_ratingPromptCubit.refresh());
  }

  /// DELIVERED/CANCELLED schedule the state reset; any other status is a
  /// no-op — the socket subscription keeps pushing updates.
  void _applyStatusTransition(String status) {
    switch (status) {
      case 'DELIVERED':
        _scheduleReset(_deliveredResetDelay);
      case 'CANCELLED':
        _scheduleReset(_cancelledResetDelay);
    }
  }

  void _scheduleReset(Duration delay) {
    _resetTimer?.cancel();
    final orderId = _trackedOrderId;
    _resetTimer = Timer(delay, () {
      if (isClosed) return;
      stopTrackingOrder();
      final remaining = state.trackedOrders
          .where((order) => order.id != orderId && order.isActive)
          .toList();
      if (remaining.isEmpty) {
        emit(TrackState.empty());
        return;
      }

      emit(state.copyWith(trackedOrders: remaining));
      unawaited(startTrackingOrder(remaining.first.id));
    });
  }

  @override
  Future<void> close() {
    _socketService.isConnectedNotifier.removeListener(
      _onSocketConnectionChanged,
    );
    stopTrackingOrder();
    return super.close();
  }
}
