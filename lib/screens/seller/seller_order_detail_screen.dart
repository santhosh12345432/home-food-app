import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/errors/app_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../models/order.dart';
import '../../state/orders/orders_controller.dart';
import '../../state/providers.dart';
import '../../state/seller/seller_controller.dart';
import '../../utils/formatters.dart';
import '../../widgets/common/async_view.dart';
import '../../widgets/order/status_chip.dart';

/// Full view of a seller's order with kitchen actions.
class SellerOrderDetailScreen extends ConsumerStatefulWidget {
  const SellerOrderDetailScreen({super.key, required this.orderId});

  final String orderId;

  @override
  ConsumerState<SellerOrderDetailScreen> createState() =>
      _SellerOrderDetailScreenState();
}

class _SellerOrderDetailScreenState
    extends ConsumerState<SellerOrderDetailScreen> {
  RealtimeChannel? _channel;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final client = ref.read(supabaseClientProvider);
    _channel = client
        .channel('seller-order-${widget.orderId}')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'orders',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'id',
            value: widget.orderId,
          ),
          callback: (payload) {
            ref.invalidate(orderDetailProvider(widget.orderId));
            ref.invalidate(sellerOrdersProvider);
          },
        )
        .subscribe();
  }

  @override
  void dispose() {
    _channel?.unsubscribe();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } on AppException catch (error) {
      _toast(error.message);
    } catch (_) {
      _toast('Something went wrong. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _advance(OrderStatus status) => _run(() async {
        await ref
            .read(sellerOrdersProvider.notifier)
            .updateStatus(widget.orderId, status);
        ref.invalidate(orderDetailProvider(widget.orderId));
      });

  Future<void> _reject() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reject this order?'),
        content: const Text(
            'Rejecting restores the items to your stock. You can only '
            'reject orders that have not been fulfilled.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    await _run(() async {
      await ref
          .read(sellerOrdersProvider.notifier)
          .cancel(widget.orderId, reason: 'Rejected by seller');
      ref.invalidate(orderDetailProvider(widget.orderId));
    });
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final orderAsync = ref.watch(orderDetailProvider(widget.orderId));

    return Scaffold(
      appBar: AppBar(title: const Text('Order')),
      body: AsyncView(
        value: orderAsync,
        onRetry: () => ref.invalidate(orderDetailProvider(widget.orderId)),
        builder: (order) {
          if (order == null) {
            return const Center(child: Text('Order not found'));
          }
          return _buildOrder(order);
        },
      ),
    );
  }

  Widget _buildOrder(Order order) {
    final actions = _actionsFor(order);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Order #${order.orderNumber}',
                style: const TextStyle(
                    fontSize: 20, fontWeight: FontWeight.w800),
              ),
            ),
            OrderStatusChip(status: order.status),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          '${_formatDate(order.createdAt)} · '
          '${order.orderType == OrderType.delivery ? 'Delivery' : 'Pickup'} · '
          '${order.paymentStatus.label}',
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 16),

        if (order.status == OrderStatus.cancelled ||
            order.status == OrderStatus.refundPending ||
            order.status == OrderStatus.refunded)
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.error.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              order.cancellationReason ?? order.status.label,
              style: const TextStyle(color: AppColors.error),
            ),
          )
        else
          _Timeline(order: order),

        if (actions.isNotEmpty) ...[
          const SizedBox(height: 20),
          for (final action in actions)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: action,
            ),
        ],

        const SizedBox(height: 20),
        const Text('Items',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        for (final item in order.items)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Text('${item.quantity} ×',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    item.foodName,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                ),
                Text(Formatters.price(item.lineTotal)),
              ],
            ),
          ),

        const Divider(height: 28),
        _BillRow(label: 'Subtotal', value: Formatters.price(order.subtotal)),
        if (order.deliveryFee > 0)
          _BillRow(
              label: 'Delivery fee', value: Formatters.price(order.deliveryFee)),
        if (order.discount > 0)
          _BillRow(
            label: 'Coupon discount',
            value: '-${Formatters.price(order.discount)}',
            valueColor: AppColors.success,
          ),
        const SizedBox(height: 6),
        _BillRow(label: 'Total', value: Formatters.price(order.total), bold: true),
      ],
    );
  }

  List<Widget> _actionsFor(Order order) {
    switch (order.status) {
      case OrderStatus.placed:
        return [
          FilledButton.icon(
            onPressed: _busy ? null : () => _advance(OrderStatus.accepted),
            icon: const Icon(Icons.check),
            label: const Text('Accept order'),
          ),
          OutlinedButton.icon(
            onPressed: _busy ? null : _reject,
            style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.error),
            icon: const Icon(Icons.close),
            label: const Text('Reject order'),
          ),
        ];
      case OrderStatus.accepted:
        return [
          FilledButton.icon(
            onPressed: _busy ? null : () => _advance(OrderStatus.cooking),
            icon: const Icon(Icons.soup_kitchen_outlined),
            label: const Text('Start cooking'),
          ),
        ];
      case OrderStatus.cooking:
        return [
          FilledButton.icon(
            onPressed: _busy ? null : () => _advance(OrderStatus.ready),
            icon: const Icon(Icons.restaurant_outlined),
            label: const Text('Mark ready'),
          ),
        ];
      case OrderStatus.ready:
        if (order.orderType == OrderType.pickup) {
          return [
            FilledButton.icon(
              onPressed: _busy ? null : () => _advance(OrderStatus.delivered),
              icon: const Icon(Icons.flag_outlined),
              label: const Text('Handed over to customer'),
            ),
          ];
        }
        return const [
          _InfoTile(
            icon: Icons.two_wheeler,
            text: 'Order is ready. A delivery partner will pick it up.',
          ),
        ];
      default:
        return const [];
    }
  }
}

