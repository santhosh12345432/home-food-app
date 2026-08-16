import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../models/order.dart';
import '../../state/providers.dart';
import '../../state/seller/seller_controller.dart';
import '../../utils/formatters.dart';
import '../../widgets/common/async_view.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/order/status_chip.dart';

enum _OrderFilter { all, newOrders, active, completed, cancelled }

/// Incoming orders for the seller's shop, with live updates.
class SellerOrdersScreen extends ConsumerStatefulWidget {
  const SellerOrdersScreen({super.key});

  @override
  ConsumerState<SellerOrdersScreen> createState() => _SellerOrdersScreenState();
}

class _SellerOrdersScreenState extends ConsumerState<SellerOrdersScreen> {
  RealtimeChannel? _channel;
  _OrderFilter _filter = _OrderFilter.all;

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  void _subscribe() {
    final sellerId = ref.read(sellerProvider).valueOrNull?.id;
    if (sellerId == null) return;

    final client = ref.read(supabaseClientProvider);
    _channel = client
        .channel('seller-orders-$sellerId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'orders',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'seller_id',
            value: sellerId,
          ),
          callback: (payload) => ref.invalidate(sellerOrdersProvider),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'orders',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'seller_id',
            value: sellerId,
          ),
          callback: (payload) => ref.invalidate(sellerOrdersProvider),
        )
        .subscribe();
  }

  @override
  void dispose() {
    _channel?.unsubscribe();
    super.dispose();
  }

  bool _matches(Order order) => switch (_filter) {
        _OrderFilter.all => true,
        _OrderFilter.newOrders => order.status == OrderStatus.placed,
        _OrderFilter.active => const [
            OrderStatus.accepted,
            OrderStatus.cooking,
            OrderStatus.ready,
            OrderStatus.pickedUp,
            OrderStatus.outForDelivery,
          ].contains(order.status),
        _OrderFilter.completed => order.status == OrderStatus.delivered,
        _OrderFilter.cancelled => const [
            OrderStatus.cancelled,
            OrderStatus.refundPending,
            OrderStatus.refunded,
          ].contains(order.status),
      };

  @override
  Widget build(BuildContext context) {
    final ordersAsync = ref.watch(sellerOrdersProvider);
    final newCount = (ordersAsync.valueOrNull ?? const <Order>[])
        .where((o) => o.status == OrderStatus.placed)
        .length;

    return Scaffold(
      appBar: AppBar(
        title: Text(newCount > 0 ? 'Orders ($newCount new)' : 'Orders'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _FilterChip(
                    label: 'All',
                    selected: _filter == _OrderFilter.all,
                    onTap: () => setState(() => _filter = _OrderFilter.all),
                  ),
                  _FilterChip(
                    label: 'New',
                    selected: _filter == _OrderFilter.newOrders,
                    onTap: () =>
                        setState(() => _filter = _OrderFilter.newOrders),
                  ),
                  _FilterChip(
                    label: 'Active',
                    selected: _filter == _OrderFilter.active,
                    onTap: () => setState(() => _filter = _OrderFilter.active),
                  ),
                  _FilterChip(
                    label: 'Completed',
                    selected: _filter == _OrderFilter.completed,
                    onTap: () =>
                        setState(() => _filter = _OrderFilter.completed),
                  ),
                  _FilterChip(
                    label: 'Cancelled',
                    selected: _filter == _OrderFilter.cancelled,
                    onTap: () =>
                        setState(() => _filter = _OrderFilter.cancelled),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: AsyncView(
              value: ordersAsync,
              onRetry: () => ref.invalidate(sellerOrdersProvider),
              builder: (orders) {
                final visible = orders.where(_matches).toList(growable: false);
                if (visible.isEmpty) {
                  return const EmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: 'No orders here',
                    subtitle: 'New orders from customers will appear here.',
                  );
                }
                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(sellerOrdersProvider);
                    await ref
                        .read(sellerProvider.notifier)
                        .refresh();
                  },
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: visible.length,
                    itemBuilder: (context, index) =>
                        _OrderCard(order: visible[index]),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
      ),
    );
  }
}

class _OrderCard extends ConsumerWidget {
  const _OrderCard({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final itemsLabel = order.items.isEmpty
        ? 'Order items'
        : '${order.items.length} item${order.items.length == 1 ? '' : 's'}';

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push(AppRoutes.sellerOrderDetail(order.id)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Order #${order.orderNumber}',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                    OrderStatusChip(status: order.status),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${_formatDate(order.createdAt)} · $itemsLabel · '
                  '${order.orderType == OrderType.delivery ? 'Delivery' : 'Pickup'}',
                  style: const TextStyle(
                      fontSize: 13, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 4),
                if (order.items.isNotEmpty)
                  Text(
                    order.items.map((item) => '${item.quantity}× ${item.foodName}')
                        .take(2)
                        .join(', '),
                    style: const TextStyle(
                        fontSize: 13, color: AppColors.textSecondary),
                    overflow: TextOverflow.ellipsis,
                  ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      order.paymentStatus.label,
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textSecondary),
                    ),
                    Text(
                      Formatters.price(order.total),
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String _formatDate(DateTime date) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
  final minute = date.minute.toString().padLeft(2, '0');
  final period = date.hour >= 12 ? 'PM' : 'AM';
  return '${date.day} ${months[date.month - 1]}, $hour:$minute $period';
}
