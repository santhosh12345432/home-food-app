import 'package:equatable/equatable.dart';

import 'food.dart';

/// Cart item row joined with the food it references.
class CartItem extends Equatable {
  const CartItem({
    required this.id,
    required this.foodId,
    required this.quantity,
    required this.food,
  });

  final String id;
  final String foodId;
  final int quantity;
  final Food food;

  double get lineTotal => food.price * quantity;

  factory CartItem.fromMap(Map<String, dynamic> map) {
    final rawFood = map['foods'];
    return CartItem(
      id: map['id'] as String,
      foodId: map['food_id'] as String,
      quantity: map['quantity'] as int? ?? 0,
      food: rawFood is Map
          ? Food.fromMap(Map<String, dynamic>.from(rawFood))
          : Food.empty(map['food_id'] as String? ?? ''),
    );
  }

  @override
  List<Object?> get props => [id, foodId, quantity, food];
}

/// The current user's cart with its items.
class Cart extends Equatable {
  const Cart({required this.cartId, required this.items});

  final String cartId;
  final List<CartItem> items;

  int get totalQuantity => items.fold(0, (sum, item) => sum + item.quantity);

  double get subtotal => items.fold(0.0, (sum, item) => sum + item.lineTotal);

  bool get isEmpty => items.isEmpty;

  @override
  List<Object?> get props => [cartId, items];
}
