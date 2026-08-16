import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/category.dart';
import '../../models/food.dart';
import '../../models/seller.dart';
import '../../services/distance_service.dart';
import '../providers.dart';

/// The user's cached coordinates, used to compute distances for discovery.
typedef UserPosition = ({double lat, double lng});

final userPositionProvider = FutureProvider<UserPosition?>((ref) async {
  final prefs = ref.watch(appPrefsProvider);
  final lat = await prefs.getCachedLatitude();
  final lng = await prefs.getCachedLongitude();
  if (lat != null && lng != null) return (lat: lat, lng: lng);

  // Permission already granted but no position cached yet (e.g. the user
  // skipped the permission screen). Fetch once so location shows as working
  // and "Nearby" can compute distances.
  final location = ref.watch(locationServiceProvider);
  final granted = await location.isPermissionGranted();
  if (!granted) return null;
  try {
    final position = await location.getCurrentPosition();
    return (lat: position.latitude, lng: position.longitude);
  } catch (_) {
    return null;
  }
});

/// Everything shown on the customer home screen, fetched in parallel.
class HomeFeed {
  const HomeFeed({
    this.categories = const [],
    this.availableNow = const [],
    this.nearby = const [],
    this.popular = const [],
    this.topRated = const [],
    this.recommended = const [],
    this.newSellers = const [],
  });

  final List<Category> categories;
  final List<Food> availableNow;
  final List<Food> nearby;
  final List<Food> popular;
  final List<Food> topRated;
  final List<Food> recommended;
  final List<Seller> newSellers;
}

final homeFeedProvider = FutureProvider<HomeFeed>((ref) async {
  final catalog = ref.watch(catalogRepositoryProvider);
  final position = await ref.watch(userPositionProvider.future);
  final distance = ref.watch(distanceServiceProvider);

  final results = await Future.wait(<Future<Object>>[
    catalog.fetchCategories(),
    catalog.fetchFoods(availableNow: true, limit: 20),
    catalog.fetchFoods(limit: 50),
    catalog.fetchFoods(orderBy: 'rating_count', limit: 20),
    catalog.fetchFoods(orderBy: 'avg_rating', limit: 20),
    catalog.fetchNearbySellers(limit: 10),
  ]);

  final categories = results[0] as List<Category>;
  final availableNow = results[1] as List<Food>;
  final allAvailable = results[2] as List<Food>;
  final popular = results[3] as List<Food>;
  final topRated = results[4] as List<Food>;
  final newSellers = results[5] as List<Seller>;

  final decoratedAll = _withFoodDistance(allAvailable, position, distance);

  final nearby = (decoratedAll
          .where((food) => food.distanceKm != null)
          .toList(growable: false)
        ..sort((a, b) => a.distanceKm!.compareTo(b.distanceKm!)))
      .take(10)
      .toList(growable: false);

  return HomeFeed(
    categories: categories,
    availableNow: _withFoodDistance(availableNow, position, distance),
    nearby: nearby,
    popular: _withFoodDistance(popular, position, distance),
    topRated: _withFoodDistance(topRated, position, distance),
    recommended: _withFoodDistance(topRated, position, distance),
    newSellers: _withSellerDistance(newSellers, position, distance),
  );
});

// ---- Detail / list providers ----

final foodDetailProvider = FutureProvider.family<Food?, String>((ref, id) {
  return ref.watch(catalogRepositoryProvider).fetchFoodById(id);
});

final shopSellerProvider = FutureProvider.family<Seller?, String>((ref, id) {
  return ref.watch(catalogRepositoryProvider).fetchSellerById(id);
});

final sellerFoodsProvider = FutureProvider.family<List<Food>, String>(
    (ref, sellerId) async {
  final foods =
      await ref.watch(catalogRepositoryProvider).fetchFoodsBySeller(sellerId);
  return _withFoodDistance(foods, await ref.watch(userPositionProvider.future),
      ref.watch(distanceServiceProvider));
});

final categoryFoodsProvider = FutureProvider.family<List<Food>, String>(
    (ref, slug) async {
  final foods =
      await ref.watch(catalogRepositoryProvider).fetchFoodsByCategorySlug(slug);
  return _withFoodDistance(foods, await ref.watch(userPositionProvider.future),
      ref.watch(distanceServiceProvider));
});

final categoryProvider = FutureProvider.family<Category?, String>((ref, slug) {
  return ref.watch(catalogRepositoryProvider).fetchCategoryBySlug(slug);
});

// ---- Distance decoration ----

List<Food> _withFoodDistance(
  List<Food> foods,
  UserPosition? position,
  DistanceService distance,
) {
  if (position == null) return foods;
  return foods.map((food) {
    final seller = food.seller;
    if (seller == null || seller.lat == null || seller.lng == null) {
      return food;
    }
    final km = distance.haversineKm(
      lat1: position.lat,
      lng1: position.lng,
      lat2: seller.lat!,
      lng2: seller.lng!,
    );
    return food.copyWith(distanceKm: km);
  }).toList(growable: false);
}

List<Seller> _withSellerDistance(
  List<Seller> sellers,
  UserPosition? position,
  DistanceService distance,
) {
  if (position == null) return sellers;
  return sellers.map((seller) {
    if (seller.lat == null || seller.lng == null) return seller;
    final km = distance.haversineKm(
      lat1: position.lat,
      lng1: position.lng,
      lat2: seller.lat!,
      lng2: seller.lng!,
    );
    return seller.copyWith(distanceKm: km);
  }).toList(growable: false);
}
