import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../cart/domain/entities/cart_entity.dart';
import '../../../cart/presentation/cubit/cart_cubit.dart';
import '../../../profile/presentation/cubit/order_history_cubit.dart';
import '../../../track/presentation/cubit/track_cubit.dart';
import '../../data/models/initiate_payment_response_model.dart';
import '../../data/models/ussd_bank.dart';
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
  ) : super(const PaymentState());

  final BuildPaymentPayloadUseCase _buildPayload;
  final InitiatePaymentUseCase _initiatePayment;
  final GetPlatformChargesUseCase _getPlatformCharges;
  final VerifyPaymentUseCase _verifyPayment;
  final RetryPaymentUseCase _retryPayment;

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
  /// when the WebView intercepts the tracking redirect (success path) and
  /// when the user manually closes the WebView (safety net).
  ///
  /// [userClosed] is set when the user backed out of the WebView: a single
  /// check is made (no PENDING retry), and anything other than SUCCESS —
  /// including a timeout — ends in [PaymentStatus.cancelled] so the screen
  /// is never left spinning for a payment the user abandoned.
  Future<void> verifyPaymentResult(
    String reference, {
    bool isRetry = false,
    bool userClosed = false,
  }) async {
    if (isClosed) return;
    debugPrint('[RSC Payment] Verifying payment: $reference');
    emit(state.copyWith(status: PaymentStatus.verifying, clearError: true));

    try {
      final result = await _verifyPayment(reference).timeout(_verifyTimeout);
      if (isClosed) return;

      debugPrint(
        '[RSC Payment] Verify result: status=${result.status} '
        'orderStatus=${result.orderStatus}',
      );

      if (result.isSuccess) {
        debugPrint('[RSC Payment] ✅ Payment SUCCESS — navigating to track');
        emit(state.copyWith(status: PaymentStatus.success));
        await _handlePostPaymentSuccess();
        return;
      }

      if (userClosed) {
        debugPrint('[RSC Payment] ✋ Not paid after user closed — cancelled');
        emit(state.copyWith(status: PaymentStatus.cancelled));
        return;
      }

      if (result.isPending && !isRetry) {
        debugPrint('[RSC Payment] ⏳ Payment PENDING — retrying in 2s...');
        await Future.delayed(const Duration(seconds: 2));
        if (isClosed) return;
        await verifyPaymentResult(reference, isRetry: true);
        return;
      }

      debugPrint('[RSC Payment] ❌ Payment FAILED: ${result.status}');
      emit(
        state.copyWith(
          status: PaymentStatus.failed,
          errorMessage: AppStrings.paymentFailed,
        ),
      );
    } catch (e) {
      if (isClosed) return;
      debugPrint('[RSC Payment] Verify error: $e');
      emit(
        userClosed
            ? state.copyWith(status: PaymentStatus.cancelled)
            : state.copyWith(
                status: PaymentStatus.failed,
                errorMessage: AppStrings.couldNotVerifyPayment,
              ),
      );
    }
  }

  /// Clears the cart and refreshes order history/tracking so the Track tab
  /// shows the new order as soon as the shell switches to it.
  Future<void> _handlePostPaymentSuccess() async {
    getIt<CartCubit>().clearCart();
    debugPrint('[RSC Payment] Cart cleared');
    await getIt<OrderHistoryCubit>().loadOrders();
    debugPrint('[RSC Payment] Loading active order...');
    await getIt<TrackCubit>().loadActiveOrder();
  }
}
