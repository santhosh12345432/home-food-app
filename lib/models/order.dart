import 'package:equatable/equatable.dart';

/// Order lifecycle, mirrors the `order_status` DB enum.
enum OrderStatus {
  placed,
  accepted,
  cooking,
  ready,
  pickedUp,
  outForDelivery,
  delivered,
  cancelled,
  refundPending,
  refunded;

  static OrderStatus fromApi(String value) => switch (value.toUpperCase()) {
        'PLACED' => placed,
        'ACCEPTED' => accepted,
        'COOKING' => cooking,
        'READY' => ready,
        'PICKED_UP' => pickedUp,
        'OUT_FOR_DELIVERY' => outForDelivery,
        'DELIVERED' => delivered,
        'CANCELLED' => cancelled,
        'REFUND_PENDING' => refundPending,
        'REFUNDED' => refunded,
        _ => placed,
      };

  String get label => switch (this) {
        placed => 'Order placed',
        accepted => 'Accepted',
        cooking => 'Cooking',
        ready => 'Ready',
        pickedUp => 'Picked up',
        outForDelivery => 'Out for delivery',
        delivered => 'Delivered',
        cancelled => 'Cancelled',
        refundPending => 'Refund pending',
        refunded => 'Refunded',
      };

  String get apiValue => switch (this) {
        placed => 'PLACED',
        accepted => 'ACCEPTED',
        cooking => 'COOKING',
        ready => 'READY',
        pickedUp => 'PICKED_UP',
        outForDelivery => 'OUT_FOR_DELIVERY',
        delivered => 'DELIVERED',
        cancelled => 'CANCELLED',
        refundPending => 'REFUND_PENDING',
        refunded => 'REFUNDED',
      };

  bool get isActive => this != cancelled && this != delivered && this != refunded;
}

/// How the order is fulfilled. Mirrors the `order_type` DB enum.
enum OrderType {
  pickup,
  delivery;

  static OrderType fromApi(String value) =>
      value.toUpperCase() == 'DELIVERY' ? delivery : pickup;

  String get apiValue => this == delivery ? 'DELIVERY' : 'PICKUP';
}

/// Mirrors the `payment_status` DB enum.
enum PaymentStatus {
  pending,
  processing,
  success,
  failed,
  cancelled,
  refunded,
  cashOnDelivery;

  static PaymentStatus fromApi(String value) =>
      switch (value.toUpperCase()) {
        'PENDING' => pending,
        'PROCESSING' => processing,
        'SUCCESS' => success,
        'FAILED' => failed,
        'CANCELLED' => cancelled,
        'REFUNDED' => refunded,
        'CASH_ON_DELIVERY' => cashOnDelivery,
        _ => pending,
      };

  String get label => switch (this) {
        pending => 'Payment pending',
        processing => 'Processing',
        success => 'Paid',
        failed => 'Payment failed',
        cancelled => 'Payment cancelled',
        refunded => 'Refunded',
        cashOnDelivery => 'Cash on delivery',
      };
}

/// Mirrors the `payment_method` DB enum.
enum PaymentMethod {
  upi,
  card,
  netbanking,
  wallet,
  cashOnDelivery,
  other;

  static PaymentMethod fromApi(String? value) =>
      switch (value?.toUpperCase()) {
        'UPI' => upi,
        'CARD' => card,
        'NETBANKING' => netbanking,
        'WALLET' => wallet,
        'CASH_ON_DELIVERY' => cashOnDelivery,
        _ => other,
      };

  String get apiValue => switch (this) {
        upi => 'UPI',
        card => 'CARD',
        netbanking => 'NETBANKING',
        wallet => 'WALLET',
        cashOnDelivery => 'CASH_ON_DELIVERY',
        other => 'OTHER',
      };

  bool get isOnline => this != cashOnDelivery && this != other;
}

/// Snapshot of a food at the time the order was placed.
class OrderItem extends Equatable {
  const OrderItem({
    required this.id,
    required this.orderId,
    this.foodId,
    required this.foodName,
    this.foodImageUrl,
    required this.price,
    required this.quantity,
  });

  final String id;
  final String orderId;
  final String? foodId;
  final String foodName;
  final String? foodImageUrl;
  final double price;
  final int quantity;

  double get lineTotal => price * quantity;

  factory OrderItem.fromMap(Map<String, dynamic> map) {
    return OrderItem(
      id: map['id'] as String,
      orderId: map['order_id'] as String,
      foodId: map['food_id'] as String?,
      foodName: map['food_name'] as String? ?? 'Item',
      foodImageUrl: map['food_image_url'] as String?,
      price: (map['price'] as num?)?.toDouble() ?? 0,
      quantity: map['quantity'] as int? ?? 0,
    );
  }

  @override
  List<Object?> get props =>
      [id, orderId, foodId, foodName, foodImageUrl, price, quantity];
}

class Order extends Equatable {
  const Order({
    required this.id,
    required this.orderNumber,
    required this.customerId,
    required this.sellerId,
    this.addressId,
    required this.orderType,
    required this.status,
    required this.paymentStatus,
    this.paymentMethod,
    required this.subtotal,
    this.deliveryFee = 0,
    this.discount = 0,
    required this.total,
    this.cancellationReason,
    this.scheduledAt,
    this.deliveredAt,
    required this.createdAt,
    this.items = const [],
  });

