import 'package:flutter/material.dart';

import '../../core/config/env_config.dart';
import '../../core/theme/app_colors.dart';

/// Shown instead of the app when required environment configuration is missing,
/// so boot failures are never a confusing crash.
class ConfigErrorScreen extends StatelessWidget {
  const ConfigErrorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final missing = EnvConfig.missingKeys;

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'HomeFood',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary),
      ),
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.settings_suggest_outlined,
                      size: 64, color: AppColors.warning),
                  const SizedBox(height: 16),
                  const Text(
                    'Configuration required',
                    textAlign: TextAlign.center,
                    style:
                        TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'The app needs external service keys before it can start. '
                    'Pass them at build time with --dart-define, e.g.\n\n'
                    'flutter run --dart-define=SUPABASE_URL=... '
                    '--dart-define=SUPABASE_ANON_KEY=...\n\n'
                    'See docs/CONFIGURATION.md for details.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textSecondary, height: 1.5),
                  ),
                  const SizedBox(height: 24),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Missing keys',
                              style: TextStyle(fontWeight: FontWeight.w700)),
                          const SizedBox(height: 8),
                          for (final key in missing)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                children: [
                                  const Icon(Icons.error_outline,
                                      size: 18, color: AppColors.error),
                                  const SizedBox(width: 8),
                                  Flexible(child: Text(key)),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
