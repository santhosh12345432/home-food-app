import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/app_exception.dart';
import '../../models/order.dart';
import '../auth/auth_state.dart';
import '../providers.dart';

/// Outcome of paying for a placed order.
class PaymentResult {
  const PaymentResult({required this.order, this.onlinePaid = false});

  final OrderCreationResult order;
  final bool onlinePaid;
}

/// Drives the Razorpay checkout after `create_order`.
///
/// - Cash on Delivery needs no gateway and completes immediately.
/// - Online payment creates a Razorpay order (edge function), opens the
///   checkout, then verifies the signature server-side before marking paid.
class PaymentController extends AsyncNotifier<PaymentResult?> {
  @override
  Future<PaymentResult?> build() async => null;

  Future<void> pay(OrderCreationResult order) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final razorpay = ref.read(razorpayServiceProvider);
      final gateway = ref.read(paymentGatewayServiceProvider);
      final auth = ref.read(authControllerProvider).valueOrNull;

      if (order.paymentStatus == PaymentStatus.cashOnDelivery) {
        return PaymentResult(order: order);
      }

      if (!razorpay.isConfigured) {
        throw const AppException(
            'Online payments are not configured on this build. '
            'Choose Cash on Delivery, or set RAZORPAY_KEY_ID.');
      }

      final rzOrder =
          await gateway.createRazorpayOrder(orderId: order.orderId);

      String? customerName;
      String? customerEmail;
      String? customerPhone;
      if (auth is AuthAuthenticated) {
        customerName = auth.user.fullName;
        customerEmail = auth.user.email;
        customerPhone = auth.user.phone;
      }

      final result = await razorpay.openCheckout(
        orderId: rzOrder.orderId,
        amountInPaise: rzOrder.amountInPaise,
        orderNumber: order.orderNumber,
        customerName: customerName,
        customerEmail: customerEmail,
        customerPhone: customerPhone,
      );

      if (!result.success ||
          result.paymentId == null ||
          result.signature == null) {
        throw AppException(
          'Payment was not completed. Your order #${order.orderNumber} is '
          'saved - you can retry paying from the order screen.',
          result.errorMessage,
        );
      }

      await gateway.verifyRazorpayPayment(
        orderId: rzOrder.orderId,
        paymentId: result.paymentId!,
        signature: result.signature!,
      );
      return PaymentResult(order: order, onlinePaid: true);
    });
  }
}

final paymentControllerProvider =
    AsyncNotifierProvider<PaymentController, PaymentResult?>(
        PaymentController.new);
