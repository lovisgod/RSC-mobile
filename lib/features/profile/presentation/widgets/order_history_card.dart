import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../checkout/domain/services/pending_reorder_holder.dart';
import '../../../checkout/presentation/cubit/payment_cubit.dart';
import '../../../checkout/presentation/cubit/payment_state.dart';
import '../../../checkout/presentation/screens/payment_webview_screen.dart';
import '../../../shell/presentation/bloc/shell_bloc.dart';
import '../../../shell/presentation/bloc/shell_event.dart';
import '../../../track/presentation/cubit/track_cubit.dart';
import '../../domain/entities/order_history_entity.dart';
import '../cubit/order_history_cubit.dart';
import '../cubit/order_history_state.dart';
import 'refund_request_bottom_sheet.dart';

class OrderHistoryCard extends StatefulWidget {
  const OrderHistoryCard({super.key, required this.order});

  final OrderHistoryEntity order;

  @override
  State<OrderHistoryCard> createState() => _OrderHistoryCardState();
}

class _OrderHistoryCardState extends State<OrderHistoryCard> {
  bool _isTracking = false;

  /// Owned by this card, created only for PENDING_PAYMENT orders — the
  /// factory-scoped PaymentCubit isn't provided outside the checkout route.
  PaymentCubit? _paymentCubit;

  @override
  void initState() {
    super.initState();
    if (widget.order.isPendingPayment) {
      _paymentCubit = getIt<PaymentCubit>();
    }
  }

  @override
  void didUpdateWidget(covariant OrderHistoryCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    // List items have no keys, so on refresh this element can be reused for a
    // different order — keep the cubit in sync with the new order's status.
    if (widget.order.isPendingPayment) {
      _paymentCubit ??= getIt<PaymentCubit>();
    } else if (_paymentCubit != null) {
      _paymentCubit!.close();
      _paymentCubit = null;
    }
  }

  @override
  void dispose() {
    _paymentCubit?.close();
    super.dispose();
  }

  void _handlePayNow() {
    final cubit = _paymentCubit;
    if (cubit == null) return;
    if (cubit.state.status == PaymentStatus.initiating ||
        cubit.state.status == PaymentStatus.verifying) {
      return;
    }
    cubit.retryPaymentForOrder(widget.order.id);
  }

  void _onPaymentStateChanged(PaymentState pState) {
    final cubit = _paymentCubit;
    if (cubit == null || !mounted) return;

    switch (pState.status) {
      case PaymentStatus.initiated:
        final checkoutUrl = pState.checkoutUrl;
        final reference = pState.reference;
        if (checkoutUrl == null || reference == null) return;
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => BlocProvider.value(
              value: cubit,
              child: PaymentWebViewScreen(
                checkoutUrl: checkoutUrl,
                reference: reference,
              ),
            ),
          ),
        );
      case PaymentStatus.success:
        context.read<OrderHistoryCubit>().loadOrders();
      case PaymentStatus.cancelled:
        AppSnackbar.show(
          context,
          message: AppStrings.paymentCancelled,
          backgroundColor: AppColors.navy,
        );
      case PaymentStatus.unconfirmed:
        AppSnackbar.show(
          context,
          message: AppStrings.paymentUnconfirmed,
          backgroundColor: AppColors.navy,
        );
      case PaymentStatus.failed:
        AppSnackbar.show(
          context,
          message: pState.errorMessage ?? AppStrings.paymentFailed,
          type: AppSnackbarType.error,
        );
      default:
        break;
    }
  }

  void _handleCardTap() {
    final order = widget.order;
    context.read<OrderHistoryCubit>().loadOrderDetail(order.id);
    context.push(RouteNames.orderDetails, extra: order.id);
  }

  Future<void> _handleTrack() async {
    if (_isTracking) return;
    setState(() => _isTracking = true);

    debugPrint('[RSC Track] Tapped Track for order: ${widget.order.id}');

    final trackCubit = getIt<TrackCubit>();
    await trackCubit.loadSpecificOrder(widget.order.id);

    debugPrint(
      '[RSC Track] After load — hasActiveOrder: '
      '${trackCubit.state.hasActiveOrder}',
    );
    debugPrint(
      '[RSC Track] activeOrder id: ${trackCubit.state.activeOrder?.id}',
    );
    debugPrint('[RSC Track] error: ${trackCubit.state.error}');

    if (!mounted) return;
    setState(() => _isTracking = false);

    if (trackCubit.state.error == null &&
        trackCubit.state.activeOrder != null) {
      context.push(RouteNames.track);
    } else {
      AppSnackbar.show(
        context,
        message: trackCubit.state.error ?? AppStrings.trackOrderFailed,
        type: AppSnackbarType.error,
      );
    }
  }

  Future<void> _handleReorder() async {
    final orderHistoryCubit = context.read<OrderHistoryCubit>();
    // The flag lives on the cubit (not this widget) so it can't get stuck
    // once this card is hidden — rather than disposed — inside the shell's
    // IndexedStack after navigating to the Cart tab.
    if (orderHistoryCubit.state.isReordering) return;

    final reorderData = await orderHistoryCubit.reorder(widget.order.id);

    if (reorderData == null) {
      if (!mounted) return;
      AppSnackbar.show(
        context,
        message:
            orderHistoryCubit.state.reorderError ?? AppStrings.reorderFailed,
        type: AppSnackbarType.error,
      );
      return;
    }

    if (!mounted) return;
    context.go(RouteNames.home);
    context.read<ShellBloc>().add(const ShellTabChanged(2));
    AppSnackbar.show(
      context,
      message: AppStrings.itemsAddedToCart,
      emoji: '',
      backgroundColor: AppColors.navy,
    );
    getIt<PendingReorderHolder>().stage(reorderData);
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final action = _buildAction(order);

    final card = GestureDetector(
      onTap: _handleCardTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.rscInk),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _OrderInfo(order: order)),
            if (action != null) ...[const SizedBox(width: 12), action],
          ],
        ),
      ),
    );

    final paymentCubit = _paymentCubit;
    if (paymentCubit == null) return card;

    return BlocListener<PaymentCubit, PaymentState>(
      bloc: paymentCubit,
      listenWhen: (previous, current) => previous.status != current.status,
      listener: (_, pState) => _onPaymentStateChanged(pState),
      child: card,
    );
  }

  /// The one thing the customer can do next: pay, track, reorder or ask for a
  /// refund. Everything else is on the details screen (tap the card).
  Widget? _buildAction(OrderHistoryEntity order) {
    if (order.isPendingPayment) {
      return BlocBuilder<PaymentCubit, PaymentState>(
        bloc: _paymentCubit,
        builder: (context, pState) => _ActionButton(
          label: AppStrings.makePayment,
          isLoading:
              pState.status == PaymentStatus.initiating ||
              pState.status == PaymentStatus.verifying,
          onTap: _handlePayNow,
        ),
      );
    }
    if (order.isActive) {
      return _ActionButton(
        label: AppStrings.trackOrder,
        isLoading: _isTracking,
        onTap: _handleTrack,
      );
    }
    return switch (order.tab) {
      OrderTab.completed => BlocBuilder<OrderHistoryCubit, OrderHistoryState>(
        builder: (context, state) => _ActionButton(
          label: AppStrings.reorder,
          isLoading: state.isReordering && state.reorderingOrderId == order.id,
          onTap: _handleReorder,
        ),
      ),
      OrderTab.cancelled => _ActionButton(
        label: AppStrings.refund,
        color: AppColors.error,
        onTap: () => showRefundRequestSheet(context, order),
      ),
      // A status this app version doesn't know — details only.
      OrderTab.active => null,
    };
  }
}

