import '../../data/models/app_settings.dart';
import '../../data/models/shift_entry.dart';
import '../../data/models/week_goal_override.dart';

class DayShiftsGroup {
  const DayShiftsGroup({
    required this.date,
    required this.shifts,
    required this.totalWorked,
  });

  final DateTime date;
  final List<ShiftEntry> shifts;
  final Duration totalWorked;
}

class DashboardMetrics {
  const DashboardMetrics({
    required this.weekStart,
    required this.weekEndExclusive,
    required this.dailyWorked,
    required this.dailyTarget,
    required this.dailyRemaining,
    required this.weeklyWorked,
    required this.weeklyTarget,
    required this.weeklyRemaining,
    required this.weeklyOvertime,
    required this.hasCustomWeekGoal,
    required this.customWeekGoalLabel,
  });

  final DateTime weekStart;
  final DateTime weekEndExclusive;
  final Duration dailyWorked;
  final Duration dailyTarget;
  final Duration dailyRemaining;
  final Duration weeklyWorked;
  final Duration weeklyTarget;
  final Duration weeklyRemaining;
  final Duration weeklyOvertime;
  final bool hasCustomWeekGoal;
  final String customWeekGoalLabel;

  double get dailyProgress {
    if (dailyTarget.inMinutes <= 0) return dailyWorked.inMinutes > 0 ? 1.0 : 0.0;
    return (dailyWorked.inSeconds / dailyTarget.inSeconds).clamp(0.0, 1.0);
  }

  double get weeklyProgress {
    if (weeklyTarget.inMinutes <= 0) {
      return weeklyWorked.inMinutes > 0 ? 1.0 : 0.0;
    }
    return (weeklyWorked.inSeconds / weeklyTarget.inSeconds).clamp(0.0, 1.0);
  }

  bool get isDailyGoalMet => dailyWorked >= dailyTarget && dailyTarget > Duration.zero;
  bool get isWeeklyGoalMet =>
      weeklyWorked >= weeklyTarget && weeklyTarget > Duration.zero;
}

class WeekCalculator {
  const WeekCalculator._();

  /// Returns local midnight of the start of the workweek containing [date].
  /// [weekStartDay] uses Dart's DateTime weekday (1 = Monday .. 7 = Sunday).
  static DateTime weekStartFor(DateTime date, int weekStartDay) {
    final localMidnight = DateTime(date.year, date.month, date.day);
    final diff = (localMidnight.weekday - weekStartDay + 7) % 7;
    return DateTime(
      localMidnight.year,
      localMidnight.month,
      localMidnight.day - diff,
    );
  }

  static DateTime weekEndExclusive(DateTime weekStart) {
    return DateTime(weekStart.year, weekStart.month, weekStart.day + 7);
  }

  static String dateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static bool isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  static List<ShiftEntry> shiftsInRange(
    List<ShiftEntry> allShifts,
    DateTime startInclusive,
    DateTime endExclusive,
  ) {
    return allShifts.where((s) {
      final anchor = s.alignedClockIn;
      return !anchor.isBefore(startInclusive) && anchor.isBefore(endExclusive);
    }).toList()
      ..sort((a, b) => a.alignedClockIn.compareTo(b.alignedClockIn));
  }

  static List<ShiftEntry> shiftsForDay(List<ShiftEntry> allShifts, DateTime day) {
    final start = DateTime(day.year, day.month, day.day);
    final end = DateTime(day.year, day.month, day.day + 1);
    return shiftsInRange(allShifts, start, end);
  }

  static Duration totalWorked(List<ShiftEntry> shifts, DateTime now) {
    var totalSeconds = 0;
    for (final s in shifts) {
      totalSeconds += s.alignedDurationAt(now).inSeconds;
    }
    return Duration(seconds: totalSeconds);
  }

