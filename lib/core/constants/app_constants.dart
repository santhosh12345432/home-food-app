/// App-wide constants.
class AppConstants {
  AppConstants._();

  static const String appName = 'HomeFood';
  static const String tagline = 'Food from home kitchens';
  static const String currencySymbol = '\u20B9'; // INR rupee

  // SharedPreferences keys
  static const String prefsOnboardingSeen = 'onboarding_seen';
  static const String prefsLocationGranted = 'location_granted';
  static const String prefsUserLatitude = 'user_lat';

  static const String prefsUserLongitude = 'user_lng';

  /// Set after a successful sign-in and cleared on sign-out. Lets the app
  /// know a persisted Supabase session may exist on cold start.
  static const String prefsLastSignedIn = 'last_signed_in';
  // Discovery defaults
  static const double defaultDiscoveryRadiusKm = 10;
  static const int minPasswordLength = 6;
}
