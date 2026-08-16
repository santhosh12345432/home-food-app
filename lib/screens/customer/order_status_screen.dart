import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/errors/app_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../models/order.dart';
import '../../state/orders/orders_controller.dart';
import '../../state/payment/payment_controller.dart';
import '../../state/providers.dart';
import '../../utils/formatters.dart';
import '../../widgets/common/async_view.dart';

/// Live order tracking. Subscribes to realtime `orders` updates for this
/// order so status changes (seller accepted, cooking, delivered, ...) appear
/// without a manual refresh.
class OrderStatusScreen extends ConsumerStatefulWidget {
  const OrderStatusScreen({super.key, required this.orderId});

  final String orderId;

  @override
  ConsumerState<OrderStatusScreen> createState() => _OrderStatusScreenState();
}

class _OrderStatusScreenState extends ConsumerState<OrderStatusScreen> {
  RealtimeChannel? _channel;
  bool _cancelling = false;
  bool _retryingPayment = false;

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  void _subscribe() {
    final client = ref.read(supabaseClientProvider);
    _channel = client
        .channel('order-status-${widget.orderId}')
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
            ref.invalidate(myOrdersProvider);
          },
        )
        .subscribe();
  }

  @override
  void dispose() {
    _channel?.unsubscribe();
    super.dispose();
  }

  Future<void> _cancelOrder() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel this order?'),
        content: const Text(
            'You can only cancel while the order is still unaccepted.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep order'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cancel order'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _cancelling = true);
    try {
      final order =
          ref.read(orderDetailProvider(widget.orderId)).valueOrNull;
      await ref
          .read(orderRepositoryProvider)
          .cancelOrder(widget.orderId, reason: 'Cancelled by customer');
      if (order?.paymentStatus == PaymentStatus.success) {
        try {
          await ref
              .read(paymentGatewayServiceProvider)
              .createRefund(orderId: widget.orderId);
        } catch (_) {
          _toast('Order cancelled. Refund will be processed shortly.');
        }
      }
      ref.invalidate(orderDetailProvider(widget.orderId));
      ref.invalidate(myOrdersProvider);
    } on AppException catch (error) {
      _toast(error.message);
    } catch (_) {
      _toast('Could not cancel the order. It may already be accepted.');
    } finally {
      if (mounted) setState(() => _cancelling = false);
    }
  }

  Future<void> _retryPayment(Order order) async {
    setState(() => _retryingPayment = true);
    try {
      final created = OrderCreationResult(
        orderId: order.id,
        orderNumber: order.orderNumber,
        paymentId: '',
        paymentStatus: order.paymentStatus,
        subtotal: order.subtotal,
        deliveryFee: order.deliveryFee,
        discount: order.discount,
        total: order.total,
      );
      await ref.read(paymentControllerProvider.notifier).pay(created);
      if (!mounted) return;
      _toast('Payment completed. Your order is confirmed.');
      ref.invalidate(orderDetailProvider(widget.orderId));
      ref.invalidate(myOrdersProvider);
    } on AppException catch (error) {
      _toast(error.message);
    } catch (_) {
      _toast('Payment could not be completed.');
    } finally {
      if (mounted) setState(() => _retryingPayment = false);
    }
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
      appBar: AppBar(title: const Text('Order status')),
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
    final canCancel = order.status == OrderStatus.placed;
    final needsPayment = order.paymentMethod?.isOnline == true &&
        order.status.isActive &&
        (order.paymentStatus == PaymentStatus.pending ||
            order.paymentStatus == PaymentStatus.processing ||
            order.paymentStatus == PaymentStatus.failed);

    return RefreshIndicator(
      onRefresh: () async =>
          ref.invalidate(orderDetailProvider(widget.orderId)),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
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
              Text(
                _formatDate(order.createdAt),
                style: const TextStyle(
                    fontSize: 13, color: AppColors.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${order.orderType == OrderType.delivery ? 'Delivery' : 'Pickup'} · ${order.paymentStatus.label}',
            style: const TextStyle(
                fontSize: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),

          if (order.status == OrderStatus.cancelled ||
              order.status == OrderStatus.refundPending ||
              order.status == OrderStatus.refunded) ...[
            _CancelledCard(
              status: order.status,
              reason: order.cancellationReason,
            ),
            const SizedBox(height: 16),
          ] else
            _StatusTimeline(order: order),

          if (needsPayment) ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _retryingPayment ? null : () => _retryPayment(order),
              icon: const Icon(Icons.lock_reset),
              label: Text(_retryingPayment
                  ? 'Starting payment…'
                  : 'Complete payment'),
            ),
          ],

          if (canCancel) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _cancelling ? null : _cancelOrder,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.error,
              ),
              icon: const Icon(Icons.close),
              label: Text(_cancelling ? 'Cancelling…' : 'Cancel order'),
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
                      style: const TextStyle(
                          color: AppColors.textSecondary),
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
                label: 'Delivery fee',
                value: Formatters.price(order.deliveryFee)),
          if (order.discount > 0)
            _BillRow(
              label: 'Coupon discount',
              value: '-${Formatters.price(order.discount)}',
              valueColor: AppColors.success,
            ),
          const SizedBox(height: 6),
          _BillRow(label: 'Total', value: Formatters.price(order.total), bold: true),
        ],
      ),
    );
  }
}

class _StatusTimeline extends StatelessWidget {
  const _StatusTimeline({required this.order});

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
                index: i,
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
    required this.index,
    required this.label,
    required this.active,
    required this.done,
  });

  final int index;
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

class _CancelledCard extends StatelessWidget {
  const _CancelledCard({required this.status, this.reason});

  final OrderStatus status;
  final String? reason;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.cancel_outlined, color: AppColors.error),
              const SizedBox(width: 8),
              Text(
                status.label,
                style: const TextStyle(
                    color: AppColors.error,
                    fontWeight: FontWeight.w800),
              ),
            ],
          ),
          if (reason != null && reason!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              reason!,
              style: const TextStyle(
                  fontSize: 13, color: AppColors.textSecondary),
            ),
          ],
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
