import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/delivery/delivery_controller.dart';
import '../../state/providers.dart';
import '../../widgets/common/async_view.dart';
import 'delivery_profile_screen.dart';
import 'delivery_requests_screen.dart';
import 'delivery_setup_screen.dart';
import 'my_deliveries_screen.dart';

/// Delivery partner dashboard shell: Requests / My deliveries / Profile.
///
/// Shows first-time onboarding until the partner record exists.
class DeliveryDashboardScreen extends ConsumerWidget {
  const DeliveryDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final partnerAsync = ref.watch(deliveryPartnerProvider);
    final tabIndex = ref.watch(deliveryTabIndexProvider);

    return Scaffold(
      body: partnerAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ErrorRetryView(
          error: error,
          onRetry: () => ref.invalidate(deliveryPartnerProvider),
        ),
        data: (partner) {
          if (partner == null) return const DeliverySetupScreen();
          return IndexedStack(
            index: tabIndex,
            children: const [
              DeliveryRequestsScreen(),
              MyDeliveriesScreen(),
              DeliveryProfileScreen(),
            ],
          );
        },
      ),
      bottomNavigationBar: partnerAsync.maybeWhen(
        data: (partner) => partner == null
            ? null
            : NavigationBar(
                selectedIndex: tabIndex,
                onDestinationSelected: (index) => ref
                    .read(deliveryTabIndexProvider.notifier)
                    .state = index,
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.tour_outlined),
                    selectedIcon: Icon(Icons.tour),
                    label: 'Requests',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.delivery_dining_outlined),
                    selectedIcon: Icon(Icons.delivery_dining),
                    label: 'Deliveries',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.person_outline),
                    selectedIcon: Icon(Icons.person),
                    label: 'Profile',
                  ),
                ],
              ),
        orElse: () => null,
      ),
    );
  }
}
