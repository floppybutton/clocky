import 'package:clocky/core/export/csv_exporter.dart';
import 'package:clocky/core/time/rounding_engine.dart';
import 'package:clocky/core/time/week_calculator.dart';
import 'package:clocky/data/models/app_settings.dart';
import 'package:clocky/data/models/shift_entry.dart';
import 'package:clocky/data/models/week_goal_override.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('RoundingEngine (0.1h / 6-minute standard rounding)', () {
    test('rounds down below midpoint and up at/above midpoint', () {
      expect(
        RoundingEngine.align(DateTime(2026, 12, 22, 8, 0, 0), 6),
        DateTime(2026, 12, 22, 8, 0),
      );
      expect(
        RoundingEngine.align(DateTime(2026, 12, 22, 8, 2, 59), 6),
        DateTime(2026, 12, 22, 8, 0),
      );
      expect(
        RoundingEngine.align(DateTime(2026, 12, 22, 8, 3, 0), 6),
        DateTime(2026, 12, 22, 8, 6),
      );
      expect(
        RoundingEngine.align(DateTime(2026, 12, 22, 8, 5, 59), 6),
        DateTime(2026, 12, 22, 8, 6),
      );
      expect(
        RoundingEngine.align(DateTime(2026, 12, 22, 8, 57, 0), 6),
        DateTime(2026, 12, 22, 9, 0),
      );
    });

    test('handles midnight rollover cleanly', () {
      expect(
        RoundingEngine.align(DateTime(2026, 12, 22, 23, 58, 0), 6),
        DateTime(2026, 12, 23, 0, 0),
      );
    });

    test('exact mode (0 min) preserves exact minute without rounding', () {
      expect(
        RoundingEngine.align(DateTime(2026, 12, 22, 8, 4, 42), 0),
        DateTime(2026, 12, 22, 8, 4),
      );
    });

    test('15-minute rounding works accurately', () {
      expect(
        RoundingEngine.align(DateTime(2026, 12, 22, 8, 7, 29), 15),
        DateTime(2026, 12, 22, 8, 0),
      );
      expect(
        RoundingEngine.align(DateTime(2026, 12, 22, 8, 7, 30), 15),
        DateTime(2026, 12, 22, 8, 15),
      );
    });
  });

  group('WeekCalculator', () {
    test('aligns workweek start to Monday by default and supports Sunday', () {
      // 2026-12-22 is a Tuesday
      final tuesday = DateTime(2026, 12, 22, 13, 15);
      expect(
        WeekCalculator.weekStartFor(tuesday, DateTime.monday),
        DateTime(2026, 12, 21),
      );
      expect(
        WeekCalculator.weekStartFor(tuesday, DateTime.sunday),
        DateTime(2026, 12, 20),
      );
    });

    test('computes weekly remaining with holiday week override', () {
      final mondayShift = ShiftEntry(
        id: 's1',
        rawClockIn: DateTime(2026, 12, 21, 8, 2),
        alignedClockIn: DateTime(2026, 12, 21, 8, 0),
        rawClockOut: DateTime(2026, 12, 21, 16, 4),
        alignedClockOut: DateTime(2026, 12, 21, 16, 6),
      ); // 8h 06m
      final tuesdayShift = ShiftEntry(
        id: 's2',
        rawClockIn: DateTime(2026, 12, 22, 8, 0),
        alignedClockIn: DateTime(2026, 12, 22, 8, 0),
        rawClockOut: DateTime(2026, 12, 22, 12, 0),
        alignedClockOut: DateTime(2026, 12, 22, 12, 0),
      ); // 4h 00m

      final metrics = WeekCalculator.computeMetrics(
        allShifts: [mondayShift, tuesdayShift],
        settings: const AppSettings(),
        now: DateTime(2026, 12, 22, 13, 0),
        weekOverride: const WeekGoalOverride(
          weekStartIso: '2026-12-21',
          targetMinutes: 32 * 60, // Holiday week
          label: 'Christmas Week',
        ),
      );

      expect(metrics.dailyWorked, const Duration(hours: 4));
      expect(metrics.weeklyWorked, const Duration(hours: 12, minutes: 6));
      expect(metrics.weeklyTarget, const Duration(hours: 32));
      expect(metrics.weeklyRemaining, const Duration(hours: 19, minutes: 54));
      expect(metrics.hasCustomWeekGoal, isTrue);
    });

    test('auto-paced daily quota splits remaining weekly hours across remaining workdays', () {
      // Worked 10h on Monday; 30h remaining across Tue-Fri (4 workdays) = 7h 30m/day
      final mondayShift = ShiftEntry(
        id: 's1',
        rawClockIn: DateTime(2026, 12, 21, 7, 0),
        alignedClockIn: DateTime(2026, 12, 21, 7, 0),
        rawClockOut: DateTime(2026, 12, 21, 17, 0),
        alignedClockOut: DateTime(2026, 12, 21, 17, 0),
      );

      final metrics = WeekCalculator.computeMetrics(
        allShifts: [mondayShift],
        settings: const AppSettings(dailyGoalMode: DailyGoalMode.autoPaced),
        now: DateTime(2026, 12, 22, 8, 0), // Tuesday
      );

      expect(metrics.dailyTarget, const Duration(hours: 7, minutes: 30));
    });

    test('worked + remaining equals target exactly even mid-minute while clocked in', () {
      // Completed 8h Monday + completed 8h Tuesday + active shift running for 10m 32s
      final shifts = [
        ShiftEntry(
          id: 's1',
          rawClockIn: DateTime(2026, 12, 21, 8, 0),
          alignedClockIn: DateTime(2026, 12, 21, 8, 0),
          rawClockOut: DateTime(2026, 12, 21, 16, 0),
          alignedClockOut: DateTime(2026, 12, 21, 16, 0),
        ),
        ShiftEntry(
          id: 's2',
          rawClockIn: DateTime(2026, 12, 22, 8, 0),
          alignedClockIn: DateTime(2026, 12, 22, 8, 0),
          rawClockOut: DateTime(2026, 12, 22, 16, 0),
          alignedClockOut: DateTime(2026, 12, 22, 16, 0),
        ),
        ShiftEntry(
          id: 's3',
          rawClockIn: DateTime(2026, 12, 22, 16, 5),
          alignedClockIn: DateTime(2026, 12, 22, 16, 6),
        ),
      ];

      final metrics = WeekCalculator.computeMetrics(
        allShifts: shifts,
        settings: const AppSettings(),
        now: DateTime(2026, 12, 22, 16, 16, 32), // 10m 32s into active shift
      );

      expect(RoundingEngine.formatHm(metrics.weeklyWorked), '16h 10m');
      expect(RoundingEngine.formatHm(metrics.weeklyRemaining), '23h 50m');
      expect(
        metrics.weeklyWorked.inMinutes + metrics.weeklyRemaining.inMinutes,
        metrics.weeklyTarget.inMinutes,
      );
    });
  });

  group('CsvExporter', () {
    test('exports raw, aligned, override flags, decimal hours, and escapes notes', () {
      final shift = ShiftEntry(
        id: 's1',
        rawClockIn: DateTime(2026, 12, 22, 8, 4, 15),
        alignedClockIn: DateTime(2026, 12, 22, 8, 6),
        clockInOverridden: false,
        rawClockOut: DateTime(2026, 12, 22, 12, 1, 10),
        alignedClockOut: DateTime(2026, 12, 22, 12, 0),
        clockOutOverridden: true,
        note: 'Client "Alpha", phase 1',
      );

      final csv = CsvExporter.generateCsv(
        shifts: [shift],
        now: DateTime(2026, 12, 22, 13, 0),
        targetDuration: const Duration(hours: 40),
        periodLabel: 'Week of Dec 21',
      );

      expect(
        csv,
        contains('Date,Actual Clock In,Adjusted Clock In,In Overridden'),
      );
      expect(
        csv,
        contains(
          '2026-12-22,08:04:15,08:06,No,12:01:10,12:00,Yes,3h 54m,3.90,"Client ""Alpha"", phase 1"',
        ),
      );
      expect(csv, contains('Week of Dec 21,,,,,,,3h 54m,3.90,Target: 40h 00m'));
    });
  });
}
