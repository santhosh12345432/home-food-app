import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/errors/app_exception.dart';
import '../models/delivery_assignment.dart';
import '../models/delivery_partner.dart';
import '../models/delivery_request.dart';

/// Delivery partner data access: profile, online status, order pool and
/// the delivery lifecycle. All state transitions run through the Phase 5
/// RPCs so the state machine is enforced server-side.
class DeliveryRepository {
  DeliveryRepository(this._client);

  final SupabaseClient _client;

  String? get _profileId => _client.auth.currentUser?.id;

  // ---- Profile ----

  Future<DeliveryPartner?> fetchMyPartner() async {
    final profileId = _profileId;
    if (profileId == null) return null;
    final row = await _client
        .from('delivery_partners')
        .select()
        .eq('profile_id', profileId)
        .maybeSingle();
    if (row == null) return null;
    return DeliveryPartner.fromMap(row);
  }

  Future<DeliveryPartner> createPartner(DeliveryPartnerDraft draft) async {
    final profileId = _profileId;
    if (profileId == null) {
      throw const AppException('You need to be signed in.');
    }
    final row = await _client
        .from('delivery_partners')
        .insert({...draft.toMap(), 'profile_id': profileId})
        .select()
        .single();
    return DeliveryPartner.fromMap(row);
  }

  Future<DeliveryPartner> updatePartner(
      String partnerId, DeliveryPartnerDraft draft) async {
    final row = await _client
        .from('delivery_partners')
        .update(draft.toMap())
        .eq('id', partnerId)
        .select()
        .single();
    return DeliveryPartner.fromMap(row);
  }

  Future<void> setOnline(String partnerId, bool online) async {
    await _client
        .from('delivery_partners')
        .update({'is_online': online})
        .eq('id', partnerId);
  }

  // ---- Order pool ----

  Future<List<DeliveryRequest>> availableOrders() async {
    final data = await _client.rpc('delivery_available_orders');
    final raw = data as List;
    return raw
        .map((item) => DeliveryRequest.fromMap(Map<String, dynamic>.from(
            item as Map)))
        .toList(growable: false);
  }

  // ---- Assignments ----

  Future<String> claimOrder(String orderId) async {
    final data = await _client.rpc('delivery_claim_order', params: {
      'p_order_id': orderId,
    });
    return data as String;
  }

  Future<List<DeliveryAssignment>> fetchAssignments(String partnerId) async {
    final rows = await _client
        .from('delivery_assignments')
        .select('*, orders(order_items(*))')
        .eq('delivery_partner_id', partnerId)
        .order('created_at', ascending: false)
        .limit(100);
    return rows.map(DeliveryAssignment.fromMap).toList(growable: false);
  }

  Future<DeliveryAssignment?> fetchAssignment(String assignmentId) async {
    final row = await _client
        .from('delivery_assignments')
        .select('*, orders(order_items(*))')
        .eq('id', assignmentId)
        .maybeSingle();
    if (row == null) return null;
    return DeliveryAssignment.fromMap(row);
  }

  Future<void> pickup(String assignmentId) async {
    await _client.rpc('delivery_pickup', params: {
      'p_assignment_id': assignmentId,
    });
  }

  Future<void> start(String assignmentId) async {
    await _client.rpc('delivery_start', params: {
      'p_assignment_id': assignmentId,
    });
  }

  Future<void> complete(String assignmentId) async {
    await _client.rpc('delivery_complete', params: {
      'p_assignment_id': assignmentId,
    });
  }

  Future<void> release(String assignmentId) async {
    await _client.rpc('delivery_release', params: {
      'p_assignment_id': assignmentId,
    });
  }

  // ---- Earnings ----

  Future<DeliveryEarnings> earnings() async {
    final data = await _client.rpc('delivery_partner_earnings');
    return DeliveryEarnings.fromMap(Map<String, dynamic>.from(data as Map));
  }
}
