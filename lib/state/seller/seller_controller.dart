import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/food.dart';
import '../../models/food_draft.dart';
import '../../models/order.dart';
import '../../models/seller.dart';
import '../../models/seller_draft.dart';
import '../providers.dart';

/// The current user's seller record (null until they complete setup).
class SellerController extends AsyncNotifier<Seller?> {
  @override
  Future<Seller?> build() => ref.watch(sellerRepositoryProvider).fetchMySeller();

  Future<void> createSeller(SellerDraft draft) async {
    final created =
        await ref.read(sellerRepositoryProvider).createSeller(draft);
    state = AsyncValue.data(created);
  }

  Future<void> updateSeller(String sellerId, SellerDraft draft) async {
    final updated =
        await ref.read(sellerRepositoryProvider).updateSeller(sellerId, draft);
    state = AsyncValue.data(updated);
  }

  Future<void> refresh() async {
    state = AsyncValue.data(
        await ref.read(sellerRepositoryProvider).fetchMySeller());
  }
}

final sellerProvider =
    AsyncNotifierProvider<SellerController, Seller?>(SellerController.new);

/// The seller's menu. Rebuilds automatically once [sellerProvider] resolves.
class SellerFoodsController extends AsyncNotifier<List<Food>> {
  @override
  Future<List<Food>> build() async {
    final sellerId = ref.watch(sellerProvider).valueOrNull?.id;
    if (sellerId == null) return const <Food>[];
    return ref.watch(sellerRepositoryProvider).fetchMyFoods(sellerId);
  }

  Future<void> add(FoodDraft draft) async {
    final sellerId = ref.read(sellerProvider).valueOrNull?.id;
    if (sellerId == null) return;
    await ref.read(sellerRepositoryProvider).createFood(sellerId, draft);
    await _reload();
  }

  Future<void> edit(String foodId, FoodDraft draft) async {
    await ref.read(sellerRepositoryProvider).updateFood(foodId, draft);
    await _reload();
  }

  Future<void> remove(String foodId) async {
    await ref.read(sellerRepositoryProvider).deleteFood(foodId);
    await _reload();
  }

  Future<void> toggleAvailability(
      String foodId, bool available, {bool? availableNow}) async {
    await ref
        .read(sellerRepositoryProvider)
        .setFoodAvailability(foodId,
            isAvailable: available, isAvailableNow: availableNow);
    await _reload();
  }

  Future<void> _reload() async {
    final sellerId = ref.read(sellerProvider).valueOrNull?.id;
    if (sellerId == null) return;
    state = AsyncValue.data(
        await ref.read(sellerRepositoryProvider).fetchMyFoods(sellerId));
  }
}

final myFoodsProvider =
    AsyncNotifierProvider<SellerFoodsController, List<Food>>(
        SellerFoodsController.new);

/// Orders placed at the seller's shop.
class SellerOrdersController extends AsyncNotifier<List<Order>> {
  @override
  Future<List<Order>> build() async {
    final sellerId = ref.watch(sellerProvider).valueOrNull?.id;
    if (sellerId == null) return const <Order>[];
    return ref.watch(orderRepositoryProvider).fetchSellerOrders(sellerId);
  }

  Future<void> updateStatus(String orderId, OrderStatus status) async {
    await ref
        .read(orderRepositoryProvider)
        .sellerUpdateOrderStatus(orderId, status);
    await _reload();
  }

  Future<void> cancel(String orderId, {String? reason}) async {
    await ref
        .read(orderRepositoryProvider)
        .sellerCancelOrder(orderId, reason: reason);
    await _reload();
  }

  Future<void> _reload() async {
    final sellerId = ref.read(sellerProvider).valueOrNull?.id;
    if (sellerId == null) return;
    state = AsyncValue.data(
        await ref.read(orderRepositoryProvider).fetchSellerOrders(sellerId));
  }
}

final sellerOrdersProvider =
    AsyncNotifierProvider<SellerOrdersController, List<Order>>(
        SellerOrdersController.new);
