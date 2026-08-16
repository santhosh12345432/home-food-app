import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/order.dart';

/// Orders data access. All pricing/validation happens server-side via the
/// `preview_order` / `create_order` / `cancel_order` RPCs.
class OrderRepository {
  OrderRepository(this._client);

  final SupabaseClient _client;

  static const String _orderSelect = '*, order_items(*)';

  /// Server-recalculated totals for the current cart.
  Future<OrderPreview> previewOrder({
    required String cartId,
    String? addressId,
    OrderType orderType = OrderType.pickup,
    String? couponCode,
  }) async {
    final data = await _client.rpc('preview_order', params: {
      'p_cart_id': cartId,
      'p_address_id': addressId,
      'p_order_type': orderType.apiValue,
      'p_coupon_code': (couponCode == null || couponCode.trim().isEmpty)
          ? null
          : couponCode.trim(),
    });
    return OrderPreview.fromMap(Map<String, dynamic>.from(data as Map));
  }

  /// Creates the order server-side. Returns the created order + payment row.
  Future<OrderCreationResult> createOrder({
    required String cartId,
    String? addressId,
    OrderType orderType = OrderType.pickup,
    PaymentMethod paymentMethod = PaymentMethod.upi,
    String? couponCode,
    DateTime? scheduledAt,
  }) async {
    final data = await _client.rpc('create_order', params: {
      'p_cart_id': cartId,
      'p_address_id': addressId,
      'p_order_type': orderType.apiValue,
      'p_payment_method': paymentMethod.apiValue,
      'p_coupon_code': (couponCode == null || couponCode.trim().isEmpty)
          ? null
          : couponCode.trim(),
      'p_scheduled_at': scheduledAt?.toUtc().toIso8601String(),
    });
    return OrderCreationResult.fromMap(Map<String, dynamic>.from(data as Map));
  }

  Future<void> cancelOrder(String orderId, {String? reason}) async {
    await _client.rpc('cancel_order', params: {
      'p_order_id': orderId,
      'p_reason': reason,
    });
  }

  Future<List<Order>> fetchMyOrders() async {
    final rows = await _client
        .from('orders')
        .select(_orderSelect)
        .order('created_at', ascending: false)
        .limit(50);
    return rows.map(Order.fromMap).toList(growable: false);
  }

  Future<Order?> fetchOrderById(String orderId) async {
    final row = await _client
        .from('orders')
        .select(_orderSelect)
        .eq('id', orderId)
        .maybeSingle();
    if (row == null) return null;
    return Order.fromMap(row);
  }

  // ---- Seller side (Phase 4) ----

  Future<List<Order>> fetchSellerOrders(String sellerId) async {
    final rows = await _client
        .from('orders')
        .select(_orderSelect)
        .eq('seller_id', sellerId)
        .order('created_at', ascending: false)
        .limit(100);
    return rows.map(Order.fromMap).toList(growable: false);
  }

  /// Advances an order through the kitchen lifecycle. The DB validates both
  /// ownership and the status state machine - never trust the UI here.
  Future<void> sellerUpdateOrderStatus(
      String orderId, OrderStatus newStatus) async {
    await _client.rpc('seller_update_order_status', params: {
      'p_order_id': orderId,
      'p_new_status': newStatus.apiValue,
    });
  }

  /// Rejects/cancels an order the seller cannot fulfil.
  Future<void> sellerCancelOrder(String orderId, {String? reason}) async {
    await _client.rpc('seller_cancel_order', params: {
      'p_order_id': orderId,
      'p_reason': reason,
    });
  }
}
