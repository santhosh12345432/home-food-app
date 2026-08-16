import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../models/delivery_assignment.dart';
import '../../state/delivery/delivery_controller.dart';
import '../../state/providers.dart';
import '../../utils/formatters.dart';
import '../../widgets/common/async_view.dart';
import '../../widgets/common/empty_state.dart';

/// The partner's own deliveries - active first, history below.
class MyDeliveriesScreen extends ConsumerStatefulWidget {
  const MyDeliveriesScreen({super.key});

  @override
  ConsumerState<MyDeliveriesScreen> createState() =>
      _MyDeliveriesScreenState();
}

class _MyDeliveriesScreenState extends ConsumerState<MyDeliveriesScreen> {
  RealtimeChannel? _channel;

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  void _subscribe() {
    final partnerId = ref.read(deliveryPartnerProvider).valueOrNull?.id;
    if (partnerId == null) return;

    final client = ref.read(supabaseClientProvider);
    _channel = client
        .channel('my-deliveries-$partnerId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'delivery_assignments',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'delivery_partner_id',
            value: partnerId,
          ),
          callback: (payload) => ref.invalidate(myDeliveriesProvider),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'delivery_assignments',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'delivery_partner_id',
            value: partnerId,
          ),
          callback: (payload) => ref.invalidate(myDeliveriesProvider),
        )
        .subscribe();
  }

  @override
  void dispose() {
    _channel?.unsubscribe();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final deliveriesAsync = ref.watch(myDeliveriesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('My deliveries')),
      body: AsyncView(
        value: deliveriesAsync,
        onRetry: () => ref.invalidate(myDeliveriesProvider),
        builder: (deliveries) {
          if (deliveries.isEmpty) {
            return const EmptyState(
              icon: Icons.delivery_dining_outlined,
              title: 'No deliveries yet',
              subtitle: 'Claim a request and it will show up here.',
            );
          }
          deliveries.sort((a, b) {
            final aDone = a.status == DeliveryFlowStatus.delivered;
            final bDone = b.status == DeliveryFlowStatus.delivered;
            if (aDone != bDone) return aDone ? 1 : -1;
            return b.createdAt.compareTo(a.createdAt);
          });
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(myDeliveriesProvider),
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              itemCount: deliveries.length,
              itemBuilder: (context, index) =>
                  _DeliveryTile(assignment: deliveries[index]),
            ),
          );
        },
      ),
    );
  }
}

class _DeliveryTile extends ConsumerWidget {
  const _DeliveryTile({required this.assignment});

  final DeliveryAssignment assignment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final order = assignment.order;
    final label = order?.orderNumber ?? assignment.orderId;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          onTap: () => context.push(
            AppRoutes.deliveryTask(assignment.id),
          ),
          leading: CircleAvatar(
            backgroundColor: _statusColor.withValues(alpha: 0.12),
            child: Icon(_statusIcon, color: _statusColor),
          ),
          title: Text(
            'Order $label',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          subtitle: Text(
            '${assignment.status.label} · '
            '${order?.items.length ?? 0} items · '
            '${assignment.distanceKm != null ? Formatters.distance(assignment.distanceKm) : ''}',
          ),
          trailing: Text(
            Formatters.price(assignment.deliveryFee),
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.success,
            ),
          ),
        ),
      ),
    );
  }

  Color get _statusColor => assignment.status == DeliveryFlowStatus.delivered
      ? AppColors.success
      : AppColors.primary;

  IconData get _statusIcon =>
      assignment.status == DeliveryFlowStatus.delivered
          ? Icons.check_circle_outline
          : Icons.delivery_dining_outlined;
}
