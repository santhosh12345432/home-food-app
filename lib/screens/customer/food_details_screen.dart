import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../models/food.dart';
import '../../state/discovery/discovery_controller.dart';
import '../../state/providers.dart';
import '../../utils/formatters.dart';
import '../../widgets/common/async_view.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/food/quantity_stepper.dart';
import '../../widgets/food/rating_badge.dart';

class FoodDetailsScreen extends ConsumerWidget {
  const FoodDetailsScreen({super.key, required this.foodId});

  final String foodId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final foodAsync = ref.watch(foodDetailProvider(foodId));
    return AsyncView(
      value: foodAsync,
      onRetry: () => ref.invalidate(foodDetailProvider(foodId)),
      builder: (food) {
        if (food == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const EmptyState(
              icon: Icons.search_off,
              title: 'Dish not found',
              subtitle: 'It may have been removed by the seller.',
            ),
          );
        }
        return _FoodDetailsBody(food: food);
      },
    );
  }
}

class _FoodDetailsBody extends ConsumerStatefulWidget {
  const _FoodDetailsBody({required this.food});

  final Food food;

  @override
  ConsumerState<_FoodDetailsBody> createState() => _FoodDetailsBodyState();
}

class _FoodDetailsBodyState extends ConsumerState<_FoodDetailsBody> {
  int _quantity = 1;

  Food get _food => widget.food;

  bool get _outOfStock =>
      !_food.isAvailable || _food.availableQuantity <= 0;

  @override
  Widget build(BuildContext context) {
    final food = _food;
    final isFavourite = ref
        .watch(favouritesControllerProvider)
        .valueOrNull
        ?.isFavourite(food.id) ??
        false;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 260,
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            leading: Padding(
              padding: const EdgeInsets.all(6),
              child: _CircleButton(
                icon: Icons.arrow_back,
                onTap: () => context.pop(),
              ),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.all(6),
                child: _CircleButton(
                  icon: isFavourite
                      ? Icons.favorite_rounded
                      : Icons.favorite_border,
                  onTap: () {
                    ref
                        .read(favouritesControllerProvider.notifier)
                        .toggleFood(food.id);
                  },
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: _FoodBanner(imageUrl: food.primaryImage),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _VegBadge(isVeg: food.isVegetarian),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          food.name,
                          style: const TextStyle(
                              fontSize: 22, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      RatingBadge(
                          rating: food.avgRating, count: food.ratingCount),
                      const SizedBox(width: 12),
                      Icon(
                        food.isVegetarian
                            ? Icons.eco_rounded
                            : Icons.restaurant_rounded,
                        size: 16,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        food.isVegetarian ? 'Pure veg' : 'Non-veg',
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    Formatters.price(food.price),
                    style: const TextStyle(
                        fontSize: 24, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: [
                      _InfoChip(
                        icon: Icons.schedule_rounded,
                        label: Formatters.prepMinutes(food.prepMinutes),
                      ),
                      if (food.distanceKm != null)
                        _InfoChip(
                          icon: Icons.near_me,
                          label: Formatters.distance(food.distanceKm),
                        ),
                      if (food.deliveryAvailable)
                        const _InfoChip(
                          icon: Icons.delivery_dining_rounded,
                          label: 'Delivery available',
                        ),
                      if (food.pickupAvailable)
                        const _InfoChip(
                          icon: Icons.storefront_rounded,
                          label: 'Pickup available',
                        ),
                    ],
                  ),
                  if (food.description != null &&
                      food.description!.trim().isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Text(
                      'About this dish',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      food.description!,
                      style: const TextStyle(
                          height: 1.5, color: AppColors.textSecondary),
                    ),
                  ],
                  if (food.seller != null) ...[
                    const SizedBox(height: 24),
                    _SellerCardRow(
                      sellerId: food.seller!.id,
                      shopName: food.seller!.shopName,
                      isVerified: food.seller!.isVerified,
                      avgRating: food.seller!.avgRating,
                      ratingCount: food.seller!.ratingCount,
                      distanceKm: food.seller!.distanceKm,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(top: BorderSide(color: AppColors.divider)),
          ),
          child: Row(
            children: [
              QuantityStepper(
                quantity: _quantity,
                min: 1,
                onChanged: (value) =>
                    setState(() => _quantity = value),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: FilledButton(
                  onPressed: _outOfStock
                      ? null
                      : () {
                          ref
                              .read(cartControllerProvider.notifier)
                              .addFood(food.id, _quantity);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                '$_quantity × ${food.name} added to cart',
                              ),
                              duration: const Duration(seconds: 1),
                            ),
                          );
                        },
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  child: Text(
                    _outOfStock
                        ? 'Sold out'
                        : 'Add $_quantity · ${Formatters.price(food.price * _quantity)}',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FoodBanner extends StatelessWidget {
  const _FoodBanner({required this.imageUrl});

  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    if (imageUrl.isEmpty) {
      return Container(
        color: AppColors.primary,
        child: const Icon(Icons.restaurant_menu_rounded,
            size: 72, color: Colors.white54),
      );
    }
    return Image.network(
      imageUrl,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stack) => Container(
        color: AppColors.primary,
        child: const Icon(Icons.restaurant_menu_rounded,
            size: 72, color: Colors.white54),
      ),
    );
  }
}

class _CircleButton extends StatelessWidget {
  const _CircleButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.25),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Icon(icon, size: 22, color: Colors.white),
        ),
      ),
    );
  }
}

class _VegBadge extends StatelessWidget {
  const _VegBadge({required this.isVeg});

  final bool isVeg;

  @override
  Widget build(BuildContext context) {
    final color = isVeg ? AppColors.success : AppColors.error;
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        border: Border.all(color: color, width: 2),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Center(
        child: Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppColors.textSecondary),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _SellerCardRow extends StatelessWidget {
  const _SellerCardRow({
    required this.sellerId,
    required this.shopName,
    required this.isVerified,
    required this.avgRating,
    required this.ratingCount,
    required this.distanceKm,
  });

  final String sellerId;
  final String shopName;
  final bool isVerified;
  final double avgRating;
  final int ratingCount;
  final double? distanceKm;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppColors.primary.withValues(alpha: 0.12),
          child: const Icon(Icons.storefront_rounded, color: AppColors.primary),
        ),
        title: Row(
          children: [
            Flexible(
              child: Text(
                shopName,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            if (isVerified)
              const Padding(
                padding: EdgeInsets.only(left: 4),
                child: Icon(Icons.verified_rounded,
                    size: 16, color: AppColors.success),
              ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Row(
            children: [
              RatingBadge(rating: avgRating, count: ratingCount),
              const SizedBox(width: 8),
              Text(
                Formatters.distance(distanceKm),
                style: const TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
        trailing: TextButton(
          onPressed: () => context.go(AppRoutes.sellerProfile(sellerId)),
          child: const Text('View shop'),
        ),
      ),
    );
  }
}
