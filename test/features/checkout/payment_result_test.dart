import 'package:flutter_test/flutter_test.dart';
import 'package:rsc_mobile/core/config/app_config.dart';
import 'package:rsc_mobile/features/checkout/data/models/initiate_payment_request_model.dart';
import 'package:rsc_mobile/features/checkout/data/models/initiate_payment_response_model.dart';
import 'package:rsc_mobile/features/checkout/data/models/retry_payment_response_model.dart';
import 'package:rsc_mobile/features/checkout/data/models/verify_payment_response_model.dart';
import 'package:rsc_mobile/features/checkout/domain/entities/platform_charges_entity.dart';
import 'package:rsc_mobile/features/checkout/domain/repositories/payment_repository.dart';
import 'package:rsc_mobile/features/checkout/domain/usecases/build_payment_payload_usecase.dart';
import 'package:rsc_mobile/features/checkout/domain/usecases/get_platform_charges_usecase.dart';
import 'package:rsc_mobile/features/checkout/domain/usecases/initiate_payment_usecase.dart';
import 'package:rsc_mobile/features/checkout/domain/usecases/retry_payment_usecase.dart';
import 'package:rsc_mobile/features/checkout/domain/usecases/verify_payment_usecase.dart';
import 'package:rsc_mobile/features/checkout/presentation/cubit/payment_cubit.dart';
import 'package:rsc_mobile/features/checkout/presentation/cubit/payment_state.dart';
import 'package:rsc_mobile/features/profile/data/models/reorder_response_model.dart';
import 'package:rsc_mobile/features/profile/domain/entities/order_history_entity.dart';
import 'package:rsc_mobile/features/profile/domain/repositories/order_repository.dart';
import 'package:rsc_mobile/features/profile/domain/usecases/get_order_by_id_usecase.dart';
import 'package:rsc_mobile/features/track/domain/entities/rider_location_entity.dart';

class _Payments implements PaymentRepository {
  /// Null makes verify fail, like the 502s seen on production.
  String? verifyStatus;
  int checkouts = 0;

  @override
  Future<VerifyPaymentResponseModel> verifyPayment(String reference) async {
    final status = verifyStatus;
    if (status == null) throw Exception('502');
    return VerifyPaymentResponseModel(status: status, orderStatus: '');
  }

  @override
  Future<RetryPaymentResponseModel> retryPayment(String orderId) async {
    checkouts++;
    return RetryPaymentResponseModel(
      masterOrderId: orderId,
      reference: 'ref',
      checkoutUrl: 'https://momentpay.io/checkout/x',
      status: 'PENDING',
    );
  }

  @override
  Future<InitiatePaymentResponseModel> initiatePayment(
    InitiatePaymentRequestModel request,
  ) => throw UnimplementedError();

  @override
  Future<PlatformChargesEntity> getPlatformCharges() =>
      throw UnimplementedError();
}

class _Orders implements OrderRepository {
  /// Null makes the order lookup fail.
  String? status = 'PENDING_PAYMENT';

  @override
  Future<OrderHistoryEntity> getOrderById(String id) async {
    final value = status;
    if (value == null) throw Exception('offline');
    return OrderHistoryEntity(
      id: id,
      paymentReference: 'ref',
      deliveryCode: '',
      status: value,
      deliveryMode: 'DELIVERY',
      deliveryAddress: '',
      subtotal: 0,
      deliveryFee: 0,
      vat: 0,
      total: 0,
      createdAt: DateTime(2026),
      subOrders: const [],
      lineItems: const [],
    );
  }

  @override
  Future<List<OrderHistoryEntity>> getOrders() => throw UnimplementedError();

  @override
  Future<ReorderResponseModel> getReorderDetails(String orderId) =>
      throw UnimplementedError();

  @override
  Future<RiderLocationEntity?> getRiderLocation(String orderId) =>
      throw UnimplementedError();

  @override
  Stream<RiderLocationEntity> streamRiderLocation(
    String orderId, {
    void Function(bool isReconnecting)? onConnectionStatusChanged,
  }) => throw UnimplementedError();
}

