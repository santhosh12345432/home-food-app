import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/config/env_config.dart';

/// Wraps Supabase SDK initialisation.
class SupabaseService {
  SupabaseService._();

  static Future<void> init() async {
    await Supabase.initialize(
      url: EnvConfig.supabaseUrl,
      publishableKey: EnvConfig.supabaseAnonKey,
    );
  }

  static SupabaseClient get client => Supabase.instance.client;
}
