import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/cart_item.dart';

/// Cart data access. A user has exactly one cart row; items reference foods.
class CartRepository {
  CartRepository(this._client);

  final SupabaseClient _client;

  Future<String> getOrCreateCart(String profileId) async {
    final existing = await _client
        .from('carts')
        .select('id')
        .eq('profile_id', profileId)
        .maybeSingle();
    if (existing != null) return existing['id'] as String;

    final inserted = await _client
        .from('carts')
        .insert(<String, dynamic>{'profile_id': profileId})
        .select('id')
        .single();
    return inserted['id'] as String;
  }

  Future<List<CartItem>> fetchItems(String cartId) async {
    final rows = await _client
        .from('cart_items')
        .select('*, foods(*, sellers(*), food_images(*))')
        .eq('cart_id', cartId)
        .order('created_at');
    return rows.map(CartItem.fromMap).toList(growable: false);
  }

  /// Upserts a cart line (unique on cart_id + food_id).
  Future<void> addItem(String cartId, String foodId, int quantity) async {
    await _client.from('cart_items').upsert(
          <String, dynamic>{
            'cart_id': cartId,
            'food_id': foodId,
            'quantity': quantity,
          },
          onConflict: 'cart_id,food_id',
        );
  }

  Future<void> setQuantity(String cartItemId, int quantity) async {
    await _client
        .from('cart_items')
        .update(<String, dynamic>{'quantity': quantity})
        .eq('id', cartItemId);
  }

  Future<void> removeItem(String cartItemId) async {
    await _client.from('cart_items').delete().eq('id', cartItemId);
  }

  Future<void> clear(String cartId) async {
    await _client.from('cart_items').delete().eq('cart_id', cartId);
  }
}
