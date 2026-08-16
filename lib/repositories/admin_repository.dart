import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/errors/app_exception.dart';
import '../models/admin_stats.dart';
import '../models/complaint.dart';
import '../models/delivery_partner.dart';
import '../models/order.dart';
import '../models/profile.dart';
import '../models/seller.dart';
import '../models/seller_verification.dart';
import '../models/user_role.dart';

/// Admin-only data access. Every method is guarded by RLS (admin policies
/// on all tables) or a `security definer` RPC that re-checks `is_admin()`.
class AdminRepository {
  AdminRepository(this._client);

  final SupabaseClient _client;

  void _guard() {
    if (_client.auth.currentUser == null) {
      throw const AppException('You need to be signed in.');
    }
  }

  // ---- Overview ----

  Future<AdminStats> fetchStats() async {
    _guard();
    final data = await _client.rpc('admin_dashboard_stats');
    return AdminStats.fromMap(Map<String, dynamic>.from(data as Map));
  }

  // ---- Users ----

  Future<List<Profile>> fetchUsers() async {
    _guard();
    final rows = await _client
        .from('profiles')
        .select()
        .order('created_at', ascending: false)
        .limit(200);
    return rows.map(Profile.fromMap).toList(growable: false);
  }

  Future<void> setUserActive(String profileId, bool active) async {
    _guard();
    await _client
        .from('profiles')
        .update({'is_active': active})
        .eq('id', profileId);
  }

  Future<void> updateUserRole(String profileId, UserRole role) async {
    _guard();
    await _client.rpc('admin_update_profile_role', params: {
      'p_profile_id': profileId,
      'p_role': role.apiValue,
    });
  }

  // ---- Sellers ----

  Future<List<Seller>> fetchSellers() async {
    _guard();
    final rows = await _client
        .from('sellers')
        .select()
        .order('created_at', ascending: false)
        .limit(200);
    return rows.map(Seller.fromMap).toList(growable: false);
  }

  Future<void> setSellerActive(String sellerId, bool active) async {
    _guard();
    await _client
        .from('sellers')
        .update({'is_active': active})
        .eq('id', sellerId);
  }

  Future<void> setSellerVerified(String sellerId, bool verified) async {
    _guard();
    await _client
        .from('sellers')
        .update({'is_verified': verified})
        .eq('id', sellerId);
  }

  Future<List<SellerVerification>> fetchVerifications() async {
    _guard();
    final rows = await _client
        .from('seller_verifications')
        .select()
        .order('created_at', ascending: false)
        .limit(200);
    return rows.map(SellerVerification.fromMap).toList(growable: false);
  }

  Future<void> reviewVerification(
    String verificationId,
    VerificationStatus status, {
    String? note,
  }) async {
    _guard();
    await _client.rpc('admin_review_seller_verification', params: {
      'p_verification_id': verificationId,
      'p_status': status.apiValue,
      'p_note': note,
    });
  }

  // ---- Delivery partners ----

  Future<List<DeliveryPartner>> fetchPartners() async {
    _guard();
    final rows = await _client
        .from('delivery_partners')
        .select()
        .order('created_at', ascending: false)
        .limit(200);
    return rows.map(DeliveryPartner.fromMap).toList(growable: false);
  }

  Future<void> setPartnerActive(String partnerId, bool active) async {
    _guard();
    await _client
        .from('delivery_partners')
        .update({'is_active': active})
        .eq('id', partnerId);
  }

  Future<void> setPartnerVerified(String partnerId, bool verified) async {
    _guard();
    await _client
        .from('delivery_partners')
        .update({'is_verified': verified})
        .eq('id', partnerId);
  }

  // ---- Orders ----

  Future<List<Order>> fetchOrders() async {
    _guard();
    final rows = await _client
        .from('orders')
        .select('*, order_items(*)')
        .order('created_at', ascending: false)
        .limit(100);
    return rows.map(Order.fromMap).toList(growable: false);
  }

  // ---- Complaints ----

  Future<List<Complaint>> fetchComplaints() async {
    _guard();
    final rows = await _client
        .from('complaints')
        .select()
        .order('created_at', ascending: false)
        .limit(200);
    return rows.map(Complaint.fromMap).toList(growable: false);
  }

  Future<void> updateComplaintStatus(
    String complaintId,
    ComplaintStatus status, {
    String? note,
  }) async {
    _guard();
    await _client.rpc('admin_update_complaint_status', params: {
      'p_complaint_id': complaintId,
      'p_status': status.apiValue,
      'p_note': note,
    });
  }
}
