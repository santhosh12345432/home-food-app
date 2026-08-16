import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/food.dart';

/// Favourite foods/sellers data access.
class FavouritesRepository {
  FavouritesRepository(this._client);

  final SupabaseClient _client;

  Future<List<Food>> fetchFavouriteFoods(String profileId) async {
    final rows = await _client
        .from('favourites')
        .select('*, foods(*, sellers(*), food_images(*))')
        .eq('profile_id', profileId)
        .not('food_id', 'is', null)
        .order('created_at', ascending: false);
    final foods = <Food>[];
    for (final row in rows) {
      if (row['foods'] is Map) {
        foods.add(Food.fromMap(row['foods'] as Map<String, dynamic>));
      }
    }
    return foods;
  }

  Future<bool> isFoodFavourite(String profileId, String foodId) async {
    final row = await _client
        .from('favourites')
        .select('id')
        .eq('profile_id', profileId)
        .eq('food_id', foodId)
        .maybeSingle();
    return row != null;
  }

  Future<void> addFood(String profileId, String foodId) async {
    await _client.from('favourites').insert(<String, dynamic>{
      'profile_id': profileId,
      'food_id': foodId,
    });
  }

  Future<void> removeFood(String profileId, String foodId) async {
    await _client
        .from('favourites')
        .delete()
        .eq('profile_id', profileId)
        .eq('food_id', foodId);
  }
}
