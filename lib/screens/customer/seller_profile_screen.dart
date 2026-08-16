import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../models/food.dart';
import '../../models/seller.dart';
import '../../state/discovery/discovery_controller.dart';
import '../../state/providers.dart';
import '../../utils/formatters.dart';
import '../../widgets/common/async_view.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/food/food_card.dart';
import '../../widgets/food/rating_badge.dart';

class SellerProfileScreen extends ConsumerWidget {
  const SellerProfileScreen({super.key, required this.sellerId});

  final String sellerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sellerAsync = ref.watch(shopSellerProvider(sellerId));
    final foodsAsync = ref.watch(sellerFoodsProvider(sellerId));

    return Scaffold(
      appBar: AppBar(title: const Text('Shop')),
      body: AsyncView(
        value: sellerAsync,
        onRetry: () => ref.invalidate(shopSellerProvider(sellerId)),
        builder: (seller) {
          if (seller == null) {
            return const EmptyState(
              icon: Icons.store_mall_directory_outlined,
              title: 'Shop not found',
              subtitle: 'This seller may no longer be active.',
            );
          }
          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: _SellerHeader(seller: seller)),
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(16, 20, 16, 12),
                  child: Text(
                    'Menu',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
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
                          ref.invalidate(sellerFoodsProvider(sellerId)),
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
                          title: 'Menu coming soon',
                          subtitle: 'This seller has not added dishes yet.',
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
                            child: _SellerFoodCard(food: food),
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

class _SellerHeader extends StatelessWidget {
  const _SellerHeader({required this.seller});

  final Seller seller;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
      color: AppColors.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.storefront_rounded,
                    color: AppColors.primary, size: 30),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            seller.shopName,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.w800),
                          ),
                        ),
                        if (seller.isVerified)
                          const Padding(
                            padding: EdgeInsets.only(left: 4),
                            child: Icon(Icons.verified_rounded,
                                size: 18, color: AppColors.success),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        RatingBadge(
                            rating: seller.avgRating,
                            count: seller.ratingCount),
                        const SizedBox(width: 8),
                        Text(
                          Formatters.distance(seller.distanceKm),
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (seller.locationLabel.isNotEmpty) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                const Icon(Icons.place_outlined,
                    size: 16, color: AppColors.textSecondary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    seller.locationLabel,
                    style: const TextStyle(
                        fontSize: 13, color: AppColors.textSecondary),
                  ),
                ),
              ],
            ),
          ],
          if (seller.description != null &&
              seller.description!.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              seller.description!,
              style: const TextStyle(
                  height: 1.4, color: AppColors.textSecondary),
            ),
          ],
        ],
      ),
    );
  }
}

class _SellerFoodCard extends ConsumerWidget {
  const _SellerFoodCard({required this.food});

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