  final String id;
  final String orderNumber;
  final String customerId;
  final String sellerId;
  final String? addressId;
  final OrderType orderType;
  final OrderStatus status;
  final PaymentStatus paymentStatus;
  final PaymentMethod? paymentMethod;
  final double subtotal;
  final double deliveryFee;
  final double discount;
  final double total;
  final String? cancellationReason;
  final DateTime? scheduledAt;
  final DateTime? deliveredAt;
  final DateTime createdAt;
  final List<OrderItem> items;

  factory Order.fromMap(Map<String, dynamic> map) {
    final rawItems = map['order_items'];
    final items = <OrderItem>[];
    if (rawItems is List) {
      for (final item in rawItems) {
        if (item is Map) {
          items.add(OrderItem.fromMap(Map<String, dynamic>.from(item)));
        }
      }
    }
    return Order(
      id: map['id'] as String,
      orderNumber: map['order_number'] as String? ?? '',
      customerId: map['customer_id'] as String,
      sellerId: map['seller_id'] as String,
      addressId: map['address_id'] as String?,
      orderType: OrderType.fromApi(map['order_type'] as String? ?? 'PICKUP'),
      status: OrderStatus.fromApi(map['status'] as String? ?? 'PLACED'),
      paymentStatus:
          PaymentStatus.fromApi(map['payment_status'] as String? ?? 'PENDING'),
      paymentMethod: PaymentMethod.fromApi(map['payment_method'] as String?),
      subtotal: (map['subtotal'] as num?)?.toDouble() ?? 0,
      deliveryFee: (map['delivery_fee'] as num?)?.toDouble() ?? 0,
      discount: (map['discount'] as num?)?.toDouble() ?? 0,
      total: (map['total'] as num?)?.toDouble() ?? 0,
      cancellationReason: map['cancellation_reason'] as String?,
      scheduledAt: map['scheduled_at'] != null
          ? DateTime.tryParse(map['scheduled_at'] as String)
          : null,
      deliveredAt: map['delivered_at'] != null
          ? DateTime.tryParse(map['delivered_at'] as String)
          : null,
      createdAt: DateTime.tryParse(map['created_at'] as String) ??
          DateTime.now(),
      items: items,
    );
  }

  @override
  List<Object?> get props => [
        id,
        orderNumber,
        customerId,
        sellerId,
        addressId,
        orderType,
        status,
        paymentStatus,
        paymentMethod,
        subtotal,
        deliveryFee,
        discount,
        total,
        cancellationReason,
        scheduledAt,
        deliveredAt,
        createdAt,
        items,
      ];
}

/// Server-recalculated amounts from `preview_order`.
class OrderPreview extends Equatable {
  const OrderPreview({
    required this.subtotal,
    required this.deliveryFee,
    required this.discount,
    required this.total,
    this.couponId,
    this.sellerId,
    this.items = const [],
  });

  final double subtotal;
  final double deliveryFee;
  final double discount;
  final double total;
  final String? couponId;
  final String? sellerId;
  final List<OrderItem> items;

  factory OrderPreview.fromMap(Map<String, dynamic> map) {
    final rawItems = map['items'];
    final items = <OrderItem>[];
    if (rawItems is List) {
      for (final item in rawItems) {
        if (item is Map) {
          items.add(OrderItem.fromMap({
            'id': '',
            'order_id': '',
            ...item,
          }));
        }
      }
    }
    return OrderPreview(
      subtotal: (map['subtotal'] as num?)?.toDouble() ?? 0,
      deliveryFee: (map['delivery_fee'] as num?)?.toDouble() ?? 0,
      discount: (map['discount'] as num?)?.toDouble() ?? 0,
      total: (map['total'] as num?)?.toDouble() ?? 0,
      couponId: map['coupon_id'] as String?,
      sellerId: map['seller_id'] as String?,
      items: items,
    );
  }

  @override
  List<Object?> get props =>
      [subtotal, deliveryFee, discount, total, couponId, sellerId, items];
}

/// Result of `create_order`.
class OrderCreationResult extends Equatable {
  const OrderCreationResult({
    required this.orderId,
    required this.orderNumber,
    required this.paymentId,
    required this.paymentStatus,
    required this.subtotal,
    required this.deliveryFee,
    required this.discount,
    required this.total,
  });

  final String orderId;
  final String orderNumber;
  final String paymentId;
  final PaymentStatus paymentStatus;
  final double subtotal;
  final double deliveryFee;
  final double discount;
  final double total;

  factory OrderCreationResult.fromMap(Map<String, dynamic> map) {
    return OrderCreationResult(
      orderId: map['order_id'] as String,
      orderNumber: map['order_number'] as String? ?? '',
      paymentId: map['payment_id'] as String,
      paymentStatus:
          PaymentStatus.fromApi(map['payment_status'] as String? ?? 'PENDING'),
      subtotal: (map['subtotal'] as num?)?.toDouble() ?? 0,
      deliveryFee: (map['delivery_fee'] as num?)?.toDouble() ?? 0,
      discount: (map['discount'] as num?)?.toDouble() ?? 0,
      total: (map['total'] as num?)?.toDouble() ?? 0,
    );
  }

  @override
  List<Object?> get props => [
        orderId,
        orderNumber,
        paymentId,
        paymentStatus,
        subtotal,
        deliveryFee,
        discount,
        total,
      ];
}
