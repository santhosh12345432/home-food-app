import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../models/food.dart';
import '../../models/seller.dart';
import '../../state/auth/auth_state.dart';
import '../../state/discovery/discovery_controller.dart';
import '../../state/providers.dart';
import '../../utils/formatters.dart';
import '../../widgets/common/async_view.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/food/category_chip.dart';
import '../../widgets/food/food_card.dart';
import '../../widgets/food/rating_badge.dart';
import '../../widgets/food/section_header.dart';

class HomeTab extends ConsumerWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final feed = ref.watch(homeFeedProvider);
    final auth = ref.watch(authControllerProvider).valueOrNull;
    final cart = ref.watch(cartControllerProvider).valueOrNull;
    final hasLocation =
        ref.watch(userPositionProvider).valueOrNull != null;

    final name = auth is AuthAuthenticated ? auth.user.displayName : 'there';

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Hi $name,',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 2),
            InkWell(
              onTap: () => context.go(AppRoutes.locationPermission),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    hasLocation ? Icons.near_me : Icons.location_off_outlined,
                    size: 14,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      hasLocation
                          ? 'Delivering near you'
                          : 'Set location to find food near you',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: IconButton(
              tooltip: 'Cart',
              onPressed: () => context.go(AppRoutes.cart),
              icon: Badge(
                isLabelVisible: (cart?.totalQuantity ?? 0) > 0,
                label: Text('${cart?.totalQuantity ?? 0}'),
                child: const Icon(Icons.shopping_cart_outlined),
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(homeFeedProvider.future),
        child: feed.when(
          loading: () => const _CenteredScroll(
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (error, _) => _CenteredScroll(
            child: ErrorRetryView(
              error: error,
              onRetry: () => ref.invalidate(homeFeedProvider),
            ),
          ),
          data: (data) => _HomeFeedList(feed: data),
        ),
      ),
    );
  }
}

class _CenteredScroll extends StatelessWidget {
  const _CenteredScroll({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(child: child),
          ),
        );
      },
    );
  }
}

class _HomeFeedList extends StatelessWidget {
  const _HomeFeedList({required this.feed});

  final HomeFeed feed;

  @override
  Widget build(BuildContext context) {
    final categories = feed.categories;
    final availableNow = feed.availableNow;
    final nearby = feed.nearby;
    final popular = feed.popular;
    final recommended = feed.recommended;
    final newSellers = feed.newSellers;

    final showAnything = categories.isNotEmpty ||
        availableNow.isNotEmpty ||
        nearby.isNotEmpty ||
        popular.isNotEmpty ||
        recommended.isNotEmpty;

    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(child: _SearchBar()),
        if (categories.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: SizedBox(
              height: 52,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: categories.length,
                separatorBuilder: (context, index) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final category = categories[index];
                  return CategoryChip(
                    category: category,
                    onTap: () =>
                        context.go(AppRoutes.category(category.slug)),
                  );
                },
              ),
            ),
          ),
        ],
        if (availableNow.isNotEmpty) ...[
          const SectionHeader(title: 'Available now'),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 216,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: availableNow.length,
                separatorBuilder: (context, index) => const SizedBox(width: 12),
                itemBuilder: (context, index) => _CompactFoodCard(
                  food: availableNow[index],
                  onTap: () =>
                      context.go(AppRoutes.foodDetail(availableNow[index].id)),
                ),
              ),
            ),
          ),
        ],
        if (newSellers.isNotEmpty) ...[
          const SectionHeader(title: 'New on HomePlate'),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 140,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: newSellers.length,
                separatorBuilder: (context, index) => const SizedBox(width: 12),
                itemBuilder: (context, index) => _SellerCard(
                  seller: newSellers[index],
                  onTap: () =>
                      context.go(AppRoutes.sellerProfile(newSellers[index].id)),
                ),
              ),
            ),
          ),
        ],
        if (nearby.isNotEmpty) ...[
          const SectionHeader(title: 'Nearby'),
          _FoodListSliver(foods: nearby),
        ],
        if (popular.isNotEmpty) ...[
          const SectionHeader(title: 'Popular right now'),
          _FoodListSliver(foods: popular),
        ],
        if (recommended.isNotEmpty) ...[
          const SectionHeader(title: 'Top rated'),
          _FoodListSliver(foods: recommended),
        ],
        if (!showAnything)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyState(
              icon: Icons.rice_bowl_outlined,
              title: 'No dishes nearby yet',
              subtitle: 'Sellers are still setting up. Check back soon!',
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }
}

class _FoodListSliver extends StatelessWidget {
  const _FoodListSliver({required this.foods});

  final List<Food> foods;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverList.builder(
        itemCount: foods.length,
        itemBuilder: (context, index) {
          final food = foods[index];
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _AddableFoodCard(food: food),
          );
        },
      ),
    );
  }
}

class _AddableFoodCard extends ConsumerWidget {
  const _AddableFoodCard({required this.food});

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

class _SearchBar extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: InkWell(
        onTap: () => context.go(AppRoutes.search),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.divider),
          ),
          child: const Row(
            children: [
              Icon(Icons.search, color: AppColors.textHint),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Search for dishes, sellers…',
                  style: TextStyle(color: AppColors.textHint),
                ),
              ),
              Icon(Icons.mic_none, color: AppColors.textHint),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompactFoodCard extends StatelessWidget {
  const _CompactFoodCard({required this.food, required this.onTap});

  final Food food;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final url = food.primaryImage;
    return SizedBox(
      width: 150,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(
                width: 150,
                height: 104,
                child: url.isEmpty
                    ? Container(
                        color: AppColors.primary.withValues(alpha: 0.08),
                        child: const Icon(Icons.restaurant_menu_rounded,
                            color: AppColors.primary, size: 36),
                      )
                    : Image.network(url,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stack) => Container(
                              color: AppColors.primary.withValues(alpha: 0.08),
                              child: const Icon(Icons.restaurant_menu_rounded,
                                  color: AppColors.primary, size: 36),
                            )),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              food.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                RatingBadge(rating: food.avgRating, count: food.ratingCount),
                const Spacer(),
                Text(
                  Formatters.price(food.price),
                  style:
                      const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SellerCard extends StatelessWidget {
  const _SellerCard({required this.seller, required this.onTap});

  final Seller seller;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 190,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.storefront_rounded,
                          color: AppColors.primary, size: 20),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        seller.shopName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (seller.isVerified)
                      const Icon(Icons.verified_rounded,
                          size: 16, color: AppColors.success),
                  ],
                ),
                const Spacer(),
                Row(
                  children: [
                    RatingBadge(
                        rating: seller.avgRating, count: seller.ratingCount),
                    const SizedBox(width: 6),
                    Text(
                      Formatters.distance(seller.distanceKm),
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.textSecondary),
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
