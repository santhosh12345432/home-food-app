/// Central environment configuration.
///
/// Values are resolved from compile-time `--dart-define` flags, e.g.:
///
///     flutter run --dart-define=SUPABASE_URL=https://xyz.supabase.co \
///                 --dart-define=SUPABASE_ANON_KEY=<anon-public-key>
///
/// Never hard-code secret keys in source code. Keys referenced here are listed
/// in `.env.example` for documentation only.
class EnvConfig {
  EnvConfig._();

  static const List<String> _requiredKeys = <String>[
    'SUPABASE_URL',
    'SUPABASE_ANON_KEY',
  ];

  /// No-op kept for symmetry; configuration is fully compile-time.
  static Future<void> load() async {}

  static const Map<String, String> _values = <String, String>{
    'SUPABASE_URL': String.fromEnvironment('SUPABASE_URL'),
    'SUPABASE_ANON_KEY': String.fromEnvironment('SUPABASE_ANON_KEY'),
    'RAZORPAY_KEY_ID': String.fromEnvironment('RAZORPAY_KEY_ID'),
    'RAZORPAY_KEY_SECRET': String.fromEnvironment('RAZORPAY_KEY_SECRET'),
    'GOOGLE_MAPS_API_KEY': String.fromEnvironment('GOOGLE_MAPS_API_KEY'),
    'FIREBASE_WEB_API_KEY': String.fromEnvironment('FIREBASE_WEB_API_KEY'),
    'FCM_SERVER_KEY': String.fromEnvironment('FCM_SERVER_KEY'),
  };

  static String _get(String key) => (_values[key] ?? '').trim();

  /// Keys that are required for the app to boot but are not configured.
  static List<String> get missingKeys =>
      _requiredKeys.where((key) => _get(key).isEmpty).toList(growable: false);

  static bool get isConfigured => missingKeys.isEmpty;

  // ---- Supabase ----
  static String get supabaseUrl => _get('SUPABASE_URL');
  static String get supabaseAnonKey => _get('SUPABASE_ANON_KEY');

  // ---- Razorpay (Phase 3) ----
  static String get razorpayKeyId => _get('RAZORPAY_KEY_ID');
  static String get razorpayKeySecret => _get('RAZORPAY_KEY_SECRET');

  // ---- Google Maps (Phase 2/3) ----
  static String get googleMapsApiKey => _get('GOOGLE_MAPS_API_KEY');

  // ---- Firebase / FCM (Phase 7) ----
  static String get firebaseWebApiKey => _get('FIREBASE_WEB_API_KEY');
  static String get fcmServerKey => _get('FCM_SERVER_KEY');
}
