import 'package:equatable/equatable.dart';

import 'seller.dart';

/// Row from the `foods` table joined with seller + images where available.
class Food extends Equatable {
  const Food({
    required this.id,
    required this.sellerId,
    required this.name,
    this.categoryId,
    this.description,
    this.price = 0,
    this.availableQuantity = 0,
    this.prepMinutes = 30,
    this.isVegetarian = false,
    this.isAvailable = true,
    this.isAvailableNow = false,
    this.pickupAvailable = true,
    this.deliveryAvailable = false,
    this.avgRating = 0,
    this.ratingCount = 0,
    this.images = const [],
    this.seller,
    this.distanceKm,
  });

  final String id;
  final String sellerId;
  final String name;
  final String? categoryId;
  final String? description;
  final double price;
  final int availableQuantity;
  final int prepMinutes;
  final bool isVegetarian;
  final bool isAvailable;
  final bool isAvailableNow;
  final bool pickupAvailable;
  final bool deliveryAvailable;
  final double avgRating;
  final int ratingCount;
  final List<String> images;
  final Seller? seller;
  final double? distanceKm;

  String get primaryImage => images.isNotEmpty ? images.first : '';

  factory Food.empty(String id) =>
      Food(id: id, sellerId: '', name: 'Item');

  factory Food.fromMap(Map<String, dynamic> map) {
    final rawImages = map['food_images'];
    final images = <String>[];
    if (rawImages is List) {
      for (final item in rawImages) {
        if (item is Map && item['image_url'] is String) {
          images.add(item['image_url'] as String);
        }
      }
    }
    if (map['image_url'] is String) images.insert(0, map['image_url'] as String);

    final rawSeller = map['sellers'];
    final seller = rawSeller is Map
        ? Seller.fromMap(Map<String, dynamic>.from(rawSeller))
        : null;

    return Food(
      id: map['id'] as String,
      sellerId: map['seller_id'] as String,
      name: map['name'] as String,
      categoryId: map['category_id'] as String?,
      description: map['description'] as String?,
      price: (map['price'] as num?)?.toDouble() ?? 0,
      availableQuantity: map['available_quantity'] as int? ?? 0,
      prepMinutes: map['prep_minutes'] as int? ?? 30,
      isVegetarian: map['is_vegetarian'] as bool? ?? false,
      isAvailable: map['is_available'] as bool? ?? true,
      isAvailableNow: map['is_available_now'] as bool? ?? false,
      pickupAvailable: map['pickup_available'] as bool? ?? true,
      deliveryAvailable: map['delivery_available'] as bool? ?? false,
      avgRating: (map['avg_rating'] as num?)?.toDouble() ?? 0,
      ratingCount: map['rating_count'] as int? ?? 0,
      images: images,
      seller: seller,
    );
  }

  Food copyWith({double? distanceKm}) {
    return Food(
      id: id,
      sellerId: sellerId,
      name: name,
      categoryId: categoryId,
      description: description,
      price: price,
      availableQuantity: availableQuantity,
      prepMinutes: prepMinutes,
      isVegetarian: isVegetarian,
      isAvailable: isAvailable,
      isAvailableNow: isAvailableNow,
      pickupAvailable: pickupAvailable,
      deliveryAvailable: deliveryAvailable,
      avgRating: avgRating,
      ratingCount: ratingCount,
      images: images,
      seller: seller,
      distanceKm: distanceKm ?? this.distanceKm,
    );
  }

  @override
  List<Object?> get props => [
        id,
        sellerId,
        name,
        categoryId,
        description,
        price,
        availableQuantity,
        prepMinutes,
        isVegetarian,
        isAvailable,
        isAvailableNow,
        pickupAvailable,
        deliveryAvailable,
        avgRating,
        ratingCount,
        images,
        seller,
        distanceKm,
      ];
}
