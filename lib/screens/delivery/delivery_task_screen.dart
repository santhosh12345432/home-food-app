import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/errors/app_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../models/delivery_assignment.dart';
import '../../state/delivery/delivery_controller.dart';
import '../../state/providers.dart';
import '../../utils/formatters.dart';
import '../../widgets/common/async_view.dart';

/// Live view of one delivery with the partner's action buttons.
class DeliveryTaskScreen extends ConsumerStatefulWidget {
  const DeliveryTaskScreen({super.key, required this.assignmentId});

  final String assignmentId;

  @override
  ConsumerState<DeliveryTaskScreen> createState() =>
      _DeliveryTaskScreenState();
}

class _DeliveryTaskScreenState extends ConsumerState<DeliveryTaskScreen> {
  RealtimeChannel? _channel;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  void _subscribe() {
    final client = ref.read(supabaseClientProvider);
    _channel = client
        .channel('delivery-task-${widget.assignmentId}')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'delivery_assignments',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'id',
            value: widget.assignmentId,
          ),
          callback: (payload) {
            ref.invalidate(deliveryTaskProvider(widget.assignmentId));
            ref.invalidate(myDeliveriesProvider);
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
      ref.invalidate(deliveryTaskProvider(widget.assignmentId));
      ref.invalidate(myDeliveriesProvider);
    } on AppException catch (error) {
      _toast(error.message);
      ref.invalidate(deliveryTaskProvider(widget.assignmentId));
    } catch (_) {
      _toast('Something went wrong. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _release() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Release this delivery?'),
        content: const Text(
            'The order goes back to the pool for another partner.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Release'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _run(() => ref
          .read(myDeliveriesProvider.notifier)
          .release(widget.assignmentId));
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
    final taskAsync = ref.watch(deliveryTaskProvider(widget.assignmentId));

    return Scaffold(
      appBar: AppBar(title: const Text('Delivery')),
      body: AsyncView(
        value: taskAsync,
        onRetry: () => ref.invalidate(deliveryTaskProvider(widget.assignmentId)),
        builder: (assignment) {
          if (assignment == null) {
            return const Center(child: Text('Delivery not found'));
          }
          return _buildTask(assignment);
        },
      ),
    );
  }

  Widget _buildTask(DeliveryAssignment assignment) {
    final order = assignment.order;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                order != null ? 'Order ${order.orderNumber}' : 'Delivery',
                style: const TextStyle(
                    fontSize: 20, fontWeight: FontWeight.w800),
              ),
            ),
            _StatusPill(status: assignment.status),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          '${Formatters.dateTime(assignment.createdAt)} · '
          '${assignment.distanceKm != null ? Formatters.distance(assignment.distanceKm) : 'distance unknown'}',
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 16),

        _SectionCard(
          title: 'Deliver to',
          child: order?.addressId != null
              ? _DropAddress(addressId: order!.addressId!)
              : const Text('No drop address recorded.',
                  style: TextStyle(color: AppColors.textSecondary)),
        ),

        const SizedBox(height: 12),
        if (order != null)
          _SectionCard(
            title: 'Items',
            child: Column(
              children: [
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
                const Divider(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total',
                        style: TextStyle(fontWeight: FontWeight.w800)),
                    Text(
                      Formatters.price(order.total),
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Your delivery fee',
                        style: TextStyle(color: AppColors.textSecondary)),
                    Text(
                      Formatters.price(assignment.deliveryFee),
                      style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.success),
                    ),
                  ],
                ),
              ],
            ),
          ),

        const SizedBox(height: 20),
        for (final action in _actionsFor(assignment)) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: action,
          ),
        ],
      ],
    );
  }

  List<Widget> _actionsFor(DeliveryAssignment assignment) {
    switch (assignment.status) {
      case DeliveryFlowStatus.assigned:
        return [
          FilledButton.icon(
            onPressed: _busy
                ? null
                : () => _run(() => ref
                    .read(myDeliveriesProvider.notifier)
                    .pickup(widget.assignmentId)),
            icon: const Icon(Icons.assignment_turned_in_outlined),
            label: const Text("I've picked up the order"),
          ),
          OutlinedButton.icon(
            onPressed: _busy ? null : _release,
            style:
                OutlinedButton.styleFrom(foregroundColor: AppColors.error),
            icon: const Icon(Icons.close),
            label: const Text('Release order'),
          ),
        ];
      case DeliveryFlowStatus.pickedUp:
        return [
          FilledButton.icon(
            onPressed: _busy
                ? null
                : () => _run(() => ref
                    .read(myDeliveriesProvider.notifier)
                    .start(widget.assignmentId)),
            icon: const Icon(Icons.near_me_outlined),
            label: const Text('Start delivery'),
          ),
        ];
      case DeliveryFlowStatus.outForDelivery:
        return [
          FilledButton.icon(
            onPressed: _busy
                ? null
                : () => _run(() => ref
                    .read(myDeliveriesProvider.notifier)
                    .complete(widget.assignmentId)),
            icon: const Icon(Icons.flag_outlined),
            label: const Text('Mark as delivered'),
          ),
        ];
      case DeliveryFlowStatus.delivered:
        return const [];
    }
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status});

  final DeliveryFlowStatus status;

  @override
  Widget build(BuildContext context) {
    final color = status == DeliveryFlowStatus.delivered
        ? AppColors.success
        : AppColors.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        status.label,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color),
      ),
    );
  }
}

class _DropAddress extends ConsumerWidget {
  const _DropAddress({required this.addressId});

  final String addressId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final addressAsync = ref.watch(deliveryDropAddressProvider(addressId));
    return addressAsync.when(
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(8),
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
      error: (_, __) => const Text('Drop address unavailable.',
          style: TextStyle(color: AppColors.textSecondary)),
      data: (address) {
        if (address == null) {
          return const Text('No drop address recorded.',
              style: TextStyle(color: AppColors.textSecondary));
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (address.label.isNotEmpty)
              Text(
                address.label,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            Text(
              address.fullLine,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            if (address.contactPhone != null &&
                address.contactPhone!.trim().isNotEmpty)
              Text(
                'Contact: ${address.contactPhone}',
                style: const TextStyle(
                    fontSize: 13, color: AppColors.textSecondary),
              ),
          ],
        );
      },
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary)),
            const SizedBox(height: 8),
            child,
          ],
        ),
      ),
    );
  }
}
