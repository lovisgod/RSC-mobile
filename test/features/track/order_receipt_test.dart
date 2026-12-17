import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rsc_mobile/features/profile/data/models/order_detail_model.dart';
import 'package:rsc_mobile/features/track/presentation/widgets/order_receipt.dart';

void main() {
  testWidgets('shows what the web receipt shows', (tester) async {
    tester.view.physicalSize = const Size(360, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final order = OrderDetailModel.fromJson({
      'order': {
        'id': '44095408-874b-40f5-9c86-c30b0bd91eec',
        'status': 'OUT_FOR_DELIVERY',
        'deliveryMode': 'DELIVERY',
        'totalMinor': 1733550,
        'createdAt': '2026-12-15T15:35:00.000Z',
      },
      'subOrders': [
        {
          'id': 's1',
          'outletId': 'o1',
          'status': 'READY',
          'subtotalMinor': 540000,
        },
        {
          'id': 's2',
          'outletId': 'o2',
          'status': 'PREPARING',
          'subtotalMinor': 1360000,
          'preparationTime': 15,
        },
      ],
      'lineItems': [
        {
          'id': 'l1',
          'subOrderId': 's1',
          'outletId': 'o1',
          'itemNameSnapshot': 'Chicken Suya Plate',
          'quantity': 1,
          'baseUnitPriceMinor': 500000,
          'unitPriceMinor': 540000,
          'lineTotalMinor': 540000,
          'customerNote': 'No onions',
          'modifiersSnapshot': [
            {'id': 'm1', 'name': 'Mild', 'priceDeltaMinor': 0},
            {'id': 'm2', 'name': 'Extra', 'priceDeltaMinor': 40000},
          ],
        },
        {
          'id': 'l2',
          'subOrderId': 's2',
          'outletId': 'o2',
          'itemNameSnapshot': 'Creamy Chicken Alfredo',
          'quantity': 2,
          'unitPriceMinor': 680000,
          'lineTotalMinor': 1360000,
        },
      ],
    }).toEntity();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                OrderReceiptHeader(order: order),
                OrderReceiptBreakdown(order: order, outlets: const []),
              ],
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    for (final text in [
      '#44095408',
      'Out for delivery',
      'Delivery',
      '₦17,335.50',
      'READY',
      'PREPARING',
      'Estimated preparation time: 15 min',
      '1×',
      'Chicken Suya Plate',
      'Mild, Extra (+₦400)',
      'Note: No onions',
      '₦5,000 base (₦5,400 total)',
      '2×',
      'Creamy Chicken Alfredo',
      '₦6,800 each',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
  });

  testWidgets('payment summary lines add up to the total', (tester) async {
    // Amounts from a real production order.
    Future<void> show(int totalMinor, int discountMinor) {
      final order = OrderDetailModel.fromJson({
        'order': {
          'id': 'order-1',
          'status': 'READY',
          'deliveryMode': 'DELIVERY',
          'subtotalMinor': 10000,
          'deliveryFeeMinor': 5000,
          'vatMinor': 750,
          'discountMinor': discountMinor,
          'totalMinor': totalMinor,
        },
      }).toEntity();
      return tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: OrderPaymentSummary(order: order)),
        ),
      );
    }

    await show(16750, 0);
    for (final text in ['₦100', '₦50', '₦7.50', '₦10', '₦167.50']) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(find.text('Discount'), findsNothing);

    await show(14750, 2000);
    for (final text in ['Service charge', '₦10', '-₦20', '₦147.50']) {
      expect(find.text(text), findsOneWidget, reason: text);
    }

    // Nothing unexplained: no service charge line.
    await show(15750, 0);
    expect(find.text('Service charge'), findsNothing);
  });
}
