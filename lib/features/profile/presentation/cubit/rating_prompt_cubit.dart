import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/storage/local_storage.dart';
import '../../domain/entities/order_history_entity.dart';
import '../../domain/usecases/get_order_by_id_usecase.dart';
import '../../domain/usecases/get_orders_usecase.dart';
import 'rating_prompt_state.dart';

/// Decides which delivered order the customer should be asked to rate.
///
/// Works from order history rather than live socket events, so deliveries
/// that completed while the app was closed or in the background count too.
class RatingPromptCubit extends Cubit<RatingPromptState> {
  RatingPromptCubit(
    this._getOrdersUseCase,
    this._getOrderByIdUseCase,
    this._localStorage, {
    this._now = DateTime.now,
  }) : super(const RatingPromptState());

  final GetOrdersUseCase _getOrdersUseCase;
  final GetOrderByIdUseCase _getOrderByIdUseCase;
  final LocalStorage _localStorage;
  final DateTime Function() _now;

  /// How long after delivery the customer is asked.
  static const promptDelay = Duration(minutes: 15);

  /// Older orders are never prompted for (they can still be rated from the
  /// order details screen).
  static const promptWindow = Duration(days: 7);

  Timer? _timer;

  /// Bumped whenever an in-flight [refresh] becomes outdated.
  int _generation = 0;

  Future<void> refresh() async {
    final generation = ++_generation;
    bool isStale() => isClosed || generation != _generation;

    try {
      if (await _localStorage.getUserId() == null) return;

      final statuses = await _localStorage.getRatingPromptStatuses();
      final orders = await _getOrdersUseCase();
      if (isStale()) return;

      final oldest = _now().subtract(promptWindow);
      final candidates =
          orders
              .where(
                (o) =>
                    o.isDelivered &&
                    o.createdAt.isAfter(oldest) &&
                    statuses[o.id] != RatingPromptStatus.handled,
              )
              .toList()
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

      OrderHistoryEntity? due;
      Duration? nextCheck;
      for (final candidate in candidates) {
        final order = await _getOrderByIdUseCase(candidate.id);
        if (isStale()) return;
        if (order.lineItems.isEmpty) continue;

        final remaining = promptDelay - _now().difference(order.deliveredAt);
        if (remaining <= Duration.zero) {
          due = order;
          break;
        }
        if (nextCheck == null || remaining < nextCheck) nextCheck = remaining;
      }

      _timer?.cancel();
      _timer = nextCheck == null ? null : Timer(nextCheck, refresh);

      emit(
        RatingPromptState(
          order: due,
          shouldAutoOpen: due != null && !statuses.containsKey(due.id),
        ),
      );
    } catch (e) {
      // Nothing was marked as handled, so the next refresh tries again.
      debugPrint('[RSC Rating] Rating prompt refresh failed: $e');
    }
  }

  /// The sheet opened by itself for [orderId] — don't do that again.
  Future<void> markAutoOpened(String orderId) async {
    if (state.order?.id == orderId) {
      emit(RatingPromptState(order: state.order));
    }
    await _localStorage.saveRatingPromptStatus(
      orderId,
      RatingPromptStatus.prompted,
    );
  }

  /// The customer rated [orderId] or declined to — never ask again.
  Future<void> markHandled(String orderId) async {
    _generation++;
    if (state.order?.id == orderId) emit(const RatingPromptState());
    await _localStorage.saveRatingPromptStatus(
      orderId,
      RatingPromptStatus.handled,
    );
  }

  /// Clears the prompt on logout.
  void reset() {
    _generation++;
    _timer?.cancel();
    emit(const RatingPromptState());
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
