import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/errors/app_exception.dart';
import '../models/food.dart';
import '../models/food_draft.dart';
import '../models/seller.dart';
import '../models/seller_draft.dart';

/// Seller-side data access: shop record, food management and availability.
/// RLS in migrations 001/004 keeps every operation scoped to the owner.
class SellerRepository {
  SellerRepository(this._client);

  final SupabaseClient _client;

  static const String _foodSelect = '*, food_images(*)';

  String? get _profileId => _client.auth.currentUser?.id;

  // ---- Shop ----

  Future<Seller?> fetchMySeller() async {
    final profileId = _profileId;
    if (profileId == null) return null;
    final row = await _client
        .from('sellers')
        .select()
        .eq('profile_id', profileId)
        .maybeSingle();
    if (row == null) return null;
    return Seller.fromMap(row);
  }

  Future<Seller> createSeller(SellerDraft draft) async {
    final profileId = _profileId;
    if (profileId == null) {
      throw const AppException('You need to be signed in.');
    }
    final row = await _client
        .from('sellers')
        .insert({...draft.toMap(), 'profile_id': profileId})
        .select()
        .single();
    return Seller.fromMap(row);
  }

  Future<Seller> updateSeller(String sellerId, SellerDraft draft) async {
    final row = await _client
        .from('sellers')
        .update(draft.toMap())
        .eq('id', sellerId)
        .select()
        .single();
    return Seller.fromMap(row);
  }

  // ---- Food management ----

  /// All of the seller's foods, including unavailable ones.
  Future<List<Food>> fetchMyFoods(String sellerId) async {
    final rows = await _client
        .from('foods')
        .select(_foodSelect)
        .eq('seller_id', sellerId)
        .order('created_at', ascending: false)
        .limit(100);
    return rows.map(Food.fromMap).toList(growable: false);
  }

  Future<Food> createFood(String sellerId, FoodDraft draft) async {
    final row = await _client
        .from('foods')
        .insert({...draft.toMap(), 'seller_id': sellerId})
        .select()
        .single();
    await _attachImageIfNeeded(row['id'] as String, draft.imageUrl);
    return Food.fromMap(row);
  }

  Future<Food> updateFood(String foodId, FoodDraft draft) async {
    final row = await _client
        .from('foods')
        .update(draft.toMap())
        .eq('id', foodId)
        .select()
        .single();
    await _attachImageIfNeeded(row['id'] as String, draft.imageUrl);
    return Food.fromMap(row);
  }

  Future<void> deleteFood(String foodId) async {
    await _client.from('foods').delete().eq('id', foodId);
  }

  Future<void> setFoodAvailability(
    String foodId, {
    bool? isAvailable,
    bool? isAvailableNow,
  }) async {
    final values = <String, dynamic>{};
    if (isAvailable != null) values['is_available'] = isAvailable;
    if (isAvailableNow != null) {
      values['is_available_now'] = isAvailableNow;
    }
    if (values.isEmpty) return;
    await _client.from('foods').update(values).eq('id', foodId);
  }

  Future<void> _attachImageIfNeeded(String foodId, String? imageUrl) async {
    final url = imageUrl?.trim() ?? '';
    if (url.isEmpty) return;
    await _client
        .from('food_images')
        .insert({'food_id': foodId, 'image_url': url});
  }
}
