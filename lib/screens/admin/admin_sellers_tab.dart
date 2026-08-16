import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../models/seller.dart';
import '../../models/seller_verification.dart';
import '../../state/admin/admin_controller.dart';
import '../../utils/formatters.dart';
import '../../widgets/common/async_view.dart';

/// Sellers tab: pending verification requests + every seller.
class AdminSellersTab extends ConsumerWidget {
  const AdminSellersTab({super.key});

  Future<void> _review(
    BuildContext context,
    WidgetRef ref,
    SellerVerification verification,
    VerificationStatus status,
  ) async {
    final approved = status == VerificationStatus.approved;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(approved ? 'Approve verification' : 'Reject verification'),
        content: Text(approved
            ? 'Mark "${verification.documentType}" as approved? The seller will be verified.'
            : 'Reject "${verification.documentType}"? You can add a note later.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(approved ? 'Approve' : 'Reject'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref
          .read(adminVerificationsProvider.notifier)
          .review(verification.id, status);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final verificationsAsync = ref.watch(adminVerificationsProvider);
    final sellersAsync = ref.watch(adminSellersProvider);

    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          const Text(
            'Verification requests',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          AsyncView(
            value: verificationsAsync,
            onRetry: () => ref.invalidate(adminVerificationsProvider),
            builder: (verifications) {
              final pending = verifications
                  .where((v) => v.status == VerificationStatus.pending)
                  .toList();
              if (pending.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text('No pending requests.',
                      style: TextStyle(color: Colors.grey)),
                );
              }
              return Column(
                children: [
                  for (final v in pending)
                    Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        title: Text(
                          v.documentType,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                            'Submitted ${Formatters.dateTime(v.createdAt)}'),
                        isThreeLine: true,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Reject',
                              icon: const Icon(Icons.close,
                                  color: AppColors.error),
                              onPressed: () => _review(
                                  context, ref, v, VerificationStatus.rejected),
                            ),
                            IconButton(
                              tooltip: 'Approve',
                              icon: const Icon(Icons.check,
                                  color: AppColors.success),
                              onPressed: () => _review(
                                  context, ref, v, VerificationStatus.approved),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          const Text(
            'All sellers',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          AsyncView(
            value: sellersAsync,
            onRetry: () => ref.invalidate(adminSellersProvider),
            builder: (sellers) {
              return Column(
                children: [
                  for (final seller in sellers) _SellerRow(seller: seller),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SellerRow extends ConsumerWidget {
  const _SellerRow({required this.seller});

  final Seller seller;

  Future<void> _confirm(BuildContext context, WidgetRef ref, bool active) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(active ? 'Activate seller' : 'Deactivate seller'),
        content: Text(
            '${seller.shopName} will be ${active ? 'active' : 'inactive'} on the platform.'),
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
      await ref.read(adminSellersProvider.notifier).setActive(seller.id, active);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(child: Text(seller.shopName.characters.first)),
      title: Text(seller.shopName,
          style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(
        [
          seller.city,
          seller.state,
          seller.isVerified ? 'Verified' : 'Not verified',
        ]
            .where((s) => s != null && s.trim().isNotEmpty)
            .join(' • '),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Switch(
        value: seller.isActive,
        onChanged: (active) => _confirm(context, ref, active),
      ),
    );
  }
}
