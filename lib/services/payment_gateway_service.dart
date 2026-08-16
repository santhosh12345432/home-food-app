import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/errors/app_exception.dart';

/// Razorpay order created for the current order.
class RazorpayOrder {
  const RazorpayOrder({
    required this.keyId,
    required this.orderId,
    required this.amountInPaise,
    required this.currency,
  });

  final String keyId;
  final String orderId;
  final int amountInPaise;
  final String currency;

  factory RazorpayOrder.fromMap(Map<String, dynamic> map) {
    return RazorpayOrder(
      keyId: map['key'] as String? ?? '',
      orderId: map['order_id'] as String,
      amountInPaise: (map['amount'] as num?)?.toInt() ?? 0,
      currency: map['currency'] as String? ?? 'INR',
    );
  }
}

/// Client for the deployed `razorpay` Supabase Edge Function.
class PaymentGatewayService {
  PaymentGatewayService(this._client);

  final SupabaseClient _client;

  Future<RazorpayOrder> createRazorpayOrder({required String orderId}) async {
    final response = await _client.functions.invoke(
      'razorpay',
      body: {'action': 'create-order', 'order_id': orderId},
    );
    final data = _dataOrThrow(response, fallback: 'Could not start payment');
    return RazorpayOrder.fromMap(Map<String, dynamic>.from(data));
  }

  Future<void> verifyRazorpayPayment({
    required String orderId,
    required String paymentId,
    required String signature,
  }) async {
    final response = await _client.functions.invoke(
      'razorpay',
      body: {
        'action': 'verify-payment',
        'razorpay_order_id': orderId,
        'razorpay_payment_id': paymentId,
        'razorpay_signature': signature,
      },
    );
    _dataOrThrow(response, fallback: 'Payment could not be verified');
  }

  Future<void> createRefund({required String orderId}) async {
    final response = await _client.functions.invoke(
      'razorpay',
      body: {'action': 'create-refund', 'order_id': orderId},
    );
    _dataOrThrow(response, fallback: 'Refund could not be initiated');
  }

  Map<String, dynamic> _dataOrThrow(
    FunctionResponse response, {
    required String fallback,
  }) {
    if (response.status < 200 || response.status >= 300) {
      throw AppException(fallback);
    }
    if (response.data is Map) {
      return Map<String, dynamic>.from(response.data as Map);
    }
    throw AppException(fallback);
  }
}
