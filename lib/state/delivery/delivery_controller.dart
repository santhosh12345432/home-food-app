import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/address.dart';
import '../../models/delivery_assignment.dart';
import '../../models/delivery_partner.dart';
import '../../models/delivery_request.dart';
import '../providers.dart';

/// The current user's delivery partner record (null until onboarding).
class DeliveryPartnerController extends AsyncNotifier<DeliveryPartner?> {
  @override
  Future<DeliveryPartner?> build() =>
      ref.watch(deliveryRepositoryProvider).fetchMyPartner();

  Future<void> createPartner(DeliveryPartnerDraft draft) async {
    final created =
        await ref.read(deliveryRepositoryProvider).createPartner(draft);
    state = AsyncValue.data(created);
  }

  Future<void> updatePartner(DeliveryPartnerDraft draft) async {
    final partner = state.valueOrNull;
    if (partner == null) return;
    final updated = await ref
        .read(deliveryRepositoryProvider)
        .updatePartner(partner.id, draft);
    state = AsyncValue.data(updated);
  }

  Future<void> toggleOnline(bool online) async {
    final partner = state.valueOrNull;
    if (partner == null) return;
    await ref.read(deliveryRepositoryProvider).setOnline(partner.id, online);
    state = AsyncValue.data(partner.copyWith(isOnline: online));
  }
}

final deliveryPartnerProvider =
    AsyncNotifierProvider<DeliveryPartnerController, DeliveryPartner?>(
        DeliveryPartnerController.new);

/// Open delivery requests in the pool.
class DeliveryRequestsController extends AsyncNotifier<List<DeliveryRequest>> {
  @override
  Future<List<DeliveryRequest>> build() =>
      ref.watch(deliveryRepositoryProvider).availableOrders();

  Future<String> claim(String orderId) async {
    final assignmentId =
        await ref.read(deliveryRepositoryProvider).claimOrder(orderId);
    ref.invalidate(deliveryRequestsProvider);
    ref.invalidate(myDeliveriesProvider);
    return assignmentId;
  }
}

final deliveryRequestsProvider =
    AsyncNotifierProvider<DeliveryRequestsController, List<DeliveryRequest>>(
        DeliveryRequestsController.new);

/// The partner's own deliveries (active + completed).
class MyDeliveriesController extends AsyncNotifier<List<DeliveryAssignment>> {
  @override
  Future<List<DeliveryAssignment>> build() async {
    final partnerId = ref.watch(deliveryPartnerProvider).valueOrNull?.id;
    if (partnerId == null) return const <DeliveryAssignment>[];
    return ref.watch(deliveryRepositoryProvider).fetchAssignments(partnerId);
  }

  Future<void> pickup(String assignmentId) async {
    await ref.read(deliveryRepositoryProvider).pickup(assignmentId);
    await _reload();
  }

  Future<void> start(String assignmentId) async {
    await ref.read(deliveryRepositoryProvider).start(assignmentId);
    await _reload();
  }

  Future<void> complete(String assignmentId) async {
    await ref.read(deliveryRepositoryProvider).complete(assignmentId);
    await _reload();
  }

  Future<void> release(String assignmentId) async {
    await ref.read(deliveryRepositoryProvider).release(assignmentId);
    await _reload();
  }

  Future<void> _reload() async {
    final partnerId = ref.read(deliveryPartnerProvider).valueOrNull?.id;
    if (partnerId == null) return;
    state = AsyncValue.data(
        await ref.read(deliveryRepositoryProvider).fetchAssignments(partnerId));
  }
}

final myDeliveriesProvider =
    AsyncNotifierProvider<MyDeliveriesController, List<DeliveryAssignment>>(
        MyDeliveriesController.new);

/// Single delivery task for the detail screen.
final deliveryTaskProvider = FutureProvider.family<DeliveryAssignment?, String>(
  (ref, assignmentId) =>
      ref.watch(deliveryRepositoryProvider).fetchAssignment(assignmentId),
);

/// Drop address of an assigned delivery (RLS exposes it to the partner).
final deliveryDropAddressProvider = FutureProvider.family<Address?, String>(
  (ref, addressId) =>
      ref.watch(addressRepositoryProvider).fetchAddressById(addressId),
);

/// Earnings summary for the partner's profile.
final deliveryEarningsProvider = FutureProvider<DeliveryEarnings>(
  (ref) => ref.watch(deliveryRepositoryProvider).earnings(),
);
