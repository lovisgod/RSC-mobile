import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../cart/domain/entities/cart_entity.dart';
import '../../../cart/presentation/cubit/cart_cubit.dart';
import '../../../profile/domain/usecases/get_order_by_id_usecase.dart';
import '../../../profile/presentation/cubit/order_history_cubit.dart';
import '../../../track/presentation/cubit/track_cubit.dart';
import '../../data/models/initiate_payment_response_model.dart';
import '../../data/models/ussd_bank.dart';
import '../../data/models/verify_payment_response_model.dart';
import '../../domain/usecases/build_payment_payload_usecase.dart';
import '../../domain/usecases/get_platform_charges_usecase.dart';
import '../../domain/usecases/initiate_payment_usecase.dart';
import '../../domain/usecases/retry_payment_usecase.dart';
import '../../domain/usecases/verify_payment_usecase.dart';
import 'checkout_state.dart';
import 'payment_state.dart';

class PaymentCubit extends Cubit<PaymentState> {
  PaymentCubit(
    this._buildPayload,
    this._initiatePayment,
    this._getPlatformCharges,
    this._verifyPayment,
    this._retryPayment,
    this._getOrderById, {
    @visibleForTesting this.onPaid,
    @visibleForTesting this.retryDelay = const Duration(seconds: 2),
  }) : super(const PaymentState());

  final BuildPaymentPayloadUseCase _buildPayload;
  final InitiatePaymentUseCase _initiatePayment;
  final GetPlatformChargesUseCase _getPlatformCharges;
  final VerifyPaymentUseCase _verifyPayment;
  final RetryPaymentUseCase _retryPayment;
  final GetOrderByIdUseCase _getOrderById;

  /// Replaces the cart/orders/tracking refresh in tests.
  final Future<void> Function()? onPaid;
  final Duration retryDelay;

  /// Order statuses that only follow a successful payment.
  static const Set<String> _paidOrderStatuses = {
    'CONFIRMED',
    'PREPARING',
    'PARTIALLY_READY',
    'PARTIALLY_FULFILLED',
    'READY',
    'OUT_FOR_DELIVERY',
    'DELIVERED',
  };

  void switchMethod(PaymentMethod method) {
    emit(state.copyWith(selectedMethod: method));
  }

  void updateCardNumber(String value) {
    emit(state.copyWith(cardNumber: value));
  }

  void updateCardExpiry(String value) {
    emit(state.copyWith(cardExpiry: value));
  }

  void updateCardCvv(String value) {
    emit(state.copyWith(cardCvv: value));
  }

  void selectUssdBank(UssdBank bank) {
    emit(state.copyWith(selectedUssdBank: bank));
  }

  /// Builds the payload from the cart + checkout selections, calls the
  /// backend, and stores the Moment handoff details. On success the screen
  /// listens for [PaymentStatus.initiated] and opens the Moment WebView.
  Future<void> initiatePaymentWithBackend(
    CartEntity cart,
    CheckoutState checkoutState,
  ) async {
    if (!await _canStartPayment()) return;
    debugPrint('[RSC Payment] Initiating payment...');
    emit(
      state.copyWith(
        status: PaymentStatus.initiating,
        clearInitiateResult: true,
        clearError: true,
      ),
    );

    try {
      // 1. Fetch platform charges
      final charges = await _getPlatformCharges();

      // 2. Build payload with charges
      final request = _buildPayload(
        cart: cart,
        checkout: checkoutState,
        platformCharges: charges,
      );

      // 3. Initiate payment
      final result = await _initiatePayment(request);
      if (isClosed) return;

      developer.log('Payment initiated → $result', name: 'PaymentCubit');
      debugPrint('[RSC Payment] ✅ Initiated. reference: ${result.reference}');
      debugPrint('[RSC Payment] checkoutUrl: ${result.checkoutUrl}');

      emit(
        state.copyWith(
          status: PaymentStatus.initiated,
          initiateResult: result,
          reference: result.reference,
          clearError: true,
        ),
      );
    } catch (e) {
      if (isClosed) return;
      emit(
        state.copyWith(
          status: PaymentStatus.failed,
          // StateError carries the coordinate-safety-net message from
          // BuildPaymentPayloadUseCase — show it so the user knows to
          // re-enter their address rather than just "payment failed".
          errorMessage: e is AuthException
              ? e.message
              : e is StateError
              ? e.message
              : AppStrings.paymentFailed,
        ),
      );
    }
  }

  /// Re-initiates payment for an existing PENDING_PAYMENT order. Emits the
  /// same [PaymentStatus.initiated] state as the checkout flow, so whichever
  /// screen is listening opens the Moment WebView the same way.
  Future<void> retryPaymentForOrder(String orderId) async {
    if (!await _canStartPayment()) return;
    debugPrint('[RSC Payment] Retrying payment for order: $orderId');
    emit(
      state.copyWith(
        status: PaymentStatus.initiating,
        clearInitiateResult: true,
        clearError: true,
      ),
    );

    try {
      final result = await _retryPayment(orderId);
      if (isClosed) return;

      debugPrint(
        '[RSC Payment] ✅ Retry initiated. reference: ${result.reference}',
      );
      debugPrint('[RSC Payment] checkoutUrl: ${result.checkoutUrl}');

      emit(
        state.copyWith(
          status: PaymentStatus.initiated,
          initiateResult: InitiatePaymentResponseModel(
            checkoutUrl: result.checkoutUrl,
            reference: result.reference,
            masterOrderId: result.masterOrderId,
          ),
          reference: result.reference,
          clearError: true,
        ),
      );
    } catch (e) {
      if (isClosed) return;
      emit(
        state.copyWith(
          status: PaymentStatus.failed,
          errorMessage: e is AuthException
              ? e.message
              : AppStrings.paymentFailed,
        ),
      );
    }
  }

