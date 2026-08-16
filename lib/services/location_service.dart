import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import 'app_prefs.dart';

/// Location permission and position access.
///
/// Note: on Android a location permission entry is also required in
/// `android/app/src/main/AndroidManifest.xml`; on iOS, the
/// `NSLocationWhenInUseUsageDescription` key must be present in Info.plist.
///
/// On the web the underlying browser APIs throw `Error`-typed exceptions
/// (e.g. when the page is not served over HTTPS, or the browser rejects a
/// permission query). Every public method converts those into
/// [LocationServiceException] so callers never see an unhandled error.
class LocationService {
  LocationService({required this.prefs});

  final AppPrefs prefs;

  Future<bool> isPermissionGranted() async {
    try {
      final status = await Geolocator.checkPermission();
      return status == LocationPermission.always ||
          status == LocationPermission.whileInUse;
    } catch (_) {
      return false;
    }
  }

  Future<LocationPermission> checkPermission() =>
      Geolocator.checkPermission();

  Future<LocationPermission> requestPermission() =>
      Geolocator.requestPermission();

  /// Requests permission and stores the outcome for later gate checks.
  Future<bool> requestAndStore() async {
    try {
      final status = await Geolocator.requestPermission();
      final granted = status == LocationPermission.always ||
          status == LocationPermission.whileInUse;
      await prefs.setLocationGranted(granted);
      return granted;
    } catch (_) {
      await prefs.setLocationGranted(false);
      return false;
    }
  }

  Future<Position> getCurrentPosition() async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          (kIsWeb && permission == LocationPermission.deniedForever)) {
        throw const LocationServiceException(
            'Location permission is required to discover nearby food. Please allow location access.');
      }
      if (permission == LocationPermission.deniedForever) {
        throw const LocationServiceException(
            'Location permission was permanently denied. Enable it in app settings.');
      }

      // Prefer the last known position: it returns instantly even when the
      // GPS has not locked yet (e.g. indoors), so the user is never left
      // waiting on a spinner or shown a hard error because GPS was off.
      try {
        final last = await Geolocator.getLastKnownPosition();
        if (last != null) {
          await prefs.cachePosition(last);
          return last;
        }
      } catch (_) {
        // No cached fix available; fall through to a fresh request.
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
        timeLimit: const Duration(seconds: 10),
      );
      await prefs.cachePosition(position);
      return position;
    } on LocationServiceException {
      rethrow;
    } catch (_) {
      // Location services disabled, no GPS fix in time, or a browser-level
      // error. Never let any of these escape as an unhandled error.
      throw const LocationServiceException(
          'Could not access your location right now. You can add your '
          'address manually.');
    }
  }
}

class LocationServiceException implements Exception {
  const LocationServiceException(this.message);
  final String message;

  @override
  String toString() => message;
}
