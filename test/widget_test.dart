import 'package:clocky/app/clocky_app.dart';
import 'package:clocky/core/export/csv_exporter.dart';
import 'package:clocky/core/export/csv_importer.dart';
import 'package:clocky/data/models/app_settings.dart';
import 'package:clocky/data/models/shift_entry.dart';
import 'package:clocky/data/models/week_goal_override.dart';
import 'package:clocky/data/repositories/clocky_repository.dart';
import 'package:clocky/data/repositories/settings_repository.dart';
import 'package:clocky/features/settings/import_csv_sheet.dart';
import 'package:clocky/state/clocky_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Clock In/Out aligns to 0.1h, updates remaining hours, and supports overrides & pickers',
      (WidgetTester tester) async {
    var fakeNow = DateTime(2026, 12, 22, 8, 4, 10); // rounds to 8:06 AM
    final controller = ClockyController(
      repository: InMemoryClockyRepository(),
      settingsRepository: InMemorySettingsRepository(),
      nowProvider: () => fakeNow,
      enableLiveTicker: false,
    );
    await controller.load();

    await tester.pumpWidget(ClockyApp(controller: controller));
    await tester.pumpAndSettle();

    // Overview shows quotas and 40h remaining
    expect(find.text('Daily Quota'), findsOneWidget);
    expect(find.text('Weekly Quota'), findsOneWidget);
    expect(find.text('40h 00m'), findsOneWidget);

    // Clock In at 8:04 AM -> aligns to 8:06 AM
    await tester.tap(find.byKey(const Key('clock_action_button')));
    await tester.pumpAndSettle();

    expect(controller.isClockedIn, isTrue);
    expect(controller.activeShift!.alignedClockIn, DateTime(2026, 12, 22, 8, 6));
    expect(find.text('Clock Out'), findsOneWidget);

    // Advance time to 12:02 PM -> aligns to 12:00 PM (3h 54m worked)
    fakeNow = DateTime(2026, 12, 22, 12, 2, 0);
    await tester.tap(find.byKey(const Key('clock_action_button')));
    await tester.pumpAndSettle();

    expect(controller.isClockedIn, isFalse);
    expect(find.text('36h 06m'), findsOneWidget); // 40h - 3h 54m

    // Open Time Cards tab and verify shift appears with raw & aligned timestamps
    await tester.tap(find.text('Time Cards'));
    await tester.pumpAndSettle();

    expect(find.textContaining('8:06 AM'), findsWidgets);
    expect(find.textContaining('Actual 8:04 AM'), findsOneWidget);

    // Tap shift to edit: Auto-Align switch starts ON (true), turning it OFF enables Manual Exact
    await tester.tap(find.textContaining('8:06 AM').first);
    await tester.pumpAndSettle();

    final autoAlignSwitch = tester.widget<Switch>(
      find.byKey(const Key('shift_override_switch')),
    );
    expect(autoAlignSwitch.value, isTrue);

    await tester.tap(find.byKey(const Key('shift_override_switch')));
    await tester.pumpAndSettle();
    expect(find.text('Manual Mode: Exact Times'), findsOneWidget);

    await tester.tap(find.text('Save Changes'));
    await tester.pumpAndSettle();

    expect(find.text('EXACT'), findsOneWidget);

    // Open Settings tab, switch to Typed Entry, and open picker preview
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Typed'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Preview'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('typed_hour_field')), findsOneWidget);
    expect(find.byKey(const Key('typed_minute_field')), findsOneWidget);
  });

  testWidgets('24-hour system format & horizontal tab swiping work seamlessly',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 860);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final now = DateTime(2026, 12, 22, 15, 30);
    final controller = ClockyController(
      repository: InMemoryClockyRepository(),
      settingsRepository: InMemorySettingsRepository(),
      nowProvider: () => now,
      enableLiveTicker: false,
    );
    await controller.load();

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(400, 860),
          alwaysUse24HourFormat: true,
        ),
        child: ClockyApp(controller: controller),
      ),
    );
    await tester.pumpAndSettle();

    // 24-hour clock displayed on hero card (no AM/PM)
    expect(find.text('15:30'), findsOneWidget);
    expect(find.text('3:30 PM'), findsNothing);

    // Horizontal swipe left from Overview -> Time Cards
    await tester.fling(find.byType(PageView), const Offset(-320, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('add_shift_fab')), findsOneWidget);

    // Horizontal swipe left again -> Settings
    await tester.fling(find.byType(PageView), const Offset(-320, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('Time Entry Method'), findsOneWidget);

    // Preview Typed picker in 24h mode -> shows 00-23 hint and no AM/PM
    await tester.tap(find.text('Typed'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Preview'));
    await tester.pumpAndSettle();
    expect(
      find.text('Enter hours (00–23) and minutes (00–59)'),
      findsOneWidget,
    );
    expect(find.text('AM'), findsNothing);
    expect(find.text('PM'), findsNothing);
  });

  testWidgets('Holiday Week badge wraps cleanly without overflow on narrow phones',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final now = DateTime(2026, 12, 22, 14, 0);
    final controller = ClockyController(
      repository: InMemoryClockyRepository(),
      settingsRepository: InMemorySettingsRepository(),
      nowProvider: () => now,
      enableLiveTicker: false,
    );
    await controller.load();
    await controller.setWeekGoal(
      weekStart: DateTime(2026, 12, 21),
      targetMinutes: 24 * 60,
      label: 'Holiday Week',
    );

    await tester.pumpWidget(ClockyApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Holiday Week'), findsOneWidget);
    expect(find.text('24h 00m'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Switching from Holiday Week -> 40h Standard clears label & custom override
    await tester.tap(find.byKey(const Key('adjust_week_goal_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('40h Standard'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save 40h 00m'));
    await tester.pumpAndSettle();

    expect(find.text('Holiday Week'), findsNothing);
    expect(find.text('Custom Goal'), findsNothing);
    expect(find.text('40h 00m'), findsOneWidget);
  });

  testWidgets('CSV button opens Support Clocky with pre-selected \$2.99 and selectable tiers',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 860);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = ClockyController(
      repository: InMemoryClockyRepository(),
      settingsRepository: InMemorySettingsRepository(),
      nowProvider: () => DateTime(2026, 12, 23, 9, 0),
      enableLiveTicker: false,
    );
    await controller.load();

    await tester.pumpWidget(ClockyApp(controller: controller));
    await tester.pumpAndSettle();

    expect(controller.isSupporterUnlocked, isFalse);

    // Go to Time Cards and tap CSV -> opens Support Clocky sheet
    await tester.tap(find.text('Time Cards'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('export_csv_button')));
    await tester.pumpAndSettle();

    expect(find.text('Support Clocky'), findsOneWidget);
    expect(find.text('Support Clocky · \$2.99'), findsOneWidget);

    // Select $10.00 tier and verify primary button updates
    await tester.tap(find.byKey(const Key('tier_clocky_supporter_tier_3')));
    await tester.pumpAndSettle();
    expect(find.text('Support Clocky · \$10.00'), findsOneWidget);

    // Complete simulated purchase -> permanently unlocks CSV export & import
    await tester.tap(find.byKey(const Key('support_buy_button')));
    await tester.pumpAndSettle();
    expect(controller.isSupporterUnlocked, isTrue);
    expect(find.text('Thank You for Supporting Clocky'), findsOneWidget);
  });

  testWidgets('Import CSV Backup in Settings is gated behind Support Clocky for free users',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 860);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = ClockyController(
      repository: InMemoryClockyRepository(),
      settingsRepository: InMemorySettingsRepository(),
      nowProvider: () => DateTime(2026, 12, 23, 9, 0),
      enableLiveTicker: false,
    );
    await controller.load();

    await tester.pumpWidget(ClockyApp(controller: controller));
    await tester.pumpAndSettle();

    // Navigate to Settings and scroll down to the CSV Backup & Restore card
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    final importBtn = find.byKey(const Key('settings_import_csv_button'));
    final settingsScrollable = find.descendant(
      of: find.byType(ListView).last,
      matching: find.byType(Scrollable),
    ).first;
    await tester.scrollUntilVisible(
      importBtn,
      300,
      scrollable: settingsScrollable,
    );
    await tester.pumpAndSettle();

    await tester.tap(importBtn);
    await tester.pumpAndSettle();

    // Paywall sheet opens for non-supporters
    expect(find.byKey(const Key('support_buy_button')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('support_buy_button')),
        matching: find.text('Support Clocky · \$2.99'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('Import CSV sheet displays detected Clocky policy and applies it on confirm',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 860);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final csv = CsvExporter.generateCsv(
      shifts: [
        ShiftEntry(
          id: 's1',
          rawClockIn: DateTime(2026, 12, 22, 8, 2, 0),
          alignedClockIn: DateTime(2026, 12, 22, 8, 0),
          rawClockOut: DateTime(2026, 12, 22, 16, 4, 0),
          alignedClockOut: DateTime(2026, 12, 22, 16, 6),
        ),
      ],
      now: DateTime(2026, 12, 23, 9, 0),
      settings: const AppSettings(
        defaultWeeklyTargetMinutes: 32 * 60,
        weekStartDay: DateTime.sunday,
        defaultRoundingMinutes: 6,
      ),
      weekGoals: const [
        WeekGoalOverride(
          weekStartIso: '2026-12-20',
          targetMinutes: 24 * 60,
          label: 'Holiday Week',
        ),
      ],
    );

    final controller = ClockyController(
      repository: InMemoryClockyRepository(),
      settingsRepository: InMemorySettingsRepository(),
      nowProvider: () => DateTime(2026, 12, 23, 9, 0),
      enableLiveTicker: false,
    );
    await controller.load();

    final parsed = CsvImporter.parse(
      csv,
      currentSettings: controller.settings,
      sourceFileName: 'clocky_all_shifts.csv',
    );
    final preview = controller.previewCsvImport(parsed);

    ImportCsvConfirmation? confirmation;
    await tester.pumpWidget(
      ClockyApp(controller: controller),
    );
    await tester.pumpAndSettle();

    final navigatorContext = tester.element(find.byType(PageView));
    showImportCsvSheet(navigatorContext, preview: preview).then((res) {
      confirmation = res;
    });
    await tester.pumpAndSettle();

    expect(find.text('Import CSV Backup'), findsOneWidget);
    expect(find.text('Clocky Policy Detected'), findsOneWidget);
    expect(find.text('1 new shift ready to restore'), findsOneWidget);
    expect(find.text('1 custom week goal'), findsOneWidget);

    final policySwitch = tester.widget<Switch>(
      find.byKey(const Key('import_apply_policy_switch')),
    );
    expect(policySwitch.value, isTrue);

    await tester.tap(find.byKey(const Key('confirm_import_csv_button')));
    await tester.pumpAndSettle();

    expect(confirmation?.applyDetectedPolicy, isTrue);
    await controller.importCsvPreview(
      preview,
      applyDetectedPolicy: confirmation!.applyDetectedPolicy,
    );
    expect(controller.shifts.length, 1);
    expect(controller.settings.defaultWeeklyTargetMinutes, 32 * 60);
    expect(controller.settings.weekStartDay, DateTime.sunday);
    expect(controller.weekGoals['2026-12-20']?.label, 'Holiday Week');
  });
}
