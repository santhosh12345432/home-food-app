import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/profile.dart';

/// Profile table access.
class ProfileRepository {
  ProfileRepository(this._client);

  final SupabaseClient _client;

  Future<Profile?> fetchProfile(String userId) async {
    final row = await _client
        .from('profiles')
        .select()
        .eq('id', userId)
        .maybeSingle();
    if (row == null) return null;
    return Profile.fromMap(row);
  }

  Future<Profile> upsert(Profile profile) async {
    final row = await _client
        .from('profiles')
        .upsert(profile.toMap())
        .select()
        .single();
    return Profile.fromMap(row);
  }

  Future<void> updateLocation(String userId, double lat, double lng) async {
    await _client
        .from('profiles')
        .update(<String, dynamic>{'location_lat': lat, 'location_lng': lng})
        .eq('id', userId);
  }

  Future<void> updateAvatar(String userId, String url) async {
    await _client
        .from('profiles')
        .update(<String, dynamic>{'avatar_url': url})
        .eq('id', userId);
  }
}
