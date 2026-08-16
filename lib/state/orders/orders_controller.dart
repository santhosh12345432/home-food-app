import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/order.dart';
import '../providers.dart';

/// The current user's order history.
final myOrdersProvider = FutureProvider<List<Order>>((ref) {
  return ref.watch(orderRepositoryProvider).fetchMyOrders();
});

/// A single order with its items. Re-invalidated by the realtime channel on
/// the order status screen so live updates flow in.
final orderDetailProvider = FutureProvider.family<Order?, String>(
    (ref, orderId) => ref.watch(orderRepositoryProvider).fetchOrderById(orderId));
