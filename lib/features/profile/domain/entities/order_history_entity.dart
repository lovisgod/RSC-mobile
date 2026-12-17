import '../../../track/domain/entities/order_event_entity.dart';
import '../../../track/domain/entities/rider_info_entity.dart';
import '../../../track/domain/entities/rider_location_entity.dart';
import 'line_item_entity.dart';
import 'sub_order_entity.dart';

/// Sections of the Orders page.
enum OrderTab { active, completed, cancelled }

class OrderHistoryEntity {
  final String id;
  final String paymentReference;
  final String deliveryCode;
  final String status;
  final String deliveryMode; // 'DELIVERY' | 'TAKEOUT'
  final String deliveryAddress;
  final double? deliveryLatitude;
  final double? deliveryLongitude;
  final double subtotal;
  final double deliveryFee;
  final double vat;
  final double discount;
  final double total;

  /// Raw order total in minor units (kobo), exactly as the API sent it —
  /// refund requests must pass this through untouched.
  final int totalMinor;

  /// Amount the API says can be refunded, in minor units (kobo).
  final int refundableMinor;

  /// Preparation time in minutes, when the backend has estimated one.
  final int? preparationTime;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final List<SubOrderEntity> subOrders;
  final List<LineItemEntity> lineItems;
  final List<OrderEventEntity> events;
  final RiderInfoEntity? rider;
  final RiderLocationEntity? latestRiderLocation;

  const OrderHistoryEntity({
    required this.id,
    required this.paymentReference,
    required this.deliveryCode,
    required this.status,
    required this.deliveryMode,
    required this.deliveryAddress,
    this.deliveryLatitude,
    this.deliveryLongitude,
    required this.subtotal,
    required this.deliveryFee,
    required this.vat,
    this.discount = 0,
    required this.total,
    this.totalMinor = 0,
    this.refundableMinor = 0,
    this.preparationTime,
    required this.createdAt,
    this.updatedAt,
    required this.subOrders,
    required this.lineItems,
    this.events = const [],
    this.rider,
    this.latestRiderLocation,
  });

  /// Real master-order statuses from the API for an order still in progress.
  /// PENDING_PAYMENT counts as active — it needs immediate user action.
  static const Set<String> activeStatuses = {
    'PENDING_PAYMENT',
    'PENDING',
    'CONFIRMED',
    'PREPARING',
    'PARTIALLY_READY',
    'READY',
    'OUT_FOR_DELIVERY',
  };

  /// Whatever else is in [total] — the service fee and platform charge, which
  /// the API only reports as part of the total.
  double get serviceCharge {
    final rest = total + discount - subtotal - deliveryFee - vat;
    return (rest * 100).round() / 100;
  }

  bool get isActive => activeStatuses.contains(status.toUpperCase());

  bool get isPendingPayment => status.toUpperCase() == 'PENDING_PAYMENT';

  bool get isCompleted =>
      status.toUpperCase() == 'DELIVERED' ||
      status.toUpperCase() == 'CANCELLED';

  bool get isDelivered => status.toUpperCase() == 'DELIVERED';

  /// Some kitchens fulfilled their part and others didn't. Matched loosely,
  /// but never confused with PARTIALLY_READY, which is still in progress.
  bool get isPartiallyFulfilled {
    final value = status.toUpperCase();
    return value.startsWith('PARTIAL') && value != 'PARTIALLY_READY';
  }

  /// Only the undelivered part of a partially fulfilled order is refunded.
  int get refundAmountMinor => isPartiallyFulfilled && refundableMinor > 0
      ? refundableMinor
      : totalMinor;

  OrderTab get tab {
    if (isDelivered) return OrderTab.completed;
    if (isCancelled || isPartiallyFulfilled) return OrderTab.cancelled;
    return OrderTab.active;
  }

  /// When the order was delivered, per its event timeline. Only meaningful
  /// for delivered orders loaded with details; falls back to the last update.
  DateTime get deliveredAt {
    final times =
        events
            .where((e) => e.masterStatus.toUpperCase() == 'DELIVERED')
            .map((e) => e.createdAt)
            .toList()
          ..sort();
    return times.firstOrNull ?? updatedAt ?? createdAt;
  }

  bool get isCancelled => status.toUpperCase() == 'CANCELLED';

  OrderHistoryEntity copyWith({
    String? status,
    List<SubOrderEntity>? subOrders,
    List<OrderEventEntity>? events,
  }) {
    return OrderHistoryEntity(
      id: id,
      paymentReference: paymentReference,
      deliveryCode: deliveryCode,
      status: status ?? this.status,
      deliveryMode: deliveryMode,
      deliveryAddress: deliveryAddress,
      deliveryLatitude: deliveryLatitude,
      deliveryLongitude: deliveryLongitude,
      subtotal: subtotal,
      deliveryFee: deliveryFee,
      vat: vat,
      discount: discount,
      total: total,
      totalMinor: totalMinor,
      refundableMinor: refundableMinor,
      preparationTime: preparationTime,
      createdAt: createdAt,
      updatedAt: updatedAt,
      subOrders: subOrders ?? this.subOrders,
      lineItems: lineItems,
      events: events ?? this.events,
      rider: rider,
      latestRiderLocation: latestRiderLocation,
    );
  }

  /// "1e5abdec-3bb3-..." → "#1E5ABDEC" — first 8 chars of the order id,
  /// matching how the web app labels orders.
  String get displayOrderId {
    final shortened = id.length > 8 ? id.substring(0, 8) : id;
    return '#${shortened.toUpperCase()}';
  }

  String get firstItemSummary {
    if (lineItems.isEmpty) return '';
    final first = lineItems.first;
    return '${first.quantity}x ${first.itemNameSnapshot}';
  }

  int get additionalItemsCount => lineItems.isEmpty ? 0 : lineItems.length - 1;
}
