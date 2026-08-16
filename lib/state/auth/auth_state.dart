import '../../models/app_user.dart';

/// Discriminated union of possible authentication states.
sealed class AuthState {
  const AuthState();
}

/// Initial state before restoration completes.
class AuthInitial extends AuthState {
  const AuthInitial();
}

/// An async operation (login, signup, OTP verify) is in progress.
class AuthLoading extends AuthState {
  const AuthLoading();
}

/// A signed-in user with a resolved role.
class AuthAuthenticated extends AuthState {
  const AuthAuthenticated(this.user);

  final AppUser user;
}

/// No active session.
class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated();
}
