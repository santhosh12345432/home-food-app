import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../models/food.dart';
import '../../state/providers.dart';
import '../../widgets/common/async_view.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/food/food_card.dart';

class FavouritesTab extends ConsumerWidget {
  const FavouritesTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favourites = ref.watch(favouritesControllerProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Favourites')),
      body: AsyncView(
        value: favourites,
        onRetry: () => ref.invalidate(favouritesControllerProvider),
        builder: (state) {
          if (state.foods.isEmpty) {
            return EmptyState(
              icon: Icons.favorite_border,
              title: 'No favourites yet',
              subtitle: 'Tap the heart on any dish to save it here.',
              actionLabel: 'Browse food',
              onAction: () =>
                  ref.read(customerTabIndexProvider.notifier).state = 0,
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: state.foods.length,
            itemBuilder: (context, index) {
              final Food food = state.foods[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: FoodCard(
                  food: food,
                  onTap: () => context.go(AppRoutes.foodDetail(food.id)),
                  onAdd: () async {
                    final error = await ref
                        .read(cartControllerProvider.notifier)
                        .addFood(food.id, 1);
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(error ?? '${food.name} added to cart'),
                        duration: const Duration(seconds: 1),
                      ),
                    );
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
