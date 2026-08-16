import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../state/providers.dart';
import '../../utils/formatters.dart';
import 'favourites_tab.dart';
import 'home_tab.dart';
import 'profile_tab.dart';

/// Customer shell with the bottom navigation tabs.
class CustomerHomeScreen extends ConsumerStatefulWidget {
  const CustomerHomeScreen({super.key});

  @override
  ConsumerState<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends ConsumerState<CustomerHomeScreen> {
  @override
  Widget build(BuildContext context) {
    final index = ref.watch(customerTabIndexProvider);
    final cart = ref.watch(cartControllerProvider).valueOrNull;
    final hasItems = cart != null && !cart.isEmpty;

    return Scaffold(
      body: IndexedStack(
        index: index,
        children: const [
          HomeTab(),
          FavouritesTab(),
          ProfileTab(),
        ],
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (hasItems) _OrderBar(cartQuantity: cart.totalQuantity, total: cart.subtotal),
          NavigationBar(
            selectedIndex: index,
            onDestinationSelected: (newIndex) =>
                ref.read(customerTabIndexProvider.notifier).state = newIndex,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(Icons.favorite_outline),
                selectedIcon: Icon(Icons.favorite_rounded),
                label: 'Favourites',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person_rounded),
                label: 'Profile',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Floating order bar shown whenever the cart has items, so users can place
/// an order from anywhere without digging through the cart screen.
class _OrderBar extends ConsumerWidget {
  const _OrderBar({required this.cartQuantity, required this.total});

  final int cartQuantity;
  final double total;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.divider)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$cartQuantity item${cartQuantity == 1 ? '' : 's'}',
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.textSecondary),
                  ),
                  Text(
                    Formatters.price(total),
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 2,
              child: FilledButton(
                onPressed: () => context.push(AppRoutes.checkout),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                child: const Text('Place Order'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
