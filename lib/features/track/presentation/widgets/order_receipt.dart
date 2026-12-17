import 'package:collection/collection.dart';
import 'package:flutter/material.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../menu/domain/entities/outlet.dart';
import '../../../profile/domain/entities/line_item_entity.dart';
import '../../../profile/domain/entities/order_history_entity.dart';
import '../../../profile/domain/entities/sub_order_entity.dart';

/// Header colours by order status, as on the web receipt.
LinearGradient receiptGradient(String? status) {
  Color darken(Color color) => Color.lerp(color, Colors.black, 0.35)!;
  final colors = switch (status?.toUpperCase()) {
    'CANCELLED' => [AppColors.error, darken(AppColors.error)],
    'PENDING_PAYMENT' ||
    'PARTIALLY_READY' ||
    'PARTIALLY_FULFILLED' => [AppColors.primary, darken(AppColors.primary)],
    'READY' => [AppColors.success, darken(AppColors.success)],
    _ => [AppColors.navy, AppColors.navyDark],
  };
  return LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: colors,
  );
}

/// "OUT_FOR_DELIVERY" → "Out for delivery".
String readableStatus(String status) {
  final words = status.replaceAll('_', ' ').toLowerCase();
  return words.isEmpty ? '' : words[0].toUpperCase() + words.substring(1);
}

/// Order number, date, and the status / fulfillment / total tiles.
class OrderReceiptHeader extends StatelessWidget {
  const OrderReceiptHeader({super.key, required this.order});

  final OrderHistoryEntity order;

  @override
  Widget build(BuildContext context) {
    final isDelivery = order.deliveryMode.toUpperCase() == 'DELIVERY';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          order.displayOrderId,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          formatShortDateTime(order.createdAt),
          style: TextStyle(
            fontSize: 14,
            color: Colors.white.withValues(alpha: 0.8),
          ),
        ),
        const SizedBox(height: 16),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _ReceiptTile(
                label: AppStrings.receiptStatus,
                value: readableStatus(order.status),
              ),
              const SizedBox(width: 8),
              _ReceiptTile(
                label: AppStrings.receiptFulfillment,
                value: isDelivery
                    ? AppStrings.receiptDelivery
                    : AppStrings.receiptTakeout,
              ),
              const SizedBox(width: 8),
              _ReceiptTile(
                label: AppStrings.receiptTotal,
                value: formatNairaExact(order.total),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ReceiptTile extends StatelessWidget {
  const _ReceiptTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Scales down rather than wrapping mid-word on narrow phones.
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                  color: Colors.white.withValues(alpha: 0.8),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One card per kitchen: its status, subtotal and priced items.
class OrderReceiptBreakdown extends StatelessWidget {
  const OrderReceiptBreakdown({
    super.key,
    required this.order,
    required this.outlets,
  });

  final OrderHistoryEntity order;
  final List<Outlet> outlets;

  @override
  Widget build(BuildContext context) {
    final bySubOrder = order.lineItems.groupListsBy((i) => i.subOrderId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final MapEntry(key: subOrderId, value: items)
            in bySubOrder.entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: _KitchenReceiptCard(
              outletName:
                  outlets
                      .firstWhereOrNull((o) => o.id == items.first.outletId)
                      ?.name ??
                  AppStrings.kitchenFallbackName,
              subOrder: order.subOrders.firstWhereOrNull(
                (s) => s.id == subOrderId,
              ),
              fallbackStatus: order.status,
              items: items,
            ),
          ),
      ],
    );
  }
}

class _KitchenReceiptCard extends StatelessWidget {
  const _KitchenReceiptCard({
    required this.outletName,
    required this.subOrder,
    required this.fallbackStatus,
    required this.items,
  });

  final String outletName;
  final SubOrderEntity? subOrder;
  final String fallbackStatus;
  final List<LineItemEntity> items;

  static const _stillCooking = {
    'PENDING',
    'CONFIRMED',
    'ACCEPTED',
    'PREPARING',
  };

  @override
  Widget build(BuildContext context) {
    final status = (subOrder?.status ?? fallbackStatus).toUpperCase();
    final isOff = status == 'REJECTED' || status == 'CANCELLED';
    final subtotal = subOrder?.subtotal ?? items.map((i) => i.lineTotal).sum;
    final minutes = subOrder?.preparationTime;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isOff ? AppColors.error : AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      outletName,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navy,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      status.replaceAll('_', ' '),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isOff
                            ? AppColors.error
                            : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(
                formatNairaExact(subtotal),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.navy,
                ),
              ),
            ],
          ),
          if (minutes != null && _stillCooking.contains(status)) ...[
            const SizedBox(height: 8),
            Text(
              '${AppStrings.receiptPreparationTime}: $minutes min',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ],
          for (final item in items) ...[
            const Divider(height: 25, color: AppColors.divider),
            _ReceiptItem(item: item),
          ],
        ],
      ),
    );
  }
}

class _ReceiptItem extends StatelessWidget {
  const _ReceiptItem({required this.item});

  final LineItemEntity item;

  @override
  Widget build(BuildContext context) {
    final note = item.customerNote?.trim() ?? '';
    final base = formatNairaExact(item.basePrice);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 32,
              constraints: const BoxConstraints(minWidth: 32),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFFFFF3E6),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${item.quantity}×',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: AppColors.navy,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.itemNameSnapshot,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (item.modifiers.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      item.modifiers
                          .map(
                            (m) => m.priceDelta > 0
                                ? '${m.name} (+${formatNairaExact(m.priceDelta)})'
                                : m.name,
                          )
                          .join(', '),
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 130),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatNairaExact(item.lineTotal),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navy,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.modifiers.isEmpty
                        ? '$base each'
                        : '$base base '
                              '(${formatNairaExact(item.unitPrice)} total)',
                    textAlign: TextAlign.end,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (note.isNotEmpty) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'Note: $note',
              style: const TextStyle(fontSize: 13, color: AppColors.primary),
            ),
          ),
        ],
      ],
    );
  }
}

/// How the order total is made up.
class OrderPaymentSummary extends StatelessWidget {
  const OrderPaymentSummary({super.key, required this.order});

  final OrderHistoryEntity order;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            AppStrings.paymentSummary,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: AppColors.textSecondary,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 4),
          _SummaryRow(AppStrings.subtotal, formatNairaExact(order.subtotal)),
          if (order.deliveryMode.toUpperCase() == 'DELIVERY')
            _SummaryRow(
              AppStrings.deliveryFeeLabel,
              formatNairaExact(order.deliveryFee),
            ),
          _SummaryRow(AppStrings.vatLabel, formatNairaExact(order.vat)),
          if (order.serviceCharge > 0)
            _SummaryRow(
              AppStrings.serviceCharge,
              formatNairaExact(order.serviceCharge),
            ),
          if (order.discount > 0)
            _SummaryRow(
              AppStrings.discountLabel,
              '-${formatNairaExact(order.discount)}',
            ),
          const Divider(height: 25, color: AppColors.divider),
          _SummaryRow(
            AppStrings.grandTotal,
            formatNairaExact(order.total),
            isTotal: true,
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow(this.label, this.value, {this.isTotal = false});

  final String label;
  final String value;
  final bool isTotal;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: isTotal ? 15 : 14,
      fontWeight: isTotal ? FontWeight.w800 : FontWeight.w500,
      color: AppColors.textPrimary,
    );
    return Padding(
      padding: EdgeInsets.only(top: isTotal ? 0 : 8),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(
            value,
            style: isTotal ? style.copyWith(color: AppColors.navy) : style,
          ),
        ],
      ),
    );
  }
}
