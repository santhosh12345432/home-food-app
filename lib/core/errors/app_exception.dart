/// Application-level exception with a user-safe message.
class AppException implements Exception {
  const AppException(this.message, [this.cause]);

  final String message;
  final Object? cause;

  @override
  String toString() => message;

  /// Converts a raw error into a user-safe message.
  static String friendly(Object error) {
    if (error is AppException) return error.message;

    final text = error.toString();
    final lower = text.toLowerCase();

    // Supabase auth errors.
    if (lower.contains('email not confirmed') ||
        lower.contains('email not verified')) {
      return 'Your email is not verified yet. Use the OTP option to verify it.';
    }
    if (lower.contains('invalid login credentials')) {
      return 'Incorrect email or password. Please try again.';
    }
    if (lower.contains('user already registered')) {
      return 'An account with this email already exists. Try logging in instead.';
    }
    if (lower.contains('otp_expired')) {
      return 'This OTP has expired. Please request a new one.';
    }
    if (lower.contains('invalid token') || lower.contains('invalid_otp')) {
      return 'Invalid OTP. Please check the code and try again.';
    }
    if (lower.contains('rate limit')) {
      return 'Too many attempts. Please wait a minute and try again.';
    }
    if (lower.contains('network') ||
        lower.contains('socket') ||
        lower.contains('connection')) {
      return 'Network error. Please check your connection and try again.';
    }
    if (lower.contains('storage') && lower.contains('quota')) {
      return 'Storage quota exceeded. Please contact support.';
    }

    return 'Something went wrong. Please try again.';
  }
}
