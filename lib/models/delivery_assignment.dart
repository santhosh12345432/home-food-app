import 'package:equatable/equatable.dart';

import 'order.dart';

/// Mirrors the `delivery_flow_status` DB enum.
enum DeliveryFlowStatus {
  assigned,
  pickedUp,
  outForDelivery,
  delivered;

  static DeliveryFlowStatus fromApi(String value) =>
      switch (value.toUpperCase()) {
        'ASSIGNED' => assigned,
        'PICKED_UP' => pickedUp,
        'OUT_FOR_DELIVERY' => outForDelivery,
        'DELIVERED' => delivered,
        _ => assigned,
      };

  String get apiValue => switch (this) {
        assigned => 'ASSIGNED',
        pickedUp => 'PICKED_UP',
        outForDelivery => 'OUT_FOR_DELIVERY',
        delivered => 'DELIVERED',
      };

  String get label => switch (this) {
        assigned => 'Assigned',
        pickedUp => 'Picked up',
        outForDelivery => 'Out for delivery',
        delivered => 'Delivered',
      };
}

/// A delivery assignment, joined with its order (and the order's items).
class DeliveryAssignment extends Equatable {
  const DeliveryAssignment({
    required this.id,
    required this.orderId,
    this.deliveryPartnerId,
    required this.status,
    this.pickupLat,
    this.pickupLng,
    this.dropLat,
    this.dropLng,
    this.distanceKm,
    required this.deliveryFee,
    this.acceptedAt,
    this.pickedUpAt,
    this.deliveredAt,
    required this.createdAt,
    this.order,
  });

  final String id;
  final String orderId;
  final String? deliveryPartnerId;
  final DeliveryFlowStatus status;
  final double? pickupLat;
  final double? pickupLng;
  final double? dropLat;
  final double? dropLng;
  final double? distanceKm;
  final double deliveryFee;
  final DateTime? acceptedAt;
  final DateTime? pickedUpAt;
  final DateTime? deliveredAt;
  final DateTime createdAt;
  final Order? order;

  factory DeliveryAssignment.fromMap(Map<String, dynamic> map) {
    final rawOrder = map['orders'];
    return DeliveryAssignment(
      id: map['id'] as String,
      orderId: map['order_id'] as String,
      deliveryPartnerId: map['delivery_partner_id'] as String?,
      status: DeliveryFlowStatus.fromApi(map['status'] as String? ?? 'ASSIGNED'),
      pickupLat: (map['pickup_lat'] as num?)?.toDouble(),
      pickupLng: (map['pickup_lng'] as num?)?.toDouble(),
      dropLat: (map['drop_lat'] as num?)?.toDouble(),
      dropLng: (map['drop_lng'] as num?)?.toDouble(),
      distanceKm: (map['distance_km'] as num?)?.toDouble(),
      deliveryFee: (map['delivery_fee'] as num?)?.toDouble() ?? 0,
      acceptedAt: map['accepted_at'] != null
          ? DateTime.tryParse(map['accepted_at'] as String)
          : null,
      pickedUpAt: map['picked_up_at'] != null
          ? DateTime.tryParse(map['picked_up_at'] as String)
          : null,
      deliveredAt: map['delivered_at'] != null
          ? DateTime.tryParse(map['delivered_at'] as String)
          : null,
      createdAt: DateTime.tryParse(map['created_at'] as String) ??
          DateTime.now(),
      order: rawOrder is Map
          ? Order.fromMap(Map<String, dynamic>.from(rawOrder))
          : null,
    );
  }

  @override
  List<Object?> get props => [
        id,
        orderId,
        deliveryPartnerId,
        status,
        pickupLat,
        pickupLng,
        dropLat,
        dropLng,
        distanceKm,
        deliveryFee,
        acceptedAt,
        pickedUpAt,
        deliveredAt,
        createdAt,
        order,
      ];
}

/// Derived earnings summary from `delivery_partner_earnings`.
class DeliveryEarnings extends Equatable {
  const DeliveryEarnings({
    required this.completedCount,
    required this.totalEarned,
    required this.totalTrips,
  });

  final int completedCount;
  final double totalEarned;
  final int totalTrips;

  factory DeliveryEarnings.fromMap(Map<String, dynamic> map) {
    return DeliveryEarnings(
      completedCount: map['completed_count'] as int? ?? 0,
      totalEarned: (map['total_earned'] as num?)?.toDouble() ?? 0,
      totalTrips: map['total_trips'] as int? ?? 0,
    );
  }

  @override
  List<Object?> get props => [completedCount, totalEarned, totalTrips];
}
