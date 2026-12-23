import 'package:clocky/core/export/csv_exporter.dart';
import 'package:clocky/core/export/csv_importer.dart';
import 'package:clocky/core/export/csv_policy.dart';
import 'package:clocky/data/models/app_settings.dart';
import 'package:clocky/data/models/shift_entry.dart';
import 'package:clocky/data/models/week_goal_override.dart';
import 'package:clocky/data/repositories/clocky_repository.dart';
import 'package:clocky/data/repositories/settings_repository.dart';
import 'package:clocky/state/clocky_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CSV Policy Coding & Round-Trip Import', () {
    test('round-trips shifts, overnight shifts, midnight rollover, settings, and week goals', () async {
      const originalSettings = AppSettings(
        defaultWeeklyTargetMinutes: 36 * 60,
        weekStartDay: DateTime.sunday,
        dailyGoalMode: DailyGoalMode.autoPaced,
        fixedDailyTargetMinutes: 9 * 60,
        workdays: [
          DateTime.monday,
          DateTime.tuesday,
          DateTime.wednesday,
          DateTime.thursday,
        ],
        defaultRoundingMinutes: 15,
        showRawTimestamps: false,
        timeInputMethod: TimeInputMethod.typed,
        themePreference: AppThemePreference.light,
        ongoingNotificationEnabled: false,
        notifShowElapsed: false,
        notifShowDailyRemaining: true,
        notifShowWeeklyRemaining: false,
      );

      final originalGoals = [
        const WeekGoalOverride(
          weekStartIso: '2026-12-20',
          targetMinutes: 24 * 60,
          label: 'Christmas, PTO',
        ),
        const WeekGoalOverride(
          weekStartIso: '2026-12-27',
          targetMinutes: 32 * 60,
          label: "New Year's",
        ),
      ];

      final originalShifts = [
        // Normal shift with quoted note and manual override
        ShiftEntry(
          id: 's1',
          rawClockIn: DateTime(2026, 12, 21, 8, 4, 15),
          alignedClockIn: DateTime(2026, 12, 21, 8, 0),
          clockInOverridden: false,
          rawClockOut: DateTime(2026, 12, 21, 16, 11, 20),
          alignedClockOut: DateTime(2026, 12, 21, 16, 15),
          clockOutOverridden: true,
          note: 'Client "Alpha", phase 1',
        ),
        // Overnight shift crossing midnight
        ShiftEntry(
          id: 's2',
          rawClockIn: DateTime(2026, 12, 21, 22, 2, 10),
          alignedClockIn: DateTime(2026, 12, 21, 22, 0),
          clockInOverridden: false,
          rawClockOut: DateTime(2026, 12, 22, 6, 4, 5),
          alignedClockOut: DateTime(2026, 12, 22, 6, 0),
          clockOutOverridden: false,
          note: 'Night deploy',
        ),
        // Midnight rounding rollover: raw 23:58:00 -> aligned 00:00 next day
        ShiftEntry(
          id: 's3',
          rawClockIn: DateTime(2026, 12, 22, 23, 58, 0),
          alignedClockIn: DateTime(2026, 12, 23, 0, 0),
          clockInOverridden: false,
          rawClockOut: DateTime(2026, 12, 23, 4, 2, 0),
          alignedClockOut: DateTime(2026, 12, 23, 4, 0),
          clockOutOverridden: false,
        ),
      ];

      final csv = CsvExporter.generateCsv(
        shifts: originalShifts,
        now: DateTime(2026, 12, 23, 10, 0),
        targetDuration: const Duration(hours: 36),
        periodLabel: 'All Time',
        settings: originalSettings,
        weekGoals: originalGoals,
      );

      expect(csv, contains(CsvPolicyCodec.markerV1));

      // Import onto a fresh device with completely default settings
      final parsed = CsvImporter.parse(
        csv,
        currentSettings: const AppSettings(),
        sourceFileName: 'clocky_all_shifts.csv',
      );

      expect(parsed.policySource, PolicyDetectionSource.embedded);
      expect(parsed.skippedRows, 0);
      expect(parsed.shifts.length, 3);

      // Verify shift 1
      expect(parsed.shifts[0].rawClockIn, DateTime(2026, 12, 21, 8, 4, 15));
      expect(parsed.shifts[0].alignedClockIn, DateTime(2026, 12, 21, 8, 0));
      expect(parsed.shifts[0].rawClockOut, DateTime(2026, 12, 21, 16, 11, 20));
      expect(parsed.shifts[0].alignedClockOut, DateTime(2026, 12, 21, 16, 15));
      expect(parsed.shifts[0].clockInOverridden, isFalse);
      expect(parsed.shifts[0].clockOutOverridden, isTrue);
      expect(parsed.shifts[0].note, 'Client "Alpha", phase 1');

      // Verify overnight shift rolled to next day
      expect(parsed.shifts[1].alignedClockIn, DateTime(2026, 12, 21, 22, 0));
      expect(parsed.shifts[1].alignedClockOut, DateTime(2026, 12, 22, 6, 0));
      expect(parsed.shifts[1].rawClockOut, DateTime(2026, 12, 22, 6, 4, 5));

      // Verify midnight rounding rollover preserved previous day for rawClockIn
      expect(parsed.shifts[2].alignedClockIn, DateTime(2026, 12, 23, 0, 0));
      expect(parsed.shifts[2].rawClockIn, DateTime(2026, 12, 22, 23, 58, 0));

      // Apply to a fresh controller and verify all settings + week goals restored
      final controller = ClockyController(
        repository: InMemoryClockyRepository(),
        settingsRepository: InMemorySettingsRepository(),
        nowProvider: () => DateTime(2026, 12, 23, 12, 0),
        enableLiveTicker: false,
      );
      await controller.load();

      final preview = controller.previewCsvImport(parsed);
      expect(preview.newShifts.length, 3);
      expect(preview.duplicateCount, 0);

      final summary = await controller.importCsvPreview(
        preview,
        applyDetectedPolicy: true,
      );
      expect(summary.importedShifts, 3);
      expect(summary.appliedSettings, isTrue);
      expect(summary.importedWeekGoals, 2);

      expect(controller.settings.defaultWeeklyTargetMinutes, 36 * 60);
      expect(controller.settings.weekStartDay, DateTime.sunday);
      expect(controller.settings.dailyGoalMode, DailyGoalMode.autoPaced);
      expect(controller.settings.fixedDailyTargetMinutes, 9 * 60);
      expect(controller.settings.workdays, [1, 2, 3, 4]);
      expect(controller.settings.defaultRoundingMinutes, 15);
      expect(controller.settings.showRawTimestamps, isFalse);
      expect(controller.settings.timeInputMethod, TimeInputMethod.typed);
      expect(controller.settings.themePreference, AppThemePreference.light);
      expect(controller.settings.ongoingNotificationEnabled, isFalse);
      expect(controller.weekGoals['2026-12-20']?.targetMinutes, 24 * 60);
      expect(controller.weekGoals['2026-12-20']?.label, 'Christmas, PTO');
      expect(controller.weekGoals['2026-12-27']?.label, "New Year's");

      // Re-importing the exact same CSV deduplicates every shift
      final secondPreview = controller.previewCsvImport(parsed);
      expect(secondPreview.newShifts, isEmpty);
      expect(secondPreview.duplicateCount, 3);
    });

    test('heuristically infers rounding increment and weekly target from legacy CSV without policy tag', () {
      const legacyCsv = '''
Date,Raw Clock In,Aligned Clock In,In Overridden,Raw Clock Out,Aligned Clock Out,Out Overridden,Duration (H:M),Decimal Hours,Note
2026-12-21,08:04:12,08:06,No,16:02:05,16:00,No,7h 54m,7.90,Monday
2026-12-22,08:09:40,08:12,No,16:14:20,16:12,No,8h 00m,8.00,Tuesday

Week of Dec 21,,,,,,,15h 54m,15.90,Target: 32h 00m
''';

      final parsed = CsvImporter.parse(
        legacyCsv,
        currentSettings: const AppSettings(
          defaultRoundingMinutes: 15,
          defaultWeeklyTargetMinutes: 40 * 60,
        ),
      );

      expect(parsed.shifts.length, 2);
      expect(parsed.policySource, PolicyDetectionSource.inferred);
      expect(parsed.detectedSettings?.defaultRoundingMinutes, 6);
      expect(parsed.detectedSettings?.defaultWeeklyTargetMinutes, 32 * 60);
    });

    test('skips conflicting active shift if user is already clocked in', () async {
      final controller = ClockyController(
        repository: InMemoryClockyRepository(),
        settingsRepository: InMemorySettingsRepository(),
        nowProvider: () => DateTime(2026, 12, 23, 9, 0),
        enableLiveTicker: false,
      );
      await controller.load();
      await controller.clockIn();

      const csvWithActive = '''
Date,Actual Clock In,Adjusted Clock In,In Overridden,Actual Clock Out,Adjusted Clock Out,Out Overridden,Duration (H:M),Decimal Hours,Note
2026-12-22,08:00:00,08:00,No,16:00:00,16:00,No,8h 00m,8.00,Done
2026-12-23,07:30:00,07:30,No,Active,Active,No,1h 30m,1.50,Still running
''';

      final parsed = CsvImporter.parse(csvWithActive);
      final preview = controller.previewCsvImport(parsed);

      expect(preview.newShifts.length, 1);
      expect(preview.conflictingActiveCount, 1);
    });
  });
}
