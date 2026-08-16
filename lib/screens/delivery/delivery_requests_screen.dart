import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/errors/app_exception.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../models/delivery_request.dart';
import '../../state/delivery/delivery_controller.dart';
import '../../state/providers.dart';
import '../../utils/formatters.dart';
import '../../widgets/common/async_view.dart';
import '../../widgets/common/empty_state.dart';

/// Open delivery requests, plus the online/offline switch.
class DeliveryRequestsScreen extends ConsumerStatefulWidget {
  const DeliveryRequestsScreen({super.key});

  @override
  ConsumerState<DeliveryRequestsScreen> createState() =>
      _DeliveryRequestsScreenState();
}

class _DeliveryRequestsScreenState extends ConsumerState<DeliveryRequestsScreen> {
  RealtimeChannel? _channel;
  String? _claimingOrderId;

  @override
  void initState() {
    super.initState();
    final client = ref.read(supabaseClientProvider);
    _channel = client
        .channel('delivery-requests')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'orders',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'order_type',
            value: 'DELIVERY',
          ),
          callback: (payload) => ref.invalidate(deliveryRequestsProvider),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'orders',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'order_type',
            value: 'DELIVERY',
          ),
          callback: (payload) => ref.invalidate(deliveryRequestsProvider),
        )
        .subscribe();
  }

  @override
  void dispose() {
    _channel?.unsubscribe();
    super.dispose();
  }

  Future<void> _claim(DeliveryRequest request) async {
    setState(() => _claimingOrderId = request.orderId);
    try {
      final assignmentId = await ref
          .read(deliveryRequestsProvider.notifier)
          .claim(request.orderId);
      if (mounted) {
        context.push(AppRoutes.deliveryTask(assignmentId));
      }
    } on AppException catch (error) {
      _toast(error.message);
      ref.invalidate(deliveryRequestsProvider);
    } catch (_) {
      _toast('Could not claim this order. Try again.');
    } finally {
      if (mounted) setState(() => _claimingOrderId = null);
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
    final partner = ref.watch(deliveryPartnerProvider).valueOrNull;
    final online = partner?.isOnline ?? false;
    final requestsAsync = ref.watch(deliveryRequestsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Delivery requests'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Switch(
                value: online,
                onChanged: (value) => ref
                    .read(deliveryPartnerProvider.notifier)
                    .toggleOnline(value),
                activeThumbColor: AppColors.success,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: online
                ? AppColors.success.withValues(alpha: 0.08)
                : AppColors.divider,
            child: Text(
              online
                  ? 'You are online - new requests appear here.'
                  : 'You are offline. Turn on the switch to accept deliveries.',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: online ? AppColors.success : AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: AsyncView(
              value: requestsAsync,
              onRetry: () => ref.invalidate(deliveryRequestsProvider),
              builder: (requests) {
                if (requests.isEmpty) {
                  return const EmptyState(
                    icon: Icons.tour_outlined,
                    title: 'No requests right now',
                    subtitle:
                        'Orders ready for delivery will appear here. Stay online!',
                  );
                }
                return RefreshIndicator(
                  onRefresh: () async =>
                      ref.invalidate(deliveryRequestsProvider),
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    itemCount: requests.length,
                    itemBuilder: (context, index) => _RequestCard(
                      request: requests[index],
                      online: online,
                      claiming: _claimingOrderId == requests[index].orderId,
                      onClaim: () => _claim(requests[index]),
                    ),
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

class _RequestCard extends StatelessWidget {
  const _RequestCard({
    required this.request,
    required this.online,
    required this.claiming,
    required this.onClaim,
  });

  final DeliveryRequest request;
  final bool online;
  final bool claiming;
  final VoidCallback onClaim;

  @override
  Widget build(BuildContext context) {
    final itemsSummary = request.items.isEmpty
        ? ''
        : request.items
            .map((item) => '${item.quantity}× ${item.name}')
            .join(', ');

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      request.shopName,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w800),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    Formatters.price(request.deliveryFee),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.success,
                    ),
                  ),
                ],
              ),
              if (request.city != null && request.city!.trim().isNotEmpty)
                Text(
                  request.city!,
                  style: const TextStyle(
                      fontSize: 13, color: AppColors.textSecondary),
                ),
              const SizedBox(height: 6),
              Text(
                'Order ${request.orderNumber} · ${Formatters.dateTime(request.createdAt)}',
                style: const TextStyle(
                    fontSize: 12, color: AppColors.textSecondary),
              ),
              if (itemsSummary.isNotEmpty)
                Text(
                  itemsSummary,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 13, color: AppColors.textSecondary),
                ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Order total ${Formatters.price(request.total)}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  FilledButton.icon(
                    onPressed: online && !claiming ? onClaim : null,
                    icon: claiming
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.bolt_outlined),
                    label: Text(claiming ? 'Claiming…' : 'Claim'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
