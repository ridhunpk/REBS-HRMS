import 'dart:math';

/// Timezone, formatting, geofence distance, and ID utilities.
class DateTimeUtils {
  DateTimeUtils._();

  static final Random _secureRandom = _createRandom();

  static Random _createRandom() {
    try {
      return Random.secure();
    } catch (_) {
      return Random();
    }
  }

  /// Generates a random UUIDv4 string used as an idempotency key (`eventId`).
  static String generateUuidV4() {
    final bytes = List<int>.generate(16, (_) => _secureRandom.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;

    String hex(int value) => value.toRadixString(16).padLeft(2, '0');
    final buffer = StringBuffer();
    for (var i = 0; i < 16; i++) {
      buffer.write(hex(bytes[i]));
      if (i == 3 || i == 5 || i == 7 || i == 9) {
        buffer.write('-');
      }
    }
    return buffer.toString();
  }

  /// Converts a UTC/local instant to wall-clock time in the company offset.
  static DateTime toCompanyDateTime(DateTime instant, Duration offset) {
    return instant.toUtc().add(offset);
  }

  /// Returns YYYY-MM-DD in the configured company timezone.
  static String companyDateKey(DateTime instant, Duration offset) {
    final companyTime = toCompanyDateTime(instant, offset);
    return formatDateKey(companyTime);
  }

  /// Returns YYYY-MM in the configured company timezone.
  static String companyMonthKey(DateTime instant, Duration offset) {
    final companyTime = toCompanyDateTime(instant, offset);
    final month = companyTime.month.toString().padLeft(2, '0');
    return '${companyTime.year}-$month';
  }

  /// Returns YYYY-MM-DD from a calendar date.
  static String formatDateKey(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }

  /// Returns a pure calendar date (year, month, day) with zero time.
  static DateTime dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  /// Parses YYYY-MM-DD safely.
  static DateTime? parseDateKey(String? value) {
    if (value == null || value.isEmpty) return null;
    final parts = value.split('-');
    if (parts.length != 3) return null;
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final day = int.tryParse(parts[2]);
    if (year == null || month == null || day == null) return null;
    return DateTime(year, month, day);
  }

  /// Inclusive calendar day count between two dates.
  static int inclusiveDayCount(DateTime start, DateTime end) {
    final s = dateOnly(start);
    final e = dateOnly(end);
    return e.difference(s).inDays + 1;
  }

  /// Returns true when two inclusive date ranges overlap.
  static bool rangesOverlap(
    DateTime aStart,
    DateTime aEnd,
    DateTime bStart,
    DateTime bEnd,
  ) {
    final as = dateOnly(aStart);
    final ae = dateOnly(aEnd);
    final bs = dateOnly(bStart);
    final be = dateOnly(bEnd);
    return !ae.isBefore(bs) && !be.isBefore(as);
  }

  static String formatTime(DateTime? instant, Duration offset) {
    if (instant == null) return '--:--';
    final local = toCompanyDateTime(instant, offset);
    final hour12 = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final minute = local.minute.toString().padLeft(2, '0');
    final period = local.hour >= 12 ? 'PM' : 'AM';
    return '$hour12:$minute $period';
  }

  static String formatShortDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final month = months[date.month - 1];
    final day = date.day.toString().padLeft(2, '0');
    return '$day $month ${date.year}';
  }

  static String formatDuration(Duration duration) {
    if (duration.isNegative) return '0h 00m';
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '${hours}h ${minutes}m ${seconds}s';
  }

  static String formatDurationCompact(Duration duration) {
    if (duration.isNegative) return '0h 00m';
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    return '${hours}h ${minutes}m';
  }

  /// Calculates Haversine great-circle distance in metres between coordinates.
  static double distanceMeters({
    required double startLat,
    required double startLng,
    required double endLat,
    required double endLng,
  }) {
    const earthRadiusMeters = 6371000.0;
    final dLat = _degToRad(endLat - startLat);
    final dLng = _degToRad(endLng - startLng);
    final a =
        sin(dLat / 2) * sin(dLat / 2) +
        cos(_degToRad(startLat)) *
            cos(_degToRad(endLat)) *
            sin(dLng / 2) *
            sin(dLng / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return earthRadiusMeters * c;
  }

  static double _degToRad(double degrees) => degrees * pi / 180.0;
}
