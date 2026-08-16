import '../core/constants/app_constants.dart';

/// Formatting helpers for prices and distances.
class Formatters {
  Formatters._();

  static String price(num value) {
    final isWhole = value == value.roundToDouble();
    final text = isWhole ? value.round().toString() : value.toStringAsFixed(2);
    return '${AppConstants.currencySymbol}$text';
  }

  static String distance(double? km) {
    if (km == null) return 'Location unknown';
    if (km < 1) return '${(km * 1000).round()} m away';
    return '${km.toStringAsFixed(1)} km away';
  }

  static String prepMinutes(int minutes) {
    if (minutes <= 60) return 'Ready in $minutes min';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return m == 0 ? 'Ready in $h hr' : 'Ready in $h hr $m min';
  }

  static String rating(double value) => value.toStringAsFixed(1);

  /// e.g. `15 Aug, 2:30 PM`.
  static String dateTime(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final minute = date.minute.toString().padLeft(2, '0');
    final period = date.hour >= 12 ? 'PM' : 'AM';
    return '${date.day} ${months[date.month - 1]}, $hour:$minute $period';
  }
}
