import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/providers.dart';
import 'admin_complaints_tab.dart';
import 'admin_orders_tab.dart';
import 'admin_overview_tab.dart';
import 'admin_partners_tab.dart';
import 'admin_sellers_tab.dart';
import 'admin_users_tab.dart';

/// Admin dashboard shell with a scrollable tab strip + indexed tabs.
class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  static const _tabs = <Widget>[
    AdminOverviewTab(),
    AdminUsersTab(),
    AdminSellersTab(),
    AdminPartnersTab(),
    AdminOrdersTab(),
    AdminComplaintsTab(),
  ];

  static const _labels = <String>[
    'Overview',
    'Users',
    'Sellers',
    'Partners',
    'Orders',
    'Complaints',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tabIndex = ref.watch(adminTabIndexProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin'),
        actions: [
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout),
            onPressed: () =>
                ref.read(authControllerProvider.notifier).signOut(),
          ),
        ],
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Row(
              children: [
                for (var i = 0; i < _labels.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(_labels[i]),
                      selected: tabIndex == i,
                      onSelected: (_) => ref
                          .read(adminTabIndexProvider.notifier)
                          .state = i,
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: IndexedStack(index: tabIndex, children: _tabs),
          ),
        ],
      ),
    );
  }
}