  static DashboardMetrics computeMetrics({
    required List<ShiftEntry> allShifts,
    required AppSettings settings,
    required DateTime now,
    WeekGoalOverride? weekOverride,
  }) {
    final weekStart = weekStartFor(now, settings.weekStartDay);
    final weekEnd = weekEndExclusive(weekStart);
    final todayStart = DateTime(now.year, now.month, now.day);
    final tomorrowStart = DateTime(now.year, now.month, now.day + 1);

    final weekShifts = shiftsInRange(allShifts, weekStart, weekEnd);
    final todayShifts = shiftsInRange(weekShifts, todayStart, tomorrowStart);
    final priorWeekShifts = shiftsInRange(weekShifts, weekStart, todayStart);

    final weeklyWorked = totalWorked(weekShifts, now);
    final dailyWorked = totalWorked(todayShifts, now);
    final workedBeforeToday = totalWorked(priorWeekShifts, now);

    final weeklyTargetMinutes =
        weekOverride?.targetMinutes ?? settings.defaultWeeklyTargetMinutes;
    final weeklyTarget = Duration(minutes: weeklyTargetMinutes);

    // Align remaining/overtime to whole displayed worked minutes so
    // Worked + Remaining always equals Target even mid-minute while clocked in.
    final weeklyWorkedWholeMin = Duration(minutes: weeklyWorked.inMinutes);
    final weeklyDiff = weeklyTarget - weeklyWorkedWholeMin;
    final weeklyRemaining = weeklyDiff.isNegative ? Duration.zero : weeklyDiff;
    final weeklyOvertime = weeklyDiff.isNegative ? -weeklyDiff : Duration.zero;

    final Duration dailyTarget;
    if (settings.dailyGoalMode == DailyGoalMode.fixed) {
      dailyTarget = Duration(minutes: settings.fixedDailyTargetMinutes);
    } else {
      final remainingBeforeToday = weeklyTarget - workedBeforeToday;
      if (remainingBeforeToday <= Duration.zero) {
        dailyTarget = Duration.zero;
      } else {
        // Count scheduled workdays from today through the end of this workweek.
        var remainingWorkdays = 0;
        for (var i = 0; i < 7; i++) {
          final day = DateTime(weekStart.year, weekStart.month, weekStart.day + i);
          if (!day.isBefore(todayStart) &&
              settings.workdays.contains(day.weekday)) {
            remainingWorkdays++;
          }
        }
        final divisor = remainingWorkdays > 0 ? remainingWorkdays : 1;
        final pacedMinutes = (remainingBeforeToday.inMinutes / divisor).ceil();
        dailyTarget = Duration(minutes: pacedMinutes);
      }
    }

    final dailyWorkedWholeMin = Duration(minutes: dailyWorked.inMinutes);
    final dailyDiff = dailyTarget - dailyWorkedWholeMin;
    final dailyRemaining = dailyDiff.isNegative ? Duration.zero : dailyDiff;

    return DashboardMetrics(
      weekStart: weekStart,
      weekEndExclusive: weekEnd,
      dailyWorked: dailyWorked,
      dailyTarget: dailyTarget,
      dailyRemaining: dailyRemaining,
      weeklyWorked: weeklyWorked,
      weeklyTarget: weeklyTarget,
      weeklyRemaining: weeklyRemaining,
      weeklyOvertime: weeklyOvertime,
      hasCustomWeekGoal: weekOverride != null,
      customWeekGoalLabel: weekOverride?.label ?? '',
    );
  }

  /// Groups a week's shifts by local calendar day (newest day first for quick review).
  static List<DayShiftsGroup> groupWeekByDay({
    required List<ShiftEntry> weekShifts,
    required DateTime now,
    bool newestFirst = true,
  }) {
    final byDate = <String, List<ShiftEntry>>{};
    final dates = <String, DateTime>{};

    for (final shift in weekShifts) {
      final d = DateTime(
        shift.alignedClockIn.year,
        shift.alignedClockIn.month,
        shift.alignedClockIn.day,
      );
      final key = dateKey(d);
      byDate.putIfAbsent(key, () => []).add(shift);
      dates[key] = d;
    }

    final groups = byDate.entries.map((entry) {
      final shifts = entry.value
        ..sort((a, b) => a.alignedClockIn.compareTo(b.alignedClockIn));
      return DayShiftsGroup(
        date: dates[entry.key]!,
        shifts: shifts,
        totalWorked: totalWorked(shifts, now),
      );
    }).toList();

    groups.sort(
      (a, b) => newestFirst ? b.date.compareTo(a.date) : a.date.compareTo(b.date),
    );
    return groups;
  }
}