class _Timeline extends StatelessWidget {
  const _Timeline({required this.order});

  final Order order;

  List<OrderStatus> get _steps => order.orderType == OrderType.delivery
      ? const [
          OrderStatus.placed,
          OrderStatus.accepted,
          OrderStatus.cooking,
          OrderStatus.ready,
          OrderStatus.pickedUp,
          OrderStatus.outForDelivery,
          OrderStatus.delivered,
        ]
      : const [
          OrderStatus.placed,
          OrderStatus.accepted,
          OrderStatus.cooking,
          OrderStatus.ready,
          OrderStatus.delivered,
        ];

  @override
  Widget build(BuildContext context) {
    final steps = _steps;
    final currentIndex = steps.indexOf(order.status);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              order.status.label,
              style: const TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),
            for (var i = 0; i < steps.length; i++) ...[
              _StepRow(
                label: steps[i].label,
                active: i == currentIndex,
                done: i < currentIndex,
              ),
              if (i != steps.length - 1)
                Container(
                  width: 2,
                  height: 20,
                  margin: const EdgeInsets.only(left: 15),
                  color: i < currentIndex
                      ? AppColors.success
                      : AppColors.divider,
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.label,
    required this.active,
    required this.done,
  });

  final String label;
  final bool active;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final IconData icon;
    final Color color;
    if (done) {
      icon = Icons.check_circle;
      color = AppColors.success;
    } else if (active) {
      icon = Icons.radio_button_checked;
      color = AppColors.primary;
    } else {
      icon = Icons.radio_button_unchecked;
      color = AppColors.textHint;
    }

    return Row(
      children: [
        Icon(icon, size: 22, color: color),
        const SizedBox(width: 12),
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: active ? FontWeight.w800 : FontWeight.w500,
            color: active ? AppColors.textPrimary : AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text,
                style: const TextStyle(color: AppColors.textSecondary)),
          ),
        ],
      ),
    );
  }
}

class _BillRow extends StatelessWidget {
  const _BillRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.bold = false,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: AppColors.textSecondary,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w400,
              fontSize: bold ? 16 : 14,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: valueColor ?? AppColors.textPrimary,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
              fontSize: bold ? 16 : 14,
            ),
          ),
        ],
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
