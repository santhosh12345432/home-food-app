import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../state/auth/auth_state.dart';
import '../../state/providers.dart';
import '../../widgets/common/app_logo.dart';

/// Launch screen. Restores the session (via the auth controller) and routes
/// the user to onboarding, login, or their role home.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _navigate());
  }

  Future<void> _navigate() async {
    await Future<void>.delayed(const Duration(milliseconds: 1400));
    if (!mounted || _navigated) return;
    _navigated = true;

    final auth = ref.read(authControllerProvider).valueOrNull;
    final router = GoRouter.of(context);

    if (auth is AuthAuthenticated) {
      router.go(auth.user.role.homeRoute);
      return;
    }

    final seen = await ref.read(appPrefsProvider).getOnboardingSeen();
    if (!mounted) return;
    router.go(seen ? AppRoutes.login : AppRoutes.onboarding);
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white,
      body: Center(child: AppLogo(size: 104, showTagline: true)),
    );
  }
}
