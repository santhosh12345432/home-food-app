import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/config/env_config.dart';
import 'screens/auth/config_error_screen.dart';
import 'services/supabase_service.dart';
import 'state/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await EnvConfig.load();

  if (!EnvConfig.isConfigured) {
    runApp(const ConfigErrorScreen());
    return;
  }

  try {
    await SupabaseService.init();
  } catch (error) {
    // Supabase init failing (e.g. invalid project URL) must not crash the app.
    runApp(const ConfigErrorScreen());
    return;
  }

  final prefs = await SharedPreferences.getInstance();

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const FoodMarketplaceApp(),
    ),
  );
}