  /// Upper bound on one verify call. The verify endpoint can hang (observed
  /// a full 30s Dio receive timeout after a cancelled checkout), and the UI
  /// shows a spinner for as long as this runs.
  static const Duration _verifyTimeout = Duration(seconds: 10);

  /// Confirms the outcome of the Moment handoff by reference. Called both
  /// when the WebView intercepts the return redirect (success path) and when
  /// the user manually closes the WebView (safety net).
  ///
  /// [userClosed] is set when the user backed out of the WebView: a single
  /// check is made so they aren't left waiting on a payment they abandoned.
  ///
  /// The order itself is the second opinion whenever verify doesn't say
  /// SUCCESS, since the backend also learns of payments straight from Moment.
  /// If neither can answer, the result is [PaymentStatus.unconfirmed].
  Future<void> verifyPaymentResult(
    String reference, {
    bool userClosed = false,
  }) async {
    if (isClosed) return;
    debugPrint('[RSC Payment] Verifying payment: $reference');
    emit(state.copyWith(status: PaymentStatus.verifying, clearError: true));

    final attempts = userClosed ? 1 : 2;
    VerifyPaymentResponseModel? result;
    for (var attempt = 1; attempt <= attempts; attempt++) {
      result = await _tryVerify(reference);
      if (isClosed) return;

      if ((result?.isSuccess ?? false) || await _isOrderPaid() == true) {
        await _completePayment();
        return;
      }
      if (isClosed) return;

      // A definite failure won't change; pending or unreachable might.
      if (result != null && !result.isPending) break;
      if (attempt < attempts) {
        await Future<void>.delayed(retryDelay);
        if (isClosed) return;
      }
    }

    final status = switch (result) {
      null => PaymentStatus.unconfirmed,
      _ when userClosed => PaymentStatus.cancelled,
      VerifyPaymentResponseModel(isPending: true) => PaymentStatus.unconfirmed,
      _ => PaymentStatus.failed,
    };
    debugPrint('[RSC Payment] Not confirmed as paid: ${status.name}');
    emit(
      state.copyWith(
        status: status,
        errorMessage: status == PaymentStatus.failed
            ? AppStrings.paymentFailed
            : null,
      ),
    );
  }

  /// Null when the verify endpoint couldn't give an answer.
  Future<VerifyPaymentResponseModel?> _tryVerify(String reference) async {
    try {
      final result = await _verifyPayment(reference).timeout(_verifyTimeout);
      debugPrint(
        '[RSC Payment] Verify result: status=${result.status} '
        'orderStatus=${result.orderStatus}',
      );
      return result;
    } catch (e) {
      debugPrint('[RSC Payment] Verify error: $e');
      return null;
    }
  }

  /// Whether the order behind the last checkout has been paid for, or null
  /// when that couldn't be checked.
  Future<bool?> _isOrderPaid() async {
    final orderId = state.initiateResult?.masterOrderId;
    if (orderId == null || orderId.isEmpty) return null;
    try {
      final order = await _getOrderById(orderId).timeout(_verifyTimeout);
      debugPrint('[RSC Payment] Order status: ${order.status}');
      return _paidOrderStatuses.contains(order.status.toUpperCase());
    } catch (e) {
      debugPrint('[RSC Payment] Order check failed: $e');
      return null;
    }
  }

  /// Guards against charging twice: after an unconfirmed payment, the order is
  /// checked again before another checkout may start.
  Future<bool> _canStartPayment() async {
    if (state.status != PaymentStatus.unconfirmed) return true;
    emit(state.copyWith(status: PaymentStatus.verifying, clearError: true));

    final isPaid = await _isOrderPaid();
    if (isClosed) return false;
    if (isPaid == false) return true;
    if (isPaid == true) {
      await _completePayment();
    } else {
      emit(state.copyWith(status: PaymentStatus.unconfirmed));
    }
    return false;
  }

  Future<void> _completePayment() async {
    if (isClosed) return;
    debugPrint('[RSC Payment] ✅ Payment SUCCESS');
    emit(state.copyWith(status: PaymentStatus.success));
    try {
      await (onPaid ?? _handlePostPaymentSuccess)();
    } catch (e) {
      // The payment stands even if refreshing the screens behind it fails.
      debugPrint('[RSC Payment] Post-payment refresh failed: $e');
    }
  }

  /// Clears the cart, refreshes order history and tracks the order that was
  /// just paid for — not simply the first active one, which could be an older
  /// order still waiting for payment.
  Future<void> _handlePostPaymentSuccess() async {
    getIt<CartCubit>().clearCart();
    debugPrint('[RSC Payment] Cart cleared');
    await getIt<OrderHistoryCubit>().loadOrders();
    final orderId = state.initiateResult?.masterOrderId;
    debugPrint('[RSC Payment] Loading paid order: $orderId');
    if (orderId == null || orderId.isEmpty) {
      await getIt<TrackCubit>().loadActiveOrder();
    } else {
      await getIt<TrackCubit>().loadSpecificOrder(orderId);
    }
  }
}
