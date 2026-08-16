import 'package:equatable/equatable.dart';

/// One open delivery in the partner's request pool.
class DeliveryRequest extends Equatable {
  const DeliveryRequest({
    required this.orderId,
    required this.orderNumber,
    required this.subtotal,
    required this.deliveryFee,
    required this.total,
    required this.createdAt,
    required this.shopName,
    this.city,
    this.pickupLat,
    this.pickupLng,
    this.items = const [],
  });

  final String orderId;
  final String orderNumber;
  final double subtotal;
  final double deliveryFee;
  final double total;
  final DateTime createdAt;
  final String shopName;
  final String? city;
  final double? pickupLat;
  final double? pickupLng;
  final List<DeliveryRequestItem> items;

  factory DeliveryRequest.fromMap(Map<String, dynamic> map) {
    final rawItems = map['items'];
    final items = <DeliveryRequestItem>[];
    if (rawItems is List) {
      for (final item in rawItems) {
        if (item is Map) {
          items.add(DeliveryRequestItem.fromMap(Map<String, dynamic>.from(item)));
        }
      }
    }
    return DeliveryRequest(
      orderId: map['order_id'] as String,
      orderNumber: map['order_number'] as String? ?? '',
      subtotal: (map['subtotal'] as num?)?.toDouble() ?? 0,
      deliveryFee: (map['delivery_fee'] as num?)?.toDouble() ?? 0,
      total: (map['total'] as num?)?.toDouble() ?? 0,
      createdAt: DateTime.tryParse(map['created_at'] as String) ??
          DateTime.now(),
      shopName: map['shop_name'] as String? ?? '',
      city: map['city'] as String?,
      pickupLat: (map['pickup_lat'] as num?)?.toDouble(),
      pickupLng: (map['pickup_lng'] as num?)?.toDouble(),
      items: items,
    );
  }

  @override
  List<Object?> get props => [
        orderId,
        orderNumber,
        subtotal,
        deliveryFee,
        total,
        createdAt,
        shopName,
        city,
        pickupLat,
        pickupLng,
        items,
      ];
}

class DeliveryRequestItem extends Equatable {
  const DeliveryRequestItem({
    this.foodId,
    required this.name,
    required this.price,
    required this.quantity,
  });

  final String? foodId;
  final String name;
  final double price;
  final int quantity;

  factory DeliveryRequestItem.fromMap(Map<String, dynamic> map) {
    return DeliveryRequestItem(
      foodId: map['food_id'] as String?,
      name: map['name'] as String? ?? 'Item',
      price: (map['price'] as num?)?.toDouble() ?? 0,
      quantity: map['quantity'] as int? ?? 0,
    );
  }

  @override
  List<Object?> get props => [foodId, name, price, quantity];
}