void main() {
  group('payment return URL', () {
    const config = AppConfig.production;

    test('is a web address in every environment', () {
      for (final c in [
        AppConfig.development,
        AppConfig.staging,
        AppConfig.production,
      ]) {
        expect(Uri.parse(c.paymentRedirectBase).scheme, 'https');
      }
    });

    test('matches the return page with or without a query', () {
      expect(config.isPaymentReturnUrl('https://dineout.ng/tracking'), isTrue);
      expect(
        config.isPaymentReturnUrl('https://dineout.ng/tracking?reference=a'),
        isTrue,
      );
      expect(config.isPaymentReturnUrl('https://dineout.ng/tracking/'), isTrue);
    });

    test('ignores other pages', () {
      for (final url in [
        'https://momentpay.io/checkout/x?r',
        'https://momentpay.io/?next=https://dineout.ng/tracking',
        'https://dineout.ng.evil.com/tracking',
        'https://dineout.ng/tracking-help',
        'http://dineout.ng/tracking',
      ]) {
        expect(config.isPaymentReturnUrl(url), isFalse, reason: url);
      }
    });
  });

  group('payment result', () {
    late _Payments payments;
    late _Orders orders;
    late PaymentCubit cubit;
    late int paidCalls;

    setUp(() async {
      payments = _Payments();
      orders = _Orders();
      paidCalls = 0;
      cubit = PaymentCubit(
        const BuildPaymentPayloadUseCase(AppConfig.production),
        InitiatePaymentUseCase(payments),
        GetPlatformChargesUseCase(payments),
        VerifyPaymentUseCase(payments),
        RetryPaymentUseCase(payments),
        GetOrderByIdUseCase(orders),
        onPaid: () async => paidCalls++,
        retryDelay: Duration.zero,
      );
      await cubit.retryPaymentForOrder('order-1');
    });

    tearDown(() => cubit.close());

    test('verify success completes the payment', () async {
      payments.verifyStatus = 'SUCCESS';
      await cubit.verifyPaymentResult('ref');
      expect(cubit.state.status, PaymentStatus.success);
      expect(paidCalls, 1);
    });

    test('a paid order wins when verify is down', () async {
      orders.status = 'CONFIRMED';
      await cubit.verifyPaymentResult('ref', userClosed: true);
      expect(cubit.state.status, PaymentStatus.success);
      expect(paidCalls, 1);
    });

    test('verify down and order unpaid is never called cancelled', () async {
      for (final userClosed in [true, false]) {
        await cubit.verifyPaymentResult('ref', userClosed: userClosed);
        expect(cubit.state.status, PaymentStatus.unconfirmed);
      }
      expect(paidCalls, 0);
    });

    test('closing the page without paying is cancelled', () async {
      payments.verifyStatus = 'PENDING';
      await cubit.verifyPaymentResult('ref', userClosed: true);
      expect(cubit.state.status, PaymentStatus.cancelled);
    });

    test('still pending after returning is unconfirmed, not failed', () async {
      payments.verifyStatus = 'PENDING';
      await cubit.verifyPaymentResult('ref');
      expect(cubit.state.status, PaymentStatus.unconfirmed);
    });

    test('a definite failure is failed', () async {
      payments.verifyStatus = 'FAILED';
      await cubit.verifyPaymentResult('ref');
      expect(cubit.state.status, PaymentStatus.failed);
    });

    group('paying again after an unconfirmed payment', () {
      setUp(() => cubit.verifyPaymentResult('ref'));

      test('completes instead when the order turns out paid', () async {
        orders.status = 'CONFIRMED';
        await cubit.retryPaymentForOrder('order-1');
        expect(cubit.state.status, PaymentStatus.success);
        expect(payments.checkouts, 1);
      });

      test('is held back while the order cannot be checked', () async {
        orders.status = null;
        await cubit.retryPaymentForOrder('order-1');
        expect(cubit.state.status, PaymentStatus.unconfirmed);
        expect(payments.checkouts, 1);
      });

      test('goes ahead when the order is still unpaid', () async {
        await cubit.retryPaymentForOrder('order-1');
        expect(cubit.state.status, PaymentStatus.initiated);
        expect(payments.checkouts, 2);
      });
    });
  });
}
