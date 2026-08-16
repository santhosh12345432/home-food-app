import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../models/category.dart';
import '../../models/food.dart';
import '../../state/discovery/discovery_controller.dart';
import '../../state/providers.dart';
import '../../widgets/common/async_view.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/food/food_card.dart';

class CategoryScreen extends ConsumerWidget {
  const CategoryScreen({super.key, required this.slug});

  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoryAsync = ref.watch(categoryProvider(slug));
    final foodsAsync = ref.watch(categoryFoodsProvider(slug));

    return Scaffold(
      appBar: AppBar(title: Text(categoryAsync.valueOrNull?.name ?? 'Category')),
      body: AsyncView(
        value: categoryAsync,
        onRetry: () => ref.invalidate(categoryProvider(slug)),
        builder: (category) {
          return CustomScrollView(
            slivers: [
              if (category != null)
                SliverToBoxAdapter(child: _CategoryHeader(category: category)),
              ...foodsAsync.when(
                loading: () => const [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ],
                error: (error, _) => [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: ErrorRetryView(
                      error: error,
                      onRetry: () =>
                          ref.invalidate(categoryFoodsProvider(slug)),
                    ),
                  ),
                ],
                data: (foods) {
                  if (foods.isEmpty) {
                    return const [
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: EmptyState(
                          icon: Icons.no_food_outlined,
                          title: 'Nothing here yet',
                          subtitle: 'No dishes in this category right now.',
                        ),
                      ),
                    ];
                  }
                  return [
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      sliver: SliverList.builder(
                        itemCount: foods.length,
                        itemBuilder: (context, index) {
                          final food = foods[index];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _CategoryFoodCard(food: food),
                          );
                        },
                      ),
                    ),
                  ];
                },
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ],
          );
        },
      ),
    );
  }
}

class _CategoryHeader extends StatelessWidget {
  const _CategoryHeader({required this.category});

  final Category category;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
      color: AppColors.surface,
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: AppColors.primary.withValues(alpha: 0.12),
            child: Icon(category.iconData,
                color: AppColors.primary, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  category.name,
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.w800),
                ),
                if (category.description != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    category.description!,
                    style: const TextStyle(
                        fontSize: 13, color: AppColors.textSecondary),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryFoodCard extends ConsumerWidget {
  const _CategoryFoodCard({required this.food});

  final Food food;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FoodCard(
      food: food,
      onTap: () => context.go(AppRoutes.foodDetail(food.id)),
      onAdd: () async {
        final error =
            await ref.read(cartControllerProvider.notifier).addFood(food.id, 1);
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error ?? '${food.name} added to cart'),
            duration: const Duration(seconds: 1),
          ),
        );
      },
    );
  }
}
