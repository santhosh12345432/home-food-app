import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../state/auth/auth_state.dart';
import '../../state/providers.dart';
import '../../widgets/common/primary_button.dart';

/// Requests location permission on first run. On completion the user is sent
/// to their role home (permission state is also stored for Phase 2 discovery).
class LocationPermissionScreen extends ConsumerStatefulWidget {
  const LocationPermissionScreen({super.key});

  @override
  ConsumerState<LocationPermissionScreen> createState() =>
      _LocationPermissionScreenState();
}

class _LocationPermissionScreenState
    extends ConsumerState<LocationPermissionScreen> {
  bool _loading = false;

  Future<void> _request() async {
    setState(() => _loading = true);
    final service = ref.read(locationServiceProvider);
    try {
      await service.requestAndStore();
      // Position caching is best-effort. If the device cannot fix a position
      // right now (GPS off, indoors, browser restrictions) the app still
      // proceeds; the user can set their location manually on the home screen.
      try {
        await service.getCurrentPosition();
      } catch (_) {
        // Ignored on purpose: never block onboarding on a position fix.
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
    if (!mounted) return;
    _goNext();
  }

  void _skip() {
    ref.read(appPrefsProvider).setLocationGranted(false);
    _goNext();
  }

  void _goNext() {
    final auth = ref.read(authControllerProvider).valueOrNull;
    if (auth is AuthAuthenticated) {
      context.go(auth.user.role.homeRoute);
    } else {
      context.go(AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 140,
                height: 140,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(40),
                ),
                child: const Icon(Icons.location_on_rounded,
                    size: 68, color: AppColors.primary),
              ),
              const SizedBox(height: 40),
              const Text(
                'Discover food near you',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              const Text(
                'Enable location to find home cooks and food sellers close to you. You can skip this and set your location later.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 15, color: Color(0xFF6B7280), height: 1.5),
              ),
              const SizedBox(height: 32),
              PrimaryButton(
                label: 'Enable location',
                icon: Icons.my_location,
                loading: _loading,
                onPressed: _request,
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: _skip,
                child: const Text('Skip for now'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
