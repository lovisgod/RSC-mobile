import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rsc_mobile/core/constants/app_strings.dart';
import 'package:rsc_mobile/core/di/injection.dart';
import 'package:rsc_mobile/features/checkout/presentation/cubit/payment_cubit.dart';
import 'package:rsc_mobile/features/checkout/presentation/cubit/payment_state.dart';
import 'package:rsc_mobile/features/profile/domain/entities/order_history_entity.dart';
import 'package:rsc_mobile/features/profile/domain/repositories/refund_repository.dart';
import 'package:rsc_mobile/features/profile/domain/usecases/request_refund_usecase.dart';
import 'package:rsc_mobile/features/profile/presentation/cubit/order_history_cubit.dart';
import 'package:rsc_mobile/features/profile/presentation/cubit/order_history_state.dart';
import 'package:rsc_mobile/features/profile/presentation/screens/order_history_screen.dart';

class _FakeOrders extends Fake implements OrderHistoryCubit {
  _FakeOrders(this.state);
  @override
  final OrderHistoryState state;
  @override
  Stream<OrderHistoryState> get stream => const Stream.empty();
  @override
  bool get isClosed => false;
  @override
  Future<void> loadOrders() async {}
}

class _FakePayment extends Fake implements PaymentCubit {
  @override
  PaymentState get state => const PaymentState();
  @override
  Stream<PaymentState> get stream => const Stream.empty();
  @override
  Future<void> close() async {}
}

class _FakeRefunds extends Fake implements RefundRepository {
  int? amountMinor;
  @override
  Future<void> requestRefund(
    String reference,
    int amount,
    String reason,
  ) async {
    amountMinor = amount;
  }
}

OrderHistoryEntity _order(
  String id,
  String status, {
  int totalMinor = 1066500,
  int refundableMinor = 0,
}) => OrderHistoryEntity(
  id: id,
  paymentReference: 'ref',
  deliveryCode: '646029',
  status: status,
  deliveryMode: 'DELIVERY',
  deliveryAddress: '8 Sanusi St, Onipanu, Lagos 102216, Nigeria',
  subtotal: 0,
  deliveryFee: 0,
  vat: 0,
  total: totalMinor / 100,
  totalMinor: totalMinor,
  refundableMinor: refundableMinor,
  createdAt: DateTime(2026, 12, 16, 12),
  subOrders: const [],
  lineItems: const [],
);

void main() {
  late _FakeRefunds refunds;

  Future<void> pumpPage(WidgetTester tester) async {
    refunds = _FakeRefunds();
    getIt
      ..registerFactory<PaymentCubit>(_FakePayment.new)
      ..registerSingleton(RequestRefundUsecase(refunds));
    addTearDown(getIt.reset);
    tester.view
      ..physicalSize = const Size(400, 860)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      BlocProvider<OrderHistoryCubit>.value(
        value: _FakeOrders(
          OrderHistoryState(
            orders: [
              _order('2364e04b-1', 'PENDING_PAYMENT'),
              _order('44095408-1', 'READY'),
              _order('a1d05a9d-1', 'OUT_FOR_DELIVERY', totalMinor: 1078250),
              _order('b840c89c-1', 'DELIVERED'),
              _order('bee808ef-1', 'CANCELLED'),
              _order(
                '62329bd5-1',
                'PARTIALLY_FULFILLED',
                totalMinor: 1898000,
                refundableMinor: 500000,
              ),
            ],
          ),
        ),
        child: const MaterialApp(
          debugShowCheckedModeBanner: false,
          home: OrderHistoryScreen(),
        ),
      ),
    );
  }

  testWidgets('each tab shows its orders and action', (tester) async {
    await pumpPage(tester);
    expect(find.text('Order #2364E04B'), findsOneWidget);
    expect(find.text(AppStrings.makePayment), findsOneWidget);
    expect(find.text(AppStrings.trackOrder), findsNWidgets(2));
    expect(find.text('₦10,782.50'), findsOneWidget);
    expect(find.text('Delivery · 16 Dec 2026'), findsNWidgets(3));
    // Not shown until the order is paid for.
    expect(find.text('Delivery code: 646029'), findsNWidgets(2));
    expect(find.text(AppStrings.reorder), findsNothing);

    await tester.tap(find.text(AppStrings.ordersCompleted));
    await tester.pumpAndSettle();
    expect(find.text('Order #B840C89C'), findsOneWidget);
    expect(find.text(AppStrings.reorder), findsOneWidget);
    expect(find.text(AppStrings.trackOrder), findsNothing);

    await tester.tap(find.text(AppStrings.ordersCancelled).first);
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.refund), findsNWidgets(2));
    expect(find.text(AppStrings.statusPartiallyFulfilled), findsOneWidget);
  });

  testWidgets('partial orders only refund the refundable amount', (
    tester,
  ) async {
    await pumpPage(tester);
    await tester.tap(find.text(AppStrings.ordersCancelled).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.refund).last);
    await tester.pumpAndSettle();
    expect(find.text('Refund amount: ₦5,000'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Missing items');
    await tester.pump();
    await tester.tap(find.text(AppStrings.submitRequest));
    await tester.pumpAndSettle();
    expect(refunds.amountMinor, 500000);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
  });
}
