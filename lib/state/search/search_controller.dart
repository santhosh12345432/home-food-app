import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/food.dart';
import '../providers.dart';

class FoodSearchState {
  const FoodSearchState({
    this.query = '',
    this.results = const [],
    this.vegOnly = false,
  });

  final String query;
  final List<Food> results;
  final bool vegOnly;
}

/// Search results controller.
class SearchController extends AsyncNotifier<FoodSearchState> {
  @override
  Future<FoodSearchState> build() async => const FoodSearchState();

  Future<void> search(String query, {bool vegOnly = false}) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final results = await ref
          .read(catalogRepositoryProvider)
          .searchFoods(query, vegOnly: vegOnly);
      return FoodSearchState(query: query, results: results, vegOnly: vegOnly);
    });
  }

  void clear() {
    state = const AsyncValue.data(FoodSearchState());
  }
}
