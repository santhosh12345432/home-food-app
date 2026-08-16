import 'dart:async';

import 'package:razorpay_flutter/razorpay_flutter.dart';

import '../core/config/env_config.dart';

/// Outcome of a Razorpay checkout session.
class RazorpayResult {
  const RazorpayResult({
    required this.success,
    this.paymentId,
    this.orderId,
    this.signature,
    this.errorCode,
    this.errorMessage,
  });

  final bool success;
  final String? paymentId;
  final String? orderId;
  final String? signature;
  final String? errorCode;
  final String? errorMessage;
}

/// Thin wrapper over the official razorpay_flutter SDK.
///
/// Checkout only works when `RAZORPAY_KEY_ID` is configured at build time.
class RazorpayService {
  RazorpayService();

  Razorpay? _razorpay;

  bool get isConfigured => EnvConfig.razorpayKeyId.isNotEmpty;

  /// Opens the Razorpay checkout for a server-created order.
  Future<RazorpayResult> openCheckout({
    required String orderId,
    required int amountInPaise,
    required String orderNumber,
    String? customerName,
    String? customerEmail,
    String? customerPhone,
  }) async {
    final razorpay = _razorpay ??= Razorpay();
    final completer = Completer<RazorpayResult>();

    void onSuccess(PaymentSuccessResponse response) {
      completer.complete(RazorpayResult(
        success: true,
        paymentId: response.paymentId,
        orderId: response.orderId,
        signature: response.signature,
      ));
    }

    void onError(PaymentFailureResponse response) {
      completer.complete(RazorpayResult(
        success: false,
        errorCode: response.code?.toString(),
        errorMessage: response.message,
      ));
    }

    void onExternal(ExternalWalletResponse response) {
      completer.complete(RazorpayResult(
        success: false,
        errorCode: 'EXTERNAL_WALLET',
        errorMessage: response.walletName,
      ));
    }

    razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, onSuccess);
    razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, onError);
    razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, onExternal);

    try {
      razorpay.open({
        'key': EnvConfig.razorpayKeyId,
        'order_id': orderId,
        'amount': amountInPaise,
        'currency': 'INR',
        'name': 'HomeFood',
        'description': 'Order $orderNumber',
        'prefill': {
          'name': customerName ?? '',
          'email': customerEmail ?? '',
          'contact': customerPhone ?? '',
        },
        'theme': {'color': '#FF5A1F'},
      });
    } on Exception catch (error) {
      completer.complete(RazorpayResult(
        success: false,
        errorMessage: error.toString(),
      ));
    }

    return completer.future;
  }

  void dispose() {
    _razorpay?.clear();
    _razorpay = null;
  }
}
