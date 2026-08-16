import 'dart:math' as math;

/// Great-circle (haversine) distance helpers.
class DistanceService {
  DistanceService();

  static const double _earthRadiusKm = 6371;

  /// Distance in kilometres between two coordinates.
  double haversineKm({
    required double lat1,
    required double lng1,
    required double lat2,
    required double lng2,
  }) {
    final dLat = _toRadians(lat2 - lat1);
    final dLng = _toRadians(lng2 - lng1);
    final a = math.pow(math.sin(dLat / 2), 2) +
        math.cos(_toRadians(lat1)) *
            math.cos(_toRadians(lat2)) *
            math.pow(math.sin(dLng / 2), 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return _earthRadiusKm * c;
  }

  double _toRadians(double degrees) => degrees * math.pi / 180;
}
