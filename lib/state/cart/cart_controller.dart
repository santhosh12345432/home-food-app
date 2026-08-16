import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/cart_item.dart';
import '../auth/auth_state.dart';
import '../providers.dart';

/// Owns the current user's cart and all mutations against it.
class CartController extends AsyncNotifier<Cart> {
  @override
  Future<Cart> build() async {
    final auth = ref.read(authControllerProvider).valueOrNull;
    if (auth is! AuthAuthenticated) {
      return const Cart(cartId: '', items: []);
    }
    return _loadCart(auth.user.id);
  }

  Future<Cart> _loadCart(String profileId) async {
    final repo = ref.read(cartRepositoryProvider);
    final cartId = await repo.getOrCreateCart(profileId);
    final items = await repo.fetchItems(cartId);
    return Cart(cartId: cartId, items: items);
  }

  /// Adds an item to the cart. Returns an error message, or null on success.
  Future<String?> addFood(String foodId, int quantity) async {
    final current = state.valueOrNull;
    final auth = ref.read(authControllerProvider).valueOrNull;
    if (current == null || auth is! AuthAuthenticated) {
      return 'You need to sign in before adding items to your cart.';
    }

    final repo = ref.read(cartRepositoryProvider);
    final cartId = current.cartId;
    CartItem? existing;
    for (final item in current.items) {
      if (item.foodId == foodId) {
        existing = item;
        break;
      }
    }

    // Orders are limited to one seller at a time. Reject early with a clear
    // message instead of failing at checkout.
    if (existing == null && current.items.isNotEmpty) {
      final newFood =
          await ref.read(catalogRepositoryProvider).fetchFoodById(foodId);
      final newSellerId = newFood?.seller?.id;
      final cartSeller = current.items.first.food.seller;
      if (newSellerId != null &&
          cartSeller?.id != null &&
          newSellerId != cartSeller!.id) {
        return 'Your cart already has items from ${cartSeller.shopName}. '
            'You can only order from one seller at a time — clear your cart '
            'to add items from another shop.';
      }
    }

    final nextQuantity = (existing?.quantity ?? 0) + quantity;
    await repo.addItem(cartId, foodId, nextQuantity);

    final items = await repo.fetchItems(cartId);
    state = AsyncValue.data(Cart(cartId: cartId, items: items));
    return null;
  }

  Future<void> setQuantity(String cartItemId, int quantity) async {
    final current = state.valueOrNull;
    if (current == null) return;

    final repo = ref.read(cartRepositoryProvider);
    if (quantity <= 0) {
      await repo.removeItem(cartItemId);
    } else {
      await repo.setQuantity(cartItemId, quantity);
    }

    final items = await repo.fetchItems(current.cartId);
    state = AsyncValue.data(Cart(cartId: current.cartId, items: items));
  }

  Future<void> removeFood(String cartItemId) =>
      setQuantity(cartItemId, 0);

  Future<void> clear() async {
    final current = state.valueOrNull;
    if (current == null) return;
    await ref.read(cartRepositoryProvider).clear(current.cartId);
    state =
        AsyncValue.data(Cart(cartId: current.cartId, items: const []));
  }
}
