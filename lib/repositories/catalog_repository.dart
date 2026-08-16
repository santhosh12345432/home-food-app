import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/category.dart';
import '../models/food.dart';
import '../models/seller.dart';

/// Catalog (categories, foods, sellers) data access.
class CatalogRepository {
  CatalogRepository(this._client);

  final SupabaseClient _client;

  static const String _foodSelect = '*, sellers(*), food_images(*)';

  Future<List<Category>> fetchCategories() async {
    final rows = await _client
        .from('categories')
        .select()
        .eq('is_active', true)
        .order('sort_order');
    return rows.map(Category.fromMap).toList(growable: false);
  }

  Future<Food?> fetchFoodById(String foodId) async {
    final row = await _client
        .from('foods')
        .select(_foodSelect)
        .eq('id', foodId)
        .maybeSingle();
    if (row == null) return null;
    return Food.fromMap(row);
  }

  Future<List<Food>> fetchFoods({
    bool availableNow = false,
    String orderBy = 'created_at',
    bool descending = true,
    int limit = 20,
  }) async {
    var query = _client.from('foods').select(_foodSelect).eq('is_available', true);
    if (availableNow) {
      query = query.eq('is_available_now', true);
    }
    final rows = await query.order(orderBy, ascending: !descending).limit(limit);
    return rows.map(Food.fromMap).toList(growable: false);
  }

  Future<Category?> fetchCategoryBySlug(String slug) async {
    final row = await _client
        .from('categories')
        .select()
        .eq('slug', slug)
        .maybeSingle();
    if (row == null) return null;
    return Category.fromMap(row);
  }

  Future<List<Food>> fetchFoodsByCategorySlug(String slug) async {
    final cat = await _client
        .from('categories')
        .select('id')
        .eq('slug', slug)
        .maybeSingle();
    if (cat == null) return const <Food>[];
    final rows = await _client
        .from('foods')
        .select(_foodSelect)
        .eq('is_available', true)
        .eq('category_id', cat['id'])
        .order('created_at', ascending: false)
        .limit(50);
    return rows.map(Food.fromMap).toList(growable: false);
  }

  Future<List<Food>> fetchFoodsBySeller(String sellerId) async {
    final rows = await _client
        .from('foods')
        .select(_foodSelect)
        .eq('seller_id', sellerId)
        .eq('is_available', true)
        .order('created_at', ascending: false)
        .limit(50);
    return rows.map(Food.fromMap).toList(growable: false);
  }

  Future<List<Food>> searchFoods(String query, {bool vegOnly = false}) async {
    final term = query.trim();
    if (term.isEmpty) return const <Food>[];
    final rows = await _client
        .from('foods')
        .select(_foodSelect)
        .eq('is_available', true)
        .or('name.ilike.%$term%,description.ilike.%$term%')
        .limit(50);
    var foods = rows.map(Food.fromMap).toList(growable: false);
    if (vegOnly) {
      foods = foods.where((food) => food.isVegetarian).toList(growable: false);
    }
    return foods;
  }

  Future<Seller?> fetchSellerById(String sellerId) async {
    final row = await _client
        .from('sellers')
        .select()
        .eq('id', sellerId)
        .maybeSingle();
    if (row == null) return null;
    return Seller.fromMap(row);
  }

  Future<List<Seller>> fetchNearbySellers({int limit = 20}) async {
    final rows = await _client
        .from('sellers')
        .select()
        // Any active shop shows up; the verified badge communicates status.
        .eq('is_active', true)
        .order('created_at', ascending: false)
        .limit(limit);
    return rows.map(Seller.fromMap).toList(growable: false);
  }
}
