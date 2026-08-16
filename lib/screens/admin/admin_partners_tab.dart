import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/delivery_partner.dart';
import '../../state/admin/admin_controller.dart';
import '../../widgets/common/async_view.dart';

/// Partners tab: verify and manage delivery partners.
class AdminPartnersTab extends ConsumerWidget {
  const AdminPartnersTab({super.key});

  Future<void> _confirm(
    BuildContext context,
    WidgetRef ref,
    DeliveryPartner partner,
    bool active,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(active ? 'Activate partner' : 'Deactivate partner'),
        content: Text(
            'This partner will be ${active ? 'able to work' : 'blocked from working'} on the platform.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(active ? 'Activate' : 'Deactivate'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(adminPartnersProvider.notifier).setActive(partner.id, active);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final partnersAsync = ref.watch(adminPartnersProvider);

    return Scaffold(
      body: AsyncView(
        value: partnersAsync,
        onRetry: () => ref.invalidate(adminPartnersProvider),
        builder: (partners) {
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(adminPartnersProvider),
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(12),
              itemCount: partners.length,
              separatorBuilder: (context, index) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final partner = partners[index];
                return ListTile(
                  leading: CircleAvatar(
                    child: Icon(
                      partner.isOnline
                          ? Icons.delivery_dining
                          : Icons.delivery_dining_outlined,
                    ),
                  ),
                  title: Row(
                    children: [
                      Flexible(
                        child: Text(
                          partner.vehicleNumber ?? 'Delivery partner',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (partner.isOnline) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFF22A45D)
                                .withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'Online',
                            style: TextStyle(
                                fontSize: 10,
                                color: Color(0xFF22A45D),
                                fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ],
                  ),
                  subtitle: Text(
                    [
                      partner.vehicleType,
                      partner.isVerified ? 'Verified' : 'Not verified',
                    ]
                        .where((s) => s != null && s.trim().isNotEmpty)
                        .join(' • '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: partner.isVerified
                            ? 'Unverify'
                            : 'Verify',
                        icon: Icon(
                          partner.isVerified
                              ? Icons.verified
                              : Icons.verified_outlined,
                          color: partner.isVerified
                              ? const Color(0xFF22A45D)
                              : Colors.grey,
                        ),
                        onPressed: () => ref
                            .read(adminPartnersProvider.notifier)
                            .setVerified(partner.id, !partner.isVerified),
                      ),
                      Switch(
                        value: partner.isActive,
                        onChanged: (active) =>
                            _confirm(context, ref, partner, active),
                      ),
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
