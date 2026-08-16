import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/app_constants.dart';

/// Thin wrapper over SharedPreferences for app-local flags and cached values.
class AppPrefs {
  AppPrefs(this._prefs);

  final SharedPreferences _prefs;

  Future<void> setOnboardingSeen() =>
      _prefs.setBool(AppConstants.prefsOnboardingSeen, true);

  Future<bool> getOnboardingSeen() async =>
      _prefs.getBool(AppConstants.prefsOnboardingSeen) ?? false;

  Future<void> setLocationGranted(bool granted) =>
      _prefs.setBool(AppConstants.prefsLocationGranted, granted);

  Future<bool> getLocationGranted() async =>
      _prefs.getBool(AppConstants.prefsLocationGranted) ?? false;

  Future<void> cachePosition(Position position) async {
    await _prefs.setDouble(AppConstants.prefsUserLatitude, position.latitude);
    await _prefs.setDouble(
        AppConstants.prefsUserLongitude, position.longitude);
  }

  Future<double?> getCachedLatitude() async =>
      _prefs.getDouble(AppConstants.prefsUserLatitude);

  Future<double?> getCachedLongitude() async =>
      _prefs.getDouble(AppConstants.prefsUserLongitude);

  Future<void> setLastSignedIn(bool value) =>
      _prefs.setBool(AppConstants.prefsLastSignedIn, value);

  Future<bool> getLastSignedIn() async =>
      _prefs.getBool(AppConstants.prefsLastSignedIn) ?? false;
}
