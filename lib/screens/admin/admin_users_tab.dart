import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/profile.dart';
import '../../models/user_role.dart';
import '../../state/admin/admin_controller.dart';
import '../../widgets/common/async_view.dart';

/// Users tab: list every profile, toggle active, change roles.
class AdminUsersTab extends ConsumerWidget {
  const AdminUsersTab({super.key});

  Future<void> _confirmToggle(
      BuildContext context, WidgetRef ref, Profile user, bool active) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(active ? 'Activate user' : 'Deactivate user'),
        content: Text(active
            ? 'Allow ${user.fullName ?? user.email ?? 'this user'} to use the app?'
            : 'Block ${user.fullName ?? user.email ?? 'this user'} from the app?'),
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
      await ref.read(adminUsersProvider.notifier).setActive(user.id, active);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usersAsync = ref.watch(adminUsersProvider);

    return Scaffold(
      body: AsyncView(
        value: usersAsync,
        onRetry: () => ref.invalidate(adminUsersProvider),
        builder: (users) {
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(adminUsersProvider),
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(12),
              itemCount: users.length,
              separatorBuilder: (context, index) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final user = users[index];
                return ListTile(
                  leading: CircleAvatar(
                    child: Text(
                      (user.fullName ?? user.email ?? '?')
                          .characters
                          .first
                          .toUpperCase(),
                    ),
                  ),
                  title: Text(
                    user.fullName?.trim().isNotEmpty == true
                        ? user.fullName!
                        : (user.email ?? 'User'),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    user.email ?? user.phone ?? user.id,
                    style: const TextStyle(fontSize: 12),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      PopupMenuButton<UserRole>(
                        tooltip: 'Change role',
                        initialValue: user.role,
                        onSelected: (role) {
                          if (role != user.role) {
                            ref
                                .read(adminUsersProvider.notifier)
                                .changeRole(user.id, role);
                          }
                        },
                        itemBuilder: (context) => [
                          for (final role in UserRole.values)
                            PopupMenuItem(
                              value: role,
                              child: Text(role.label),
                            ),
                        ],
                        child: Chip(
                          visualDensity: VisualDensity.compact,
                          label: Text(
                            user.role.label,
                            style: const TextStyle(fontSize: 11),
                          ),
                        ),
                      ),
                      Switch(
                        value: user.isActive,
                        onChanged: (active) =>
                            _confirmToggle(context, ref, user, active),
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
