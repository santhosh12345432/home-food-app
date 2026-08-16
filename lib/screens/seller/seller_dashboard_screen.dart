import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/providers.dart';
import '../../state/seller/seller_controller.dart';
import '../../widgets/common/async_view.dart';
import 'seller_menu_screen.dart';
import 'seller_orders_screen.dart';
import 'seller_setup_screen.dart';
import 'seller_shop_screen.dart';

/// Seller dashboard shell: Orders / Menu / Shop tabs.
///
/// Shows first-time setup until the seller record exists.
class SellerDashboardScreen extends ConsumerWidget {
  const SellerDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sellerAsync = ref.watch(sellerProvider);
    final tabIndex = ref.watch(sellerTabIndexProvider);

    return Scaffold(
      body: sellerAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ErrorRetryView(
          error: error,
          onRetry: () => ref.invalidate(sellerProvider),
        ),
        data: (seller) {
          if (seller == null) return const SellerSetupScreen();
          return IndexedStack(
            index: tabIndex,
            children: const [
              SellerOrdersScreen(),
              SellerMenuScreen(),
              SellerShopScreen(),
            ],
          );
        },
      ),
      bottomNavigationBar: sellerAsync.maybeWhen(
        data: (seller) => seller == null
            ? null
            : NavigationBar(
                selectedIndex: tabIndex,
                onDestinationSelected: (index) => ref
                    .read(sellerTabIndexProvider.notifier)
                    .state = index,
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.receipt_long_outlined),
                    selectedIcon: Icon(Icons.receipt_long),
                    label: 'Orders',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.restaurant_menu_outlined),
                    selectedIcon: Icon(Icons.restaurant_menu),
                    label: 'Menu',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.storefront_outlined),
                    selectedIcon: Icon(Icons.storefront),
                    label: 'Shop',
                  ),
                ],
              ),
        orElse: () => null,
      ),
    );
  }
}
