import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/address.dart';

/// Saved delivery addresses data access. RLS keeps them scoped to the user.
class AddressRepository {
  AddressRepository(this._client);

  final SupabaseClient _client;

  Future<List<Address>> fetchAddresses() async {
    final rows = await _client
        .from('addresses')
        .select()
        .order('is_default', ascending: false)
        .order('created_at', ascending: false);
    return rows.map(Address.fromMap).toList(growable: false);
  }

  /// Fetches a single address (used by the delivery flow, where RLS exposes
  /// the drop address of an assigned order to the delivery partner).
  Future<Address?> fetchAddressById(String id) async {
    final row = await _client
        .from('addresses')
        .select()
        .eq('id', id)
        .maybeSingle();
    if (row == null) return null;
    return Address.fromMap(row);
  }

  Future<Address> create(Address address) async {
    final row = await _client
        .from('addresses')
        .insert(address.toMap())
        .select()
        .single();
    final created = Address.fromMap(row);
    if (created.isDefault) {
      await setDefault(created.id);
    }
    return created;
  }

  Future<Address> update(Address address) async {
    final row = await _client
        .from('addresses')
        .update(address.toMap())
        .eq('id', address.id)
        .select()
        .single();
    return Address.fromMap(row);
  }

  Future<void> delete(String id) async {
    await _client.from('addresses').delete().eq('id', id);
  }

  /// Makes [id] the only default address for the current user.
  Future<void> setDefault(String id) async {
    await _client.rpc('set_default_address', params: {'p_address_id': id});
  }
}
