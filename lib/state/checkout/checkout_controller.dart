import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/app_exception.dart';
import '../../models/order.dart';
import '../providers.dart';

class CheckoutState {
  const CheckoutState({
    this.orderType = OrderType.delivery,
    this.paymentMethod = PaymentMethod.upi,
    this.addressId,
    this.couponCode = '',
  });

  final OrderType orderType;
  final PaymentMethod paymentMethod;
  final String? addressId;
  final String couponCode;

  CheckoutState copyWith({
    OrderType? orderType,
    PaymentMethod? paymentMethod,
    String? addressId,
    String? couponCode,
  }) {
    return CheckoutState(
      orderType: orderType ?? this.orderType,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      addressId: addressId ?? this.addressId,
      couponCode: couponCode ?? this.couponCode,
    );
  }
}

/// Checkout choices. All amounts are recalculated server-side by the
/// `preview_order` / `create_order` RPCs - nothing here is trusted.
class CheckoutController extends Notifier<CheckoutState> {
  @override
  CheckoutState build() => const CheckoutState();

  void setOrderType(OrderType value) =>
      state = state.copyWith(orderType: value);

  void setPaymentMethod(PaymentMethod value) =>
      state = state.copyWith(paymentMethod: value);

  void setAddressId(String? value) =>
      state = state.copyWith(addressId: value);

  void setCouponCode(String value) =>
      state = state.copyWith(couponCode: value);

  void reset() => state = const CheckoutState();

  /// Places the order server-side and syncs the local cart.
  Future<OrderCreationResult> placeOrder() async {
    final cartId = ref.read(cartControllerProvider).valueOrNull?.cartId;
    if (cartId == null || cartId.isEmpty) {
      throw const AppException('Your cart is empty');
    }

    final created = await ref.read(orderRepositoryProvider).createOrder(
          cartId: cartId,
          addressId:
              state.orderType == OrderType.delivery ? state.addressId : null,
          orderType: state.orderType,
          paymentMethod: state.paymentMethod,
          couponCode: state.couponCode,
        );

    // The server already cleared the cart; sync the local copy.
    await ref.read(cartControllerProvider.notifier).clear();
    return created;
  }
}

final checkoutControllerProvider =
    NotifierProvider<CheckoutController, CheckoutState>(CheckoutController.new);

/// Live, server-recalculated bill for the current checkout choices.
final checkoutPreviewProvider = FutureProvider<OrderPreview>((ref) {
  final options = ref.watch(checkoutControllerProvider);
  final cartId = ref.watch(cartControllerProvider).valueOrNull?.cartId ?? '';
  if (cartId.isEmpty) throw const AppException('Your cart is empty');
  return ref.watch(orderRepositoryProvider).previewOrder(
        cartId: cartId,
        addressId:
            options.orderType == OrderType.delivery ? options.addressId : null,
        orderType: options.orderType,
        couponCode: options.couponCode,
      );
});
