import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../models/address.dart';
import '../../state/providers.dart';
import '../../widgets/common/async_view.dart';
import '../../widgets/common/empty_state.dart';

/// Saved addresses. When [selectable] is true (pushed with `extra: true`),
/// tapping an address pops with the selected one for checkout.
class AddressesScreen extends ConsumerWidget {
  const AddressesScreen({super.key, this.selectable = false});

  final bool selectable;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final addressesAsync = ref.watch(addressesControllerProvider);

    return Scaffold(
      appBar: AppBar(title: Text(selectable ? 'Choose address' : 'Addresses')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.newAddress),
        icon: const Icon(Icons.add),
        label: const Text('Add address'),
      ),
      body: AsyncView(
        value: addressesAsync,
        onRetry: () => ref.invalidate(addressesControllerProvider),
        builder: (list) {
          if (list.isEmpty) {
            return const EmptyState(
              icon: Icons.location_on_outlined,
              title: 'No saved addresses',
              subtitle: 'Add an address so we know where to deliver.',
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            itemCount: list.length,
            itemBuilder: (context, index) {
              final address = list[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _AddressTile(
                  address: address,
                  selectable: selectable,
                  onTap: () {
                    if (selectable) {
                      context.pop(address);
                    } else {
                      context.push(
                        AppRoutes.editAddress(address.id),
                        extra: address,
                      );
                    }
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _AddressTile extends ConsumerWidget {
  const _AddressTile({
    required this.address,
    required this.selectable,
    required this.onTap,
  });

  final Address address;
  final bool selectable;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              if (selectable)
                Icon(
                  address.isDefault
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  color: address.isDefault
                      ? AppColors.primary
                      : AppColors.textHint,
                )
              else
                const Icon(Icons.location_on_outlined,
                    color: AppColors.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          address.label,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        if (address.isDefault) ...[
                          const SizedBox(width: 6),
                          const _DefaultChip(),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      address.fullLine,
                      style: const TextStyle(
                          fontSize: 13, color: AppColors.textSecondary),
                    ),
                    if (address.contactPhone != null &&
                        address.contactPhone!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        '${address.contactName ?? ''} · ${address.contactPhone}',
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textSecondary),
                      ),
                    ],
                  ],
                ),
              ),
              if (!selectable)
                PopupMenuButton<String>(
                  onSelected: (value) => _handleAction(context, ref, value),
                  itemBuilder: (context) => [
                    if (!address.isDefault)
                      const PopupMenuItem(
                          value: 'default', child: Text('Set as default')),
                    const PopupMenuItem(value: 'edit', child: Text('Edit')),
                    const PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleAction(
      BuildContext context, WidgetRef ref, String value) async {
    final controller = ref.read(addressesControllerProvider.notifier);
    switch (value) {
      case 'default':
        await controller.setDefault(address.id);
      case 'edit':
        context.push(AppRoutes.editAddress(address.id), extra: address);
      case 'delete':
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Delete address?'),
            content: Text(address.fullLine),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Delete'),
              ),
            ],
          ),
        );
        if (confirmed == true) {
          await controller.remove(address.id);
        }
    }
  }
}

class _DefaultChip extends StatelessWidget {
  const _DefaultChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Text(
        'Default',
        style: TextStyle(
            fontSize: 11,
            color: AppColors.primary,
            fontWeight: FontWeight.w700),
      ),
    );
  }
}
