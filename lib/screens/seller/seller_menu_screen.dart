import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../models/food.dart';
import '../../state/seller/seller_controller.dart';
import '../../utils/formatters.dart';
import '../../widgets/common/async_view.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/food/rating_badge.dart';

/// The seller's menu with availability toggles and add/edit/delete.
class SellerMenuScreen extends ConsumerWidget {
  const SellerMenuScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final foodsAsync = ref.watch(myFoodsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Menu')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.sellerNewFood),
        icon: const Icon(Icons.add),
        label: const Text('Add dish'),
      ),
      body: AsyncView(
        value: foodsAsync,
        onRetry: () => ref.invalidate(myFoodsProvider),
        builder: (foods) {
          if (foods.isEmpty) {
            return const EmptyState(
              icon: Icons.restaurant_menu_outlined,
              title: 'Your menu is empty',
              subtitle: 'Add your first dish so customers can order it.',
            );
          }
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(myFoodsProvider),
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              itemCount: foods.length,
              itemBuilder: (context, index) =>
                  _FoodTile(food: foods[index]),
            ),
          );
        },
      ),
    );
  }
}

class _FoodTile extends ConsumerWidget {
  const _FoodTile({required this.food});

  final Food food;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push(
            AppRoutes.sellerEditFood(food.id),
            extra: food,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    width: 56,
                    height: 56,
                    child: food.primaryImage.isEmpty
                        ? Container(
                            color: AppColors.divider,
                            child: const Icon(Icons.fastfood,
                                color: AppColors.textHint),
                          )
                        : Image.network(
                            food.primaryImage,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              color: AppColors.divider,
                              child: const Icon(Icons.fastfood,
                                  color: AppColors.textHint),
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (food.isVegetarian)
                            const Padding(
                              padding: EdgeInsets.only(right: 6),
                              child: Icon(Icons.eco, size: 16, color: AppColors.success),
                            ),
                          Expanded(
                            child: Text(
                              food.name,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (food.isAvailableNow)
                            const _LiveBadge(),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${Formatters.price(food.price)} · ${food.prepMinutes} min',
                        style: const TextStyle(
                            fontSize: 13, color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${food.availableQuantity} left · ${food.deliveryAvailable ? 'delivery' : ''}${food.deliveryAvailable && food.pickupAvailable ? ' / ' : ''}${food.pickupAvailable ? 'pickup' : ''}'
                        .replaceAll(' · ', ' · '),
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textHint),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    RatingBadge(
                      rating: food.avgRating,
                      count: food.ratingCount,
                    ),
                    Switch(
                      value: food.isAvailable,
                      onChanged: (value) => ref
                          .read(myFoodsProvider.notifier)
                          .toggleAvailability(
                            food.id,
                            value,
                            availableNow: value ? null : false,
                          ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LiveBadge extends StatelessWidget {
  const _LiveBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(left: 6),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.success.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Text(
        'NOW',
        style: TextStyle(
            fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.success),
      ),
    );
  }
}
