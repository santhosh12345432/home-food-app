import 'package:equatable/equatable.dart';

/// Aggregate numbers from `admin_dashboard_stats`.
class AdminStats extends Equatable {
  const AdminStats({
    required this.users,
    required this.activeUsers,
    required this.sellers,
    required this.verifiedSellers,
    required this.deliveryPartners,
    required this.verifiedDeliveryPartners,
    required this.orders,
    required this.ordersToday,
    required this.deliveredOrders,
    required this.revenue,
    required this.pendingVerifications,
    required this.openComplaints,
  });

  final int users;
  final int activeUsers;
  final int sellers;
  final int verifiedSellers;
  final int deliveryPartners;
  final int verifiedDeliveryPartners;
  final int orders;
  final int ordersToday;
  final int deliveredOrders;
  final double revenue;
  final int pendingVerifications;
  final int openComplaints;

  factory AdminStats.fromMap(Map<String, dynamic> map) {
    return AdminStats(
      users: map['users'] as int? ?? 0,
      activeUsers: map['active_users'] as int? ?? 0,
      sellers: map['sellers'] as int? ?? 0,
      verifiedSellers: map['verified_sellers'] as int? ?? 0,
      deliveryPartners: map['delivery_partners'] as int? ?? 0,
      verifiedDeliveryPartners:
          map['verified_delivery_partners'] as int? ?? 0,
      orders: map['orders'] as int? ?? 0,
      ordersToday: map['orders_today'] as int? ?? 0,
      deliveredOrders: map['delivered_orders'] as int? ?? 0,
      revenue: (map['revenue'] as num?)?.toDouble() ?? 0,
      pendingVerifications: map['pending_verifications'] as int? ?? 0,
      openComplaints: map['open_complaints'] as int? ?? 0,
    );
  }

  @override
  List<Object?> get props => [
        users,
        activeUsers,
        sellers,
        verifiedSellers,
        deliveryPartners,
        verifiedDeliveryPartners,
        orders,
        ordersToday,
        deliveredOrders,
        revenue,
        pendingVerifications,
        openComplaints,
      ];
}
