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

  Future<void> addFood(String foodId, int quantity) async {
    final current = state.valueOrNull;
    final auth = ref.read(authControllerProvider).valueOrNull;
    if (current == null || auth is! AuthAuthenticated) return;

    final repo = ref.read(cartRepositoryProvider);
    final cartId = current.cartId;
    CartItem? existing;
    for (final item in current.items) {
      if (item.foodId == foodId) {
        existing = item;
        break;
      }
    }
    final nextQuantity = (existing?.quantity ?? 0) + quantity;
    await repo.addItem(cartId, foodId, nextQuantity);

    final items = await repo.fetchItems(cartId);
    state = AsyncValue.data(Cart(cartId: cartId, items: items));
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
