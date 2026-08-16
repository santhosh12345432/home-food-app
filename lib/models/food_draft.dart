import 'package:equatable/equatable.dart';

/// Seller-editable fields of a food, used by the create/edit form.
/// Pricing and availability are validated server-side by RLS + the foods
/// table constraints; the draft itself is just the form payload.
class FoodDraft extends Equatable {
  const FoodDraft({
    required this.name,
    required this.price,
    this.description,
    this.categoryId,
    this.availableQuantity = 0,
    this.prepMinutes = 30,
    this.isVegetarian = false,
    this.isAvailable = true,
    this.isAvailableNow = false,
    this.pickupAvailable = true,
    this.deliveryAvailable = false,
    this.imageUrl,
  });

  final String name;
  final double price;
  final String? description;
  final String? categoryId;
  final int availableQuantity;
  final int prepMinutes;
  final bool isVegetarian;
  final bool isAvailable;
  final bool isAvailableNow;
  final bool pickupAvailable;
  final bool deliveryAvailable;

  /// New image URL to attach (optional; existing images are kept).
  final String? imageUrl;

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'price': price,
      'description': description,
      'category_id': categoryId,
      'available_quantity': availableQuantity,
      'prep_minutes': prepMinutes,
      'is_vegetarian': isVegetarian,
      'is_available': isAvailable,
      'is_available_now': isAvailableNow,
      'pickup_available': pickupAvailable,
      'delivery_available': deliveryAvailable,
    };
  }

  @override
  List<Object?> get props => [
        name,
        price,
        description,
        categoryId,
        availableQuantity,
        prepMinutes,
        isVegetarian,
        isAvailable,
        isAvailableNow,
        pickupAvailable,
        deliveryAvailable,
        imageUrl,
      ];
}
