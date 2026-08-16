import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/food.dart';
import '../auth/auth_state.dart';
import '../providers.dart';

/// Favourite foods for quick lookup and display.
class FavouritesState {
  const FavouritesState({this.foodIds = const {}, this.foods = const []});

  final Set<String> foodIds;
  final List<Food> foods;

  bool isFavourite(String foodId) => foodIds.contains(foodId);
}

class FavouritesController extends AsyncNotifier<FavouritesState> {
  @override
  Future<FavouritesState> build() async {
    final auth = ref.read(authControllerProvider).valueOrNull;
    if (auth is! AuthAuthenticated) return const FavouritesState();
    return _reload(auth.user.id);
  }

  Future<FavouritesState> _reload(String profileId) async {
    final foods =
        await ref.read(favouritesRepositoryProvider).fetchFavouriteFoods(profileId);
    return FavouritesState(
      foodIds: foods.map((food) => food.id).toSet(),
      foods: foods,
    );
  }

  Future<void> toggleFood(String foodId) async {
    final auth = ref.read(authControllerProvider).valueOrNull;
    if (auth is! AuthAuthenticated) return;

    final repo = ref.read(favouritesRepositoryProvider);
    final current = state.valueOrNull ?? const FavouritesState();
    if (current.foodIds.contains(foodId)) {
      await repo.removeFood(auth.user.id, foodId);
    } else {
      await repo.addFood(auth.user.id, foodId);
    }
    state = AsyncValue.data(await _reload(auth.user.id));
  }
}
