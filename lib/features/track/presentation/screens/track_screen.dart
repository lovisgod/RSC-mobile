import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/services/socket_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/shimmer_box.dart';
import '../../../menu/domain/entities/outlet.dart';
import '../../../profile/domain/entities/line_item_entity.dart';
import '../../../profile/domain/entities/order_history_entity.dart';
import '../../../shell/presentation/bloc/shell_bloc.dart';
import '../../../shell/presentation/bloc/shell_event.dart';
import '../../../shell/presentation/bloc/shell_state.dart';
import '../../domain/entities/order_event_entity.dart';
import '../../domain/entities/rider_info_entity.dart';
import '../../domain/entities/rider_location_entity.dart';
import '../cubit/track_cubit.dart';
import '../cubit/track_state.dart';
import '../widgets/order_timeline_widget.dart';
import '../widgets/rider_avatar.dart';
import '../widgets/rider_map_widget.dart';

class TrackScreen extends StatefulWidget {
  const TrackScreen({super.key});

  @override
  State<TrackScreen> createState() => _TrackScreenState();
}

class _TrackScreenState extends State<TrackScreen>
    with TickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(
      begin: 0.4,
      end: 1.0,
    ).animate(_pulseController);
    context.read<TrackCubit>().loadActiveOrder();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _onRefresh() => context.read<TrackCubit>().manualRefresh();

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ShellBloc, ShellState>(
      // A guest who logs in while this tab is alive missed the initState
      // load (the cubit guard skipped it) — kick it off now.
      listenWhen: (prev, curr) => !prev.isAuthenticated && curr.isAuthenticated,
      listener: (context, _) => context.read<TrackCubit>().loadActiveOrder(),
      buildWhen: (prev, curr) => prev.isAuthenticated != curr.isAuthenticated,
      builder: (context, shellState) {
        if (!shellState.isAuthenticated) return const _GuestBody();
        return _buildAuthenticated(context);
      },
    );
  }

  Widget _buildAuthenticated(BuildContext context) {
    final statusBarHeight = MediaQuery.paddingOf(context).top;

    return BlocBuilder<TrackCubit, TrackState>(
      builder: (context, state) {
        final order = state.activeOrder;
        final orderIdDisplay = order?.displayOrderId ?? AppStrings.noOrderId;

        Widget body;
        if (state.hasActiveOrder && order != null) {
          body = _ActiveOrderBody(
            order: order,
            outlets: state.outlets,
            trackedOrders: state.trackedOrders,
            orderEvents: state.orderEvents,
            pulseAnimation: _pulseAnimation,
            riderInfo: state.riderInfo,
            riderLocation: state.riderLocation,
            onOrderSelected: context.read<TrackCubit>().selectTrackedOrder,
          );
        } else if (state.isLoading) {
          body = const _LoadingBody();
        } else {
          body = const _NoActiveOrderBody();
        }

        return Scaffold(
          backgroundColor: AppColors.navyDark,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: statusBarHeight),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      AppStrings.orderProgress,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      orderIdDisplay,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Align(
                      alignment: Alignment.centerRight,
                      child: _SocketStatusIndicator(
                        riderLocation: state.riderLocation,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Container(
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(24),
                      topRight: Radius.circular(24),
                    ),
                  ),
                  clipBehavior: Clip.hardEdge,
                  child: Column(
                    children: [
                      // Thin refresh indicator when switching to a different
                      // order — the full shimmer is reserved for cold loads.
                      if (state.isLoading && state.hasActiveOrder)
                        const LinearProgressIndicator(
                          minHeight: 2,
                          color: AppColors.primary,
                          backgroundColor: Colors.transparent,
                        ),
                      Expanded(
                        child: RefreshIndicator(
                          onRefresh: _onRefresh,
                          color: AppColors.primary,
                          child: body,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ── Guest state ──────────────────────────────────────────────────────────────

class _GuestBody extends StatelessWidget {
  const _GuestBody();

  @override
  Widget build(BuildContext context) {
    final statusBarHeight = MediaQuery.paddingOf(context).top;

    return Scaffold(
      backgroundColor: AppColors.navyDark,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: statusBarHeight),
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Text(
              AppStrings.orderProgress,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(24),
                  topRight: Radius.circular(24),
                ),
              ),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('📦', style: TextStyle(fontSize: 48)),
                      const SizedBox(height: 24),
                      const Text(
                        AppStrings.trackYourOrders,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 260),
                        child: const Text(
                          AppStrings.signInToTrackSubtitle,
                          style: TextStyle(
                            fontSize: 14,
                            color: AppColors.textSecondary,
                            height: 1.5,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: 32),
                      AppButton(
                        label: AppStrings.signInToTrack,
                        backgroundColor: AppColors.navy,
                        onPressed: () => context.read<ShellBloc>().add(
                          const ShellTabChanged(4),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Socket status indicator ──────────────────────────────────────────────────

class _SocketStatusIndicator extends StatefulWidget {
  const _SocketStatusIndicator({this.riderLocation});

  /// Latest rider GPS ping, if any — the badge only shows green while the
  /// socket is connected AND this ping (when one exists) is fresh.
  final RiderLocationEntity? riderLocation;

  @override
  State<_SocketStatusIndicator> createState() => _SocketStatusIndicatorState();
}

class _SocketStatusIndicatorState extends State<_SocketStatusIndicator> {
  static const _staleAfter = Duration(seconds: 30);
  static const _staleCheckInterval = Duration(seconds: 10);

  /// Freshness decays with wall-clock time, not with state changes, so the
  /// badge re-evaluates itself periodically while a ping is being tracked.
  Timer? _staleCheckTimer;

  @override
  void initState() {
    super.initState();
    _staleCheckTimer = Timer.periodic(_staleCheckInterval, (_) {
      if (mounted && widget.riderLocation != null) setState(() {});
    });
  }

  @override
  void dispose() {
    _staleCheckTimer?.cancel();
    super.dispose();
  }

  /// Once a rider ping exists, liveness is judged by its own freshness —
  /// true regardless of transport (socket push or the SSE fallback) so the
  /// badge doesn't wrongly read "Reconnecting" while the SSE fallback is
  /// actively delivering fresh pings with the socket down. Pre-dispatch,
  /// with no ping to judge freshness from, socket connectivity is the only
  /// signal available.
  bool _hasLiveSignal(bool isConnected) {
    final location = widget.riderLocation;
    if (location == null) return isConnected;
    return DateTime.now().difference(location.recordedAt) < _staleAfter;
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: getIt<SocketService>().isConnectedNotifier,
      builder: (context, isConnected, _) {
        final hasLiveSignal = _hasLiveSignal(isConnected);
        final color = hasLiveSignal ? AppColors.success : AppColors.textHint;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 4),
            Text(
              hasLiveSignal ? AppStrings.live : AppStrings.reconnecting,
              style: TextStyle(fontSize: 10, color: color),
            ),
          ],
        );
      },
    );
  }
}

// ── No active order ───────────────────────────────────────────────────────────

class _NoActiveOrderBody extends StatelessWidget {
  const _NoActiveOrderBody();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(AppAssets.iconTrack, width: 80, height: 80),
                  const SizedBox(height: 24),
                  const Text(
                    AppStrings.noActiveOrders,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    AppStrings.browseKitchensToOrder,
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Loading (shimmer) ─────────────────────────────────────────────────────────

class _LoadingBody extends StatelessWidget {
  const _LoadingBody();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight - 52),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ShimmerBox(height: 140, width: double.infinity, radius: 16),
              SizedBox(height: 16),
              ShimmerBox(height: 14, width: 140),
              SizedBox(height: 10),
              ShimmerBox(height: 90, width: double.infinity, radius: 12),
              SizedBox(height: 10),
              ShimmerBox(height: 90, width: double.infinity, radius: 12),
              SizedBox(height: 20),
              ShimmerBox(height: 130, width: double.infinity, radius: 12),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Active order body ─────────────────────────────────────────────────────────

class _ActiveOrderBody extends StatelessWidget {
  const _ActiveOrderBody({
    required this.order,
    required this.outlets,
    required this.trackedOrders,
    required this.orderEvents,
    required this.pulseAnimation,
    required this.riderInfo,
    required this.riderLocation,
    required this.onOrderSelected,
  });

  final OrderHistoryEntity order;
  final List<Outlet> outlets;
  final List<OrderHistoryEntity> trackedOrders;
  final List<OrderEventEntity> orderEvents;
  final Animation<double> pulseAnimation;
  final RiderInfoEntity? riderInfo;
  final RiderLocationEntity? riderLocation;
  final ValueChanged<String> onOrderSelected;

  static const _riderStatuses = {'OUT_FOR_DELIVERY', 'DELIVERED'};

  @override
  Widget build(BuildContext context) {
    // Cancelled orders show nothing but the ETA card in its cancelled state
    // — no kitchen breakdown, rider, route, or handoff code.
    if (order.status == 'CANCELLED') {
      return SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
        child: _EtaCard(
          order: order,
          pulseAnimation: pulseAnimation,
          riderLocation: riderLocation,
        ),
      );
    }

    final hasRider = _riderStatuses.contains(order.status);
    final collapsedOrders = trackedOrders
        .where((trackedOrder) => trackedOrder.id != order.id)
        .toList();

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _EtaCard(
            order: order,
            pulseAnimation: pulseAnimation,
            riderLocation: riderLocation,
          ),
          const SizedBox(height: 16),

          // Live rider map — animated in when out for delivery.
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 400),
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, -0.1),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              ),
            ),
            child: hasRider
                ? RiderMapWidget(
                    key: const ValueKey('route'),
                    order: order,
                    outlets: outlets,
                    riderLocation: riderLocation,
                  )
                : const SizedBox(key: ValueKey('no-route')),
          ),

          if (orderEvents.isNotEmpty) ...[
            const Text(
              AppStrings.orderTimeline,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: AppColors.textSecondary,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 10),
            OrderTimelineWidget(events: orderEvents),
            const SizedBox(height: 6),
          ],

          _KitchenBreakdowns(order: order, outlets: outlets),

          const SizedBox(height: 6),
          _DeliveryHandoffCard(code: order.deliveryCode),

          // Rider card slides in once dispatched.
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 400),
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.15),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              ),
            ),
            child: riderInfo != null
                ? Padding(
                    key: const ValueKey('rider'),
                    padding: const EdgeInsets.only(top: 24),
                    child: _RiderCard(
                      rider: riderInfo!,
                      orderStatus: order.status,
                    ),
                  )
                : const SizedBox(key: ValueKey('no-rider')),
          ),

          if (collapsedOrders.isNotEmpty) ...[
            const SizedBox(height: 24),
            const Text(
              AppStrings.otherTrackedOrders,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: AppColors.textSecondary,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 10),
            ...collapsedOrders.map(
              (trackedOrder) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _TrackedOrderCard(
                  order: trackedOrder,
                  outlets: outlets,
                  onTap: () => onOrderSelected(trackedOrder.id),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TrackedOrderCard extends StatelessWidget {
  const _TrackedOrderCard({
    required this.order,
    required this.outlets,
    required this.onTap,
  });

  final OrderHistoryEntity order;
  final List<Outlet> outlets;
  final VoidCallback onTap;

  String get _kitchenLabel {
    final firstOutletId = order.lineItems.firstOrNull?.outletId;
    if (firstOutletId == null) return AppStrings.kitchenFallbackName;
    return outlets
            .firstWhereOrNull((outlet) => outlet.id == firstOutletId)
            ?.name ??
        AppStrings.kitchenFallbackName;
  }

  Color get _statusColor {
    switch (order.status.toUpperCase()) {
      case 'PENDING_PAYMENT':
      case 'PARTIALLY_READY':
        return AppColors.warning;
      case 'CONFIRMED':
      case 'PENDING':
        return AppColors.info;
      case 'READY':
      case 'DELIVERED':
        return AppColors.success;
      case 'OUT_FOR_DELIVERY':
        return AppColors.navy;
      case 'CANCELLED':
        return AppColors.error;
      default:
        return AppColors.neutralGray;
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Ink(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.divider),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    order.displayOrderId,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _kitchenLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    formatDateTime(order.createdAt),
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textHint,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                order.status,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: statusColor,
                  letterSpacing: 0.3,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── ETA Card ──────────────────────────────────────────────────────────────────

class _StatusDisplay {
  const _StatusDisplay({
    required this.title,
    required this.subtitle,
    required this.titleColor,
    this.pulsing = false,
    this.cardColor = AppColors.rscPanel,
    this.showConfetti = false,
  });

  final String title;
  final String subtitle;
  final Color titleColor;
  final bool pulsing;
  final Color cardColor;
  final bool showConfetti;
}

_StatusDisplay _getStatusDisplay(
  String status, {
  RiderLocationEntity? riderLocation,
}) {
  switch (status.toUpperCase()) {
    case 'PENDING_PAYMENT':
      return const _StatusDisplay(
        title: AppStrings.statusPendingPayment,
        subtitle: AppStrings.completePaymentToConfirm,
        titleColor: AppColors.warning,
        pulsing: true,
      );
    case 'PENDING':
      return const _StatusDisplay(
        title: AppStrings.etaProcessing,
        subtitle: AppStrings.waitingForKitchen,
        titleColor: AppColors.navy,
        pulsing: true,
      );
    case 'CONFIRMED':
      return const _StatusDisplay(
        title: AppStrings.etaProcessing,
        subtitle: AppStrings.orderConfirmedByKitchen,
        titleColor: AppColors.navy,
        pulsing: true,
      );
    case 'PARTIALLY_READY':
      return const _StatusDisplay(
        title: AppStrings.almostReady,
        subtitle: AppStrings.someItemsBeingFinished,
        titleColor: AppColors.navy,
        pulsing: true,
      );
    case 'READY':
      return const _StatusDisplay(
        title: AppStrings.etaReady,
        subtitle: AppStrings.orderReady,
        titleColor: AppColors.navy,
      );
    case 'OUT_FOR_DELIVERY':
      return _StatusDisplay(
        title: AppStrings.etaOnTheWay,
        subtitle: _riderEtaSubtitle(riderLocation),
        titleColor: AppColors.navy,
      );
    case 'DELIVERED':
      return const _StatusDisplay(
        title: AppStrings.etaDelivered,
        subtitle: AppStrings.enjoyYourMeal,
        titleColor: AppColors.success,
        showConfetti: true,
      );
    case 'CANCELLED':
      return const _StatusDisplay(
        title: AppStrings.orderCancelled,
        subtitle: AppStrings.orderCancelledSubtitle,
        titleColor: AppColors.error,
        // AppColors.rscDanger (#F08070) at ~15% alpha — can't call
        // .withValues() in a const default, so it's inlined here.
        cardColor: Color(0x26F08070),
      );
    default:
      return const _StatusDisplay(
        title: AppStrings.etaProcessing,
        subtitle: AppStrings.waitingForKitchen,
        titleColor: AppColors.navy,
        pulsing: true,
      );
  }
}

// Falls back to the generic "on the way" copy when the backend hasn't
// resolved an ETA yet (no route, no destination, or routing unavailable).
String _riderEtaSubtitle(RiderLocationEntity? riderLocation) {
  final etaMinutes = riderLocation?.etaMinutes;
  if (etaMinutes == null) return AppStrings.riderOnTheWay;

  final distanceKm = riderLocation?.distanceKm;
  final distanceSuffix = distanceKm == null
      ? ''
      : ' (${distanceKm.toStringAsFixed(1)} km away)';
  return 'Arriving in ~$etaMinutes min$distanceSuffix';
}

class _EtaCard extends StatelessWidget {
  const _EtaCard({
    required this.order,
    required this.pulseAnimation,
    this.riderLocation,
  });

  final OrderHistoryEntity order;
  final Animation<double> pulseAnimation;
  final RiderLocationEntity? riderLocation;

  @override
  Widget build(BuildContext context) {
    final display = _getStatusDisplay(
      order.status,
      riderLocation: riderLocation,
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      decoration: BoxDecoration(
        color: display.cardColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          const Text(
            AppStrings.estimatedDeliveryTime,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 6),
          _EtaTitle(display: display, pulseAnimation: pulseAnimation),
          const SizedBox(height: 4),
          Text(
            display.subtitle,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
          if (display.showConfetti) ...[
            const SizedBox(height: 8),
            Image.asset(AppAssets.imgConfetti, height: 32),
          ],
        ],
      ),
    );
  }
}

class _EtaTitle extends StatelessWidget {
  const _EtaTitle({required this.display, required this.pulseAnimation});

  final _StatusDisplay display;
  final Animation<double> pulseAnimation;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: display.pulsing ? 36 : 28,
      fontWeight: FontWeight.w800,
      color: display.titleColor,
      height: 1.1,
    );
    final text = Text(display.title, style: style, textAlign: TextAlign.center);
    return display.pulsing
        ? FadeTransition(opacity: pulseAnimation, child: text)
        : text;
  }
}

// ── Kitchen breakdowns ────────────────────────────────────────────────────────

class _KitchenBreakdowns extends StatelessWidget {
  const _KitchenBreakdowns({required this.order, required this.outlets});

  final OrderHistoryEntity order;
  final List<Outlet> outlets;

  @override
  Widget build(BuildContext context) {
    final byOutlet = <String, List<LineItemEntity>>{};
    for (final item in order.lineItems) {
      (byOutlet[item.outletId] ??= []).add(item);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          AppStrings.kitchenBreakdowns,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: AppColors.textSecondary,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 10),
        ...byOutlet.entries.map((entry) {
          final outletName =
              outlets.firstWhereOrNull((o) => o.id == entry.key)?.name ??
              AppStrings.kitchenFallbackName;
          final subOrderStatus = order.subOrders
              .firstWhereOrNull((s) => s.outletId == entry.key)
              ?.status;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _KitchenCard(
              outletName: outletName,
              items: entry.value,
              subOrderStatus: subOrderStatus,
            ),
          );
        }),
      ],
    );
  }
}

class _KitchenCard extends StatelessWidget {
  const _KitchenCard({
    required this.outletName,
    required this.items,
    required this.subOrderStatus,
  });

  final String outletName;
  final List<LineItemEntity> items;
  final String? subOrderStatus;

  // Outlets don't carry an emoji from the backend yet, so every kitchen card
  // uses the same generic fallback icon.
  static const _fallbackEmoji = '🍽️';

  Color get _badgeColor {
    switch (subOrderStatus) {
      case 'ACCEPTED':
        return AppColors.info;
      case 'PREPARING':
        return AppColors.primary;
      case 'READY':
        return AppColors.success;
      case 'COLLECTED':
      case 'DISPATCHED':
      case 'OUT_FOR_DELIVERY':
        return AppColors.navy;
      default:
        return AppColors.neutralGray;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '$_fallbackEmoji $outletName',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const Spacer(),
              if (subOrderStatus != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: _badgeColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    subOrderStatus!,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: _badgeColor,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          ...items.map(
            (item) => Text(
              '${item.quantity}x ${item.itemNameSnapshot}',
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Delivery handoff code card ─────────────────────────────────────────────────

class _DeliveryHandoffCard extends StatelessWidget {
  const _DeliveryHandoffCard({required this.code});

  final String code;

  Future<void> _copyCode(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (!context.mounted) return;
    AppSnackbar.show(
      context,
      message: AppStrings.deliveryCodeCopied,
      type: AppSnackbarType.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedBorderPainter(color: AppColors.primary),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.rscPanel,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            const Text(
              AppStrings.deliveryHandoffCode,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.textSecondary,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  code,
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: () => _copyCode(context),
                  icon: const Icon(Icons.copy_rounded),
                  color: AppColors.primary,
                  iconSize: 20,
                  tooltip: AppStrings.deliveryCodeCopied,
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              AppStrings.shareDeliveryCode,
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const dashWidth = 8.0;
    const dashSpace = 5.0;
    const radius = 12.0;

    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, 0, size.width, size.height),
          const Radius.circular(radius),
        ),
      );

    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final end = (distance + dashWidth).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter old) => old.color != color;
}

// ── Rider card ─────────────────────────────────────────────────────────────────

class _RiderCard extends StatelessWidget {
  const _RiderCard({required this.rider, required this.orderStatus});

  final RiderInfoEntity rider;
  final String orderStatus;

  String? get _statusLabel {
    switch (orderStatus) {
      case 'READY':
        return AppStrings.riderStatusAssigned;
      case 'OUT_FOR_DELIVERY':
        return AppStrings.riderStatusPickedUp;
      case 'DELIVERED':
        return AppStrings.riderStatusDelivered;
      default:
        return null;
    }
  }

  Color get _statusColor =>
      orderStatus == 'DELIVERED' ? AppColors.success : AppColors.primary;

  Future<void> _callRider() async {
    final uri = Uri.parse('tel:${rider.displayPhone}');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusLabel = _statusLabel;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Row 1 — avatar + name/vehicle
          Row(
            children: [
              RiderAvatar(
                initials: rider.initials,
                avatarUrl: rider.avatarUrl,
                size: 44,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      rider.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      rider.displayVehicle,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Row 2 — active status
          if (statusLabel != null) ...[
            const SizedBox(height: 10),
            RichText(
              text: TextSpan(
                style: const TextStyle(fontSize: 13),
                children: [
                  const TextSpan(
                    text: AppStrings.riderActiveStatusPrefix,
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                  TextSpan(
                    text: statusLabel,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _statusColor,
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColors.divider),
          const SizedBox(height: 12),

          // Row 3 — call button
          Row(
            children: [
              const Icon(Icons.call, size: 16, color: AppColors.navy),
              const SizedBox(width: 6),
              Text(
                rider.displayPhone,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.navy,
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: _callRider,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.navy,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    AppStrings.call,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
