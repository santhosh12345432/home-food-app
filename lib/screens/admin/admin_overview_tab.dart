import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../state/admin/admin_controller.dart';
import '../../utils/formatters.dart';
import '../../widgets/common/async_view.dart';

/// Overview tab: platform-level numbers computed server-side.
class AdminOverviewTab extends ConsumerWidget {
  const AdminOverviewTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(adminStatsProvider);

    return Scaffold(
      body: AsyncView(
        value: statsAsync,
        onRetry: () => ref.invalidate(adminStatsProvider),
        builder: (stats) {
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(adminStatsProvider),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    _StatCard(
                      label: 'Revenue',
                      value: Formatters.price(stats.revenue),
                      icon: Icons.account_balance_wallet_outlined,
                    ),
                    const SizedBox(width: 12),
                    _StatCard(
                      label: 'Orders today',
                      value: '${stats.ordersToday}',
                      icon: Icons.today_outlined,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _StatCard(
                      label: 'Total orders',
                      value: '${stats.orders}',
                      icon: Icons.receipt_long_outlined,
                    ),
                    const SizedBox(width: 12),
                    _StatCard(
                      label: 'Delivered',
                      value: '${stats.deliveredOrders}',
                      icon: Icons.check_circle_outline,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _StatCard(
                      label: 'Users',
                      value: '${stats.users}',
                      icon: Icons.people_outline,
                    ),
                    const SizedBox(width: 12),
                    _StatCard(
                      label: 'Active users',
                      value: '${stats.activeUsers}',
                      icon: Icons.person_outline,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _StatCard(
                      label: 'Sellers',
                      value: '${stats.sellers}',
                      icon: Icons.storefront_outlined,
                    ),
                    const SizedBox(width: 12),
                    _StatCard(
                      label: 'Verified',
                      value: '${stats.verifiedSellers}',
                      icon: Icons.verified_outlined,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _StatCard(
                      label: 'Partners',
                      value: '${stats.deliveryPartners}',
                      icon: Icons.delivery_dining_outlined,
                    ),
                    const SizedBox(width: 12),
                    _StatCard(
                      label: 'Verified',
                      value: '${stats.verifiedDeliveryPartners}',
                      icon: Icons.verified_outlined,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _AlertCard(
                  icon: Icons.badge_outlined,
                  title: 'Pending verifications',
                  value: '${stats.pendingVerifications}',
                  highlight: stats.pendingVerifications > 0,
                ),
                const SizedBox(height: 10),
                _AlertCard(
                  icon: Icons.report_problem_outlined,
                  title: 'Open complaints',
                  value: '${stats.openComplaints}',
                  highlight: stats.openComplaints > 0,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.divider),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: AppColors.primary),
            const SizedBox(height: 10),
            Text(
              value,
              style: const TextStyle(
                  fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                  fontSize: 12, color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _AlertCard extends StatelessWidget {
  const _AlertCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.highlight,
  });

  final IconData icon;
  final String title;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final color = highlight ? AppColors.warning : AppColors.textSecondary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Text(title,
                style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
          Text(
            value,
            style: TextStyle(
                fontSize: 18, fontWeight: FontWeight.w800, color: color),
          ),
        ],
      ),
    );
  }
}
