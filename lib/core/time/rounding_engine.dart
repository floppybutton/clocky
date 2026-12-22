import 'package:intl/intl.dart';

class RoundingEngine {
  const RoundingEngine._();

  /// Aligns [raw] to the nearest [incrementMinutes] using standard half-up rounding.
  ///
  /// For 6-minute (0.1 hour) increments:
  /// - 08:00:00 .. 08:02:59 -> 08:00
  /// - 08:03:00 .. 08:05:59 -> 08:06
  /// - 23:57:00 .. 23:59:59 -> next day 00:00
  ///
  /// When [incrementMinutes] <= 0, returns the exact minute (seconds cleared).
  static DateTime align(DateTime raw, int incrementMinutes) {
    if (incrementMinutes <= 0) {
      return DateTime(raw.year, raw.month, raw.day, raw.hour, raw.minute);
    }

    final secondsSinceMidnight =
        raw.hour * 3600 + raw.minute * 60 + raw.second;
    final stepSeconds = incrementMinutes * 60;
    final halfStepSeconds = stepSeconds ~/ 2;
    final roundedSteps = (secondsSinceMidnight + halfStepSeconds) ~/ stepSeconds;
    final roundedMinutes = roundedSteps * incrementMinutes;

    return DateTime(raw.year, raw.month, raw.day, 0, roundedMinutes);
  }

  static String incrementLabel(int minutes) {
    switch (minutes) {
      case 0:
        return 'Exact (No rounding)';
      case 6:
        return '0.1 hr (6 min)';
      case 15:
        return '0.25 hr (15 min)';
      default:
        return '$minutes min';
    }
  }

  static String shortIncrementLabel(int minutes) {
    switch (minutes) {
      case 0:
        return 'Exact';
      case 6:
        return '0.1h';
      case 15:
        return '15m';
      default:
        return '${minutes}m';
    }
  }

  /// Formats a duration as "7h 42m" (or "0h 00m").
  static String formatHm(Duration duration) {
    final safe = duration.isNegative ? Duration.zero : duration;
    final totalMinutes = safe.inMinutes;
    final hours = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;
    final paddedMinutes = minutes.toString().padLeft(2, '0');
    return '${hours}h ${paddedMinutes}m';
  }

  /// Formats a duration as decimal hours (e.g., "7.7h").
  static String formatDecimalHours(Duration duration, {int decimals = 1}) {
    final safe = duration.isNegative ? Duration.zero : duration;
    final hours = safe.inMinutes / 60.0;
    return '${hours.toStringAsFixed(decimals)}h';
  }

  static String formatStopwatch(Duration duration) {
    final safe = duration.isNegative ? Duration.zero : duration;
    final hours = safe.inHours.toString().padLeft(2, '0');
    final minutes = (safe.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (safe.inSeconds % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }

  static String weekdayName(int weekday) {
    switch (weekday) {
      case DateTime.monday:
        return 'Monday';
      case DateTime.tuesday:
        return 'Tuesday';
      case DateTime.wednesday:
        return 'Wednesday';
      case DateTime.thursday:
        return 'Thursday';
      case DateTime.friday:
        return 'Friday';
      case DateTime.saturday:
        return 'Saturday';
      case DateTime.sunday:
        return 'Sunday';
      default:
        return 'Monday';
    }
  }

  static String formatClockTime(DateTime dateTime, {required bool use24Hour}) {
    return DateFormat(use24Hour ? 'HH:mm' : 'h:mm a').format(dateTime);
  }

  static String formatHourMinute(
    int hour24,
    int minute, {
    required bool use24Hour,
  }) {
    final mm = minute.toString().padLeft(2, '0');
    if (use24Hour) {
      return '${hour24.toString().padLeft(2, '0')}:$mm';
    }
    final period = hour24 >= 12 ? 'PM' : 'AM';
    final h12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
    return '$h12:$mm $period';
  }

  static String weekdayShort(int weekday) {
    return weekdayName(weekday).substring(0, 3);
  }
}