// ── Order info ──────────────────────────────────────────────────────────────

class _OrderInfo extends StatelessWidget {
  const _OrderInfo({required this.order});

  final OrderHistoryEntity order;

  @override
  Widget build(BuildContext context) {
    const secondary = TextStyle(fontSize: 13, color: AppColors.textSecondary);
    final isTakeout = order.deliveryMode.toUpperCase() == 'TAKEOUT';
    final showCode =
        order.isActive &&
        !order.isPendingPayment &&
        order.deliveryCode.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              '${AppStrings.orderPrefix} ${order.displayOrderId}',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            _StatusBadge(order: order),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          formatNairaExact(order.total),
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        if (!isTakeout && order.deliveryAddress.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            '→ ${order.deliveryAddress}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: secondary,
          ),
        ],
        const SizedBox(height: 4),
        Text(
          '${isTakeout ? AppStrings.takeoutMode : AppStrings.deliveryMode}'
          ' · ${formatShortDate(order.createdAt)}',
          style: secondary,
        ),
        if (showCode) ...[
          const SizedBox(height: 8),
          Text(
            '${AppStrings.deliveryCodeLabel} ${order.deliveryCode}',
            style: secondary.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ],
    );
  }
}

// ── Status badge ────────────────────────────────────────────────────────────

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.order});

  final OrderHistoryEntity order;

  static const _grey = Color(0xFF6B7280);

  /// Unknown status — show it readably rather than hide it.
  String get _fallbackLabel {
    final words = order.status.replaceAll('_', ' ').toLowerCase();
    return words.isEmpty ? '' : words[0].toUpperCase() + words.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    final (Color color, String label) = order.isPartiallyFulfilled
        ? (AppColors.error, AppStrings.statusPartiallyFulfilled)
        : switch (order.status.toUpperCase()) {
            'PENDING_PAYMENT' => (
              AppColors.error,
              AppStrings.statusPendingPayment,
            ),
            'PENDING' => (_grey, AppStrings.statusPending),
            'CONFIRMED' => (AppColors.navyLight, AppStrings.statusConfirmed),
            'PARTIALLY_READY' => (
              AppColors.warning,
              AppStrings.statusAlmostReady,
            ),
            'READY' => (AppColors.success, AppStrings.statusReady),
            'OUT_FOR_DELIVERY' => (
              AppColors.warning,
              AppStrings.statusOutForDelivery,
            ),
            'DELIVERED' => (AppColors.navy, AppStrings.statusDelivered),
            'CANCELLED' => (_grey, AppStrings.statusCancelled),
            _ => (_grey, _fallbackLabel),
          };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
    );
  }
}

// ── Action button ───────────────────────────────────────────────────────────

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.onTap,
    this.isLoading = false,
    this.color,
  });

  final String label;
  final VoidCallback onTap;
  final bool isLoading;

  /// Solid fill; the brand green-to-blue gradient when null.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: Opacity(
        opacity: isLoading ? 0.6 : 1,
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: color,
            gradient: color != null
                ? null
                : const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.navy, AppColors.navyLight],
                  ),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Center(
            widthFactor: 1,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Kept in the layout while loading so the width doesn't jump.
                Visibility.maintain(
                  visible: !isLoading,
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
                if (isLoading)
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
