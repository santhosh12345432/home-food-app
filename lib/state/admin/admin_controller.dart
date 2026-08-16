import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/admin_stats.dart';
import '../../models/complaint.dart';
import '../../models/delivery_partner.dart';
import '../../models/order.dart';
import '../../models/profile.dart';
import '../../models/seller.dart';
import '../../models/seller_verification.dart';
import '../../models/user_role.dart';
import '../providers.dart';

/// Overview numbers for the admin dashboard.
final adminStatsProvider = FutureProvider<AdminStats>(
  (ref) => ref.watch(adminRepositoryProvider).fetchStats(),
);

/// All user profiles.
class AdminUsersController extends AsyncNotifier<List<Profile>> {
  @override
  Future<List<Profile>> build() =>
      ref.watch(adminRepositoryProvider).fetchUsers();

  Future<void> setActive(String profileId, bool active) async {
    await ref.read(adminRepositoryProvider).setUserActive(profileId, active);
    await _reload();
  }

  Future<void> changeRole(String profileId, UserRole role) async {
    await ref
        .read(adminRepositoryProvider)
        .updateUserRole(profileId, role);
    await _reload();
  }

  Future<void> _reload() async {
    state = AsyncValue.data(
        await ref.read(adminRepositoryProvider).fetchUsers());
  }
}

final adminUsersProvider =
    AsyncNotifierProvider<AdminUsersController, List<Profile>>(
        AdminUsersController.new);

/// All sellers.
class AdminSellersController extends AsyncNotifier<List<Seller>> {
  @override
  Future<List<Seller>> build() =>
      ref.watch(adminRepositoryProvider).fetchSellers();

  Future<void> setActive(String sellerId, bool active) async {
    await ref.read(adminRepositoryProvider).setSellerActive(sellerId, active);
    await _reload();
  }

  Future<void> setVerified(String sellerId, bool verified) async {
    await ref
        .read(adminRepositoryProvider)
        .setSellerVerified(sellerId, verified);
    await _reload();
  }

  Future<void> _reload() async {
    state = AsyncValue.data(
        await ref.read(adminRepositoryProvider).fetchSellers());
  }
}

final adminSellersProvider =
    AsyncNotifierProvider<AdminSellersController, List<Seller>>(
        AdminSellersController.new);

/// Seller verification documents.
class AdminVerificationsController
    extends AsyncNotifier<List<SellerVerification>> {
  @override
  Future<List<SellerVerification>> build() =>
      ref.watch(adminRepositoryProvider).fetchVerifications();

  Future<void> review(String verificationId, VerificationStatus status,
      {String? note}) async {
    await ref
        .read(adminRepositoryProvider)
        .reviewVerification(verificationId, status, note: note);
    await _reload();
    ref.invalidate(adminSellersProvider);
    ref.invalidate(adminStatsProvider);
  }

  Future<void> _reload() async {
    state = AsyncValue.data(
        await ref.read(adminRepositoryProvider).fetchVerifications());
  }
}

final adminVerificationsProvider =
    AsyncNotifierProvider<AdminVerificationsController,
        List<SellerVerification>>(AdminVerificationsController.new);

/// All delivery partners.
class AdminPartnersController extends AsyncNotifier<List<DeliveryPartner>> {
  @override
  Future<List<DeliveryPartner>> build() =>
      ref.watch(adminRepositoryProvider).fetchPartners();

  Future<void> setActive(String partnerId, bool active) async {
    await ref
        .read(adminRepositoryProvider)
        .setPartnerActive(partnerId, active);
    await _reload();
  }

  Future<void> setVerified(String partnerId, bool verified) async {
    await ref
        .read(adminRepositoryProvider)
        .setPartnerVerified(partnerId, verified);
    await _reload();
  }

  Future<void> _reload() async {
    state = AsyncValue.data(
        await ref.read(adminRepositoryProvider).fetchPartners());
  }
}

final adminPartnersProvider =
    AsyncNotifierProvider<AdminPartnersController, List<DeliveryPartner>>(
        AdminPartnersController.new);

/// All orders (read-only for the admin).
final adminOrdersProvider = AsyncNotifierProvider<AdminOrdersController,
    List<Order>>(AdminOrdersController.new);

class AdminOrdersController extends AsyncNotifier<List<Order>> {
  @override
  Future<List<Order>> build() =>
      ref.watch(adminRepositoryProvider).fetchOrders();
}

/// All complaints.
class AdminComplaintsController extends AsyncNotifier<List<Complaint>> {
  @override
  Future<List<Complaint>> build() =>
      ref.watch(adminRepositoryProvider).fetchComplaints();

  Future<void> updateStatus(String complaintId, ComplaintStatus status,
      {String? note}) async {
    await ref
        .read(adminRepositoryProvider)
        .updateComplaintStatus(complaintId, status, note: note);
    await _reload();
    ref.invalidate(adminStatsProvider);
  }

  Future<void> _reload() async {
    state = AsyncValue.data(
        await ref.read(adminRepositoryProvider).fetchComplaints());
  }
}

final adminComplaintsProvider =
    AsyncNotifierProvider<AdminComplaintsController, List<Complaint>>(
        AdminComplaintsController.new);
