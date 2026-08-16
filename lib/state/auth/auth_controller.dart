import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/app_user.dart';
import '../../models/profile.dart';
import '../../models/user_role.dart';
import '../providers.dart';
import 'auth_state.dart';

/// Central authentication controller. Owns session restore, sign up, sign in,
/// OTP verification and sign out.
class AuthController extends AsyncNotifier<AuthState> {
  @override
  Future<AuthState> build() async {
    final authRepo = ref.read(authRepositoryProvider);
    final session = authRepo.currentSession;
    if (session != null) return _loadUser(session.user.id);

    // Cold start: `Supabase.initialize` restores the persisted session
    // asynchronously. If the user has signed in before, wait briefly for that
    // recovery instead of wrongly showing the login screen.
    final prefs = ref.read(appPrefsProvider);
    if (!await prefs.getLastSignedIn()) {
      return const AuthUnauthenticated();
    }
    try {
      final restored = await authRepo.authStateChanges
          .firstWhere((authState) => authState.session != null)
          .timeout(const Duration(seconds: 3));
      return await _loadUser(restored.session!.user.id);
    } on TimeoutException {
      return const AuthUnauthenticated();
    }
  }

  Future<AuthState> _loadUser(String userId) async {
    final profileRepo = ref.read(profileRepositoryProvider);
    final authRepo = ref.read(authRepositoryProvider);
    final authUser = authRepo.currentUser;

    var profile = await profileRepo.fetchProfile(userId);

    if (profile == null) {
      // Fallback: the DB trigger normally creates the profile on signup.
      final meta = authUser?.userMetadata ?? const <String, dynamic>{};
      final local = Profile(
        id: userId,
        role: UserRole.fromApiValue(meta['role'] as String?),
        fullName: (meta['full_name'] ?? meta['name']) as String?,
        email: authUser?.email ?? meta['email'] as String?,
        phone: meta['phone'] as String?,
      );
      try {
        profile = await profileRepo.upsert(local);
      } on Exception {
        // Keep the local profile even if the upsert is rejected.
        profile = local;
      }
    }

    return AuthAuthenticated(AppUser.fromProfile(profile));
  }

  Future<Profile> refreshProfile() async {
    final auth = state.valueOrNull;
    if (auth is! AuthAuthenticated) throw StateError('Not authenticated');
    final profile = await ref.read(profileRepositoryProvider).fetchProfile(auth.user.id);
    if (profile != null) {
      state = AsyncValue.data(AuthAuthenticated(auth.user.copyWith(profile: profile)));
    }
    return profile ?? auth.user.profile!;
  }

  /// Registers a new account. Returns true when the session is established
  /// immediately (email confirmation disabled). Returns false when an OTP
  /// verification step is required first.
  Future<bool> signUp({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    required UserRole role,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final res = await ref.read(authRepositoryProvider).signUp(
            email: email,
            password: password,
            fullName: fullName,
            phone: phone,
            role: role,
          );
      final session = res.session;
      if (session == null) return const AuthUnauthenticated();
      await ref.read(appPrefsProvider).setLastSignedIn(true);
      return _loadUser(session.user.id);
    });
    return state.hasValue && state.value is AuthAuthenticated;
  }

  Future<bool> login({required String email, required String password}) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final res = await ref
          .read(authRepositoryProvider)
          .signInWithPassword(email: email, password: password);
      await ref.read(appPrefsProvider).setLastSignedIn(true);
      return _loadUser(res.user!.id);
    });
    return state.hasValue && state.value is AuthAuthenticated;
  }

  /// Sends a sign-in OTP to an email. Does not change auth state.
  Future<void> sendEmailOtp(String email) {
    return ref.read(authRepositoryProvider).sendEmailOtp(email);
  }

  Future<bool> verifyEmailOtp({
    required String email,
    required String token,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final res = await ref
          .read(authRepositoryProvider)
          .verifyEmailOtp(email: email, token: token);
      final session = res.session;
      if (session == null) return const AuthUnauthenticated();
      await ref.read(appPrefsProvider).setLastSignedIn(true);
      return _loadUser(session.user.id);
    });
    return state.hasValue && state.value is AuthAuthenticated;
  }

  Future<void> signOut() async {
    state = const AsyncLoading();
    try {
      await ref.read(authRepositoryProvider).signOut();
    } finally {
      await ref.read(appPrefsProvider).setLastSignedIn(false);
      state = const AsyncValue.data(AuthUnauthenticated());
    }
  }
}
