import 'dart:convert';
import 'dart:math' as math;

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/theme/bento_widgets.dart';
import '../../app/theme/clocky_theme.dart';
import '../../core/export/csv_exporter.dart';
import '../../core/export/csv_importer.dart';
import '../../core/time/rounding_engine.dart';
import '../../core/time/week_calculator.dart';
import '../../data/models/app_settings.dart';
import '../../state/clocky_controller.dart';
import '../supporter/support_clocky_sheet.dart';
import '../time_pickers/clocky_time_picker.dart';
import 'import_csv_sheet.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, this.safeTopInset = 0});

  final double safeTopInset;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _selectedTierId = 'clocky_supporter_tier_1';

  Future<void> _exportAllCsv(
    BuildContext context,
    ClockyController controller,
  ) async {
    if (!controller.isSupporterUnlocked) {
      await showSupportClockySheet(context, fromCsvExport: true);
      return;
    }
    try {
      await CsvExporter.exportAndShare(
        shifts: controller.shifts,
        now: controller.now,
        fileName: 'clocky_all_shifts.csv',
        periodLabel: 'All Time',
        settings: controller.settings,
        weekGoals: controller.weekGoals.values.toList(),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Export failed: $e')),
      );
    }
  }

  Future<void> _exportCurrentWeekCsv(
    BuildContext context,
    ClockyController controller,
  ) async {
    if (!controller.isSupporterUnlocked) {
      await showSupportClockySheet(context, fromCsvExport: true);
      return;
    }
    final metrics = controller.currentMetrics;
    final weekShifts = controller.shiftsForWeek(metrics.weekStart);
    final key = WeekCalculator.dateKey(metrics.weekStart);
    final override = controller.weekGoalFor(metrics.weekStart);
    try {
      await CsvExporter.exportAndShare(
        shifts: weekShifts,
        now: controller.now,
        fileName: 'clocky_week_$key.csv',
        targetDuration: metrics.weeklyTarget,
        periodLabel: 'Week of $key',
        settings: controller.settings,
        weekGoals: [?override],
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Export failed: $e')),
      );
    }
  }

  Future<void> _importCsv(
    BuildContext context,
    ClockyController controller,
  ) async {
    if (!controller.isSupporterUnlocked) {
      await showSupportClockySheet(context, fromCsvExport: true);
      return;
    }
    try {
      final picked = await FilePicker.pickFile(
        dialogTitle: 'Select Clocky CSV Backup',
        type: FileType.any,
      );
      if (picked == null) return;

      final bytes = await picked.readAsBytes();
      final content = utf8.decode(bytes, allowMalformed: true);
      final parsed = CsvImporter.parse(
        content,
        currentSettings: controller.settings,
        sourceFileName: picked.name,
      );
      final preview = controller.previewCsvImport(parsed);

      if (!context.mounted) return;
      final confirm = await showImportCsvSheet(context, preview: preview);
      if (confirm == null) return;

      final summary = await controller.importCsvPreview(
        preview,
        applyDetectedPolicy: confirm.applyDetectedPolicy,
      );

      if (!context.mounted) return;
      final parts = <String>[];
      if (summary.importedShifts > 0) {
        parts.add(
          summary.importedShifts == 1
              ? 'Restored 1 shift'
              : 'Restored ${summary.importedShifts} shifts',
        );
      }
      if (summary.appliedSettings) {
        parts.add('applied detected settings');
      }
      if (summary.importedWeekGoals > 0) {
        parts.add(
          summary.importedWeekGoals == 1
              ? '1 custom week goal'
              : '${summary.importedWeekGoals} custom week goals',
        );
      }
      final msg = parts.isEmpty
          ? 'No new changes were imported.'
          : '${parts.join(' · ')}.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } on FormatException catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Import failed: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<ClockyController>();
    final settings = controller.settings;
    final p = ClockyPalette.of(context);
    final use24Hour = MediaQuery.alwaysUse24HourFormatOf(context);

    final topInset = math.max(
      widget.safeTopInset,
      math.max(
        MediaQuery.paddingOf(context).top,
        MediaQuery.viewPaddingOf(context).top,
      ),
    );
    final tiers = controller.supporterTiers;
    final selectedTier = tiers.firstWhere(
      (t) => t.productId == _selectedTierId,
      orElse: () => tiers.first,
    );

    return ListView(
      primary: false,
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(18, topInset + 16, 18, 118),
      children: [
                Text(
                  'Settings',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 2),
                Text(
                  'Customize rounding, time entry, workweek, and notifications',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 16),

                // 1. Time Entry Method
                AcrylicCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.access_time_rounded,
                              size: 18, color: p.peachAccent),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Time Entry Method',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              showClockyTimePicker(
                                context: context,
                                initialTime: TimeOfDay.now(),
                                initialMethod: settings.timeInputMethod,
                                title: 'Preview Time Picker',
                                previewRoundingMinutes:
                                    settings.defaultRoundingMinutes,
                              );
                            },
                            child: Text(
                              'Preview',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: p.peachAccent,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: TimeInputMethod.values.map((m) {
                          final selected = settings.timeInputMethod == m;
                          return Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 3),
                              child: GestureDetector(
                                onTap: () => controller.updateSettings(
                                  settings.copyWith(timeInputMethod: m),
                                ),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 160),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 10),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? p.peachAccent
                                        : p.ringTrack,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Column(
                                    children: [
                                      Icon(
                                        switch (m) {
                                          TimeInputMethod.wheel =>
                                            Icons.view_day_rounded,
                                          TimeInputMethod.clock =>
                                            Icons.schedule_rounded,
                                          TimeInputMethod.typed =>
                                            Icons.keyboard_rounded,
                                        },
                                        size: 18,
                                        color: selected
                                            ? p.peachAccentInk
                                            : p.inkPrimary,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        m.shortLabel,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: selected
                                              ? p.peachAccentInk
                                              : p.inkPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // 2. Rounding & Timestamps
                AcrylicCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.auto_fix_high_rounded,
                              size: 18, color: p.peachAccent),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Punch Adjustment & Rounding',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Standard nearest-increment rounding. You can still override any shift to exact time.',
                        style: TextStyle(fontSize: 12, color: p.inkSecondary),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: AppSettings.supportedRoundingIncrements
                            .map((inc) {
                          final selected =
                              settings.defaultRoundingMinutes == inc;
                          return GestureDetector(
                            onTap: () => controller.updateSettings(
                              settings.copyWith(defaultRoundingMinutes: inc),
                            ),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: selected ? p.peachAccent : p.ringTrack,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                RoundingEngine.incrementLabel(inc),
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: selected
                                      ? p.peachAccentInk
                                      : p.inkPrimary,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 10),
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'Show actual punch timestamps',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: p.inkPrimary,
                          ),
                        ),
                        subtitle: Text(
                          'Display actual clock-in/out times alongside adjusted times',
                          style: TextStyle(fontSize: 12, color: p.inkSecondary),
                        ),
                        value: settings.showRawTimestamps,
                        onChanged: (v) => controller.updateSettings(
                          settings.copyWith(showRawTimestamps: v),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // 3. Workweek & Quotas
                AcrylicCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.calendar_view_week_rounded,
                              size: 18, color: p.peachAccent),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Workweek & Quotas',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Week Starts On',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: p.inkSecondary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: List.generate(7, (idx) {
                          final day = idx + 1; // 1=Mon .. 7=Sun
                          final selected = settings.weekStartDay == day;
                          return GestureDetector(
                            onTap: () => controller.updateSettings(
                              settings.copyWith(weekStartDay: day),
                            ),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: selected ? p.peachAccent : p.ringTrack,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                RoundingEngine.weekdayShort(day),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: selected
                                      ? p.peachAccentInk
                                      : p.inkPrimary,
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: 16),

                      // Default Weekly Goal stepper
                      _HoursStepperRow(
                        title: 'Default Weekly Goal',
                        subtitle: 'Can be overridden per week for holidays',
                        minutes: settings.defaultWeeklyTargetMinutes,
                        stepMinutes: 60,
                        minMinutes: 60,
                        maxMinutes: 100 * 60,
                        onChanged: (next) => controller.updateSettings(
                          settings.copyWith(defaultWeeklyTargetMinutes: next),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Daily Goal Mode selector
                      Text(
                        'Daily Quota Mode',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: p.inkSecondary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: DailyGoalMode.values.map((mode) {
                          final selected = settings.dailyGoalMode == mode;
                          return Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 3),
                              child: GestureDetector(
                                onTap: () => controller.updateSettings(
                                  settings.copyWith(dailyGoalMode: mode),
                                ),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 150),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                    horizontal: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? p.lavenderAccent
                                        : p.ringTrack,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Text(
                                    mode == DailyGoalMode.fixed
                                        ? 'Fixed Hours'
                                        : 'Auto-Paced',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: selected
                                          ? p.peachAccentInk
                                          : p.inkPrimary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),

                      if (settings.dailyGoalMode == DailyGoalMode.fixed)
                        _HoursStepperRow(
                          title: 'Fixed Daily Target',
                          subtitle: 'Daily ring target on Overview',
                          minutes: settings.fixedDailyTargetMinutes,
                          stepMinutes: 30,
                          minMinutes: 60,
                          maxMinutes: 24 * 60,
                          onChanged: (next) => controller.updateSettings(
                            settings.copyWith(fixedDailyTargetMinutes: next),
                          ),
                        )
                      else ...[
                        Text(
                          'Scheduled Workdays (for Auto-Pacing)',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: p.inkSecondary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: List.generate(7, (idx) {
                            final day = idx + 1;
                            final active = settings.workdays.contains(day);
                            return GestureDetector(
                              onTap: () {
                                final next = List<int>.from(settings.workdays);
                                if (active && next.length > 1) {
                                  next.remove(day);
                                } else if (!active) {
                                  next.add(day);
                                  next.sort();
                                }
                                controller.updateSettings(
                                  settings.copyWith(workdays: next),
                                );
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 140),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 11,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: active ? p.peachAccent : p.ringTrack,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  RoundingEngine.weekdayShort(day),
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: active
                                        ? p.peachAccentInk
                                        : p.inkSecondary,
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // 4. Ongoing Notification Shade
                AcrylicCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.notifications_active_rounded,
                              size: 18, color: p.peachAccent),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Clocked-In Notification Shade',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'Show persistent notification while clocked in',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: p.inkPrimary,
                          ),
                        ),
                        value: settings.ongoingNotificationEnabled,
                        onChanged: (v) => controller.updateSettings(
                          settings.copyWith(ongoingNotificationEnabled: v),
                        ),
                      ),
                      if (settings.ongoingNotificationEnabled) ...[
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          activeColor: p.peachAccent,
                          checkColor: p.peachAccentInk,
                          title: Text(
                            'Show current shift elapsed time',
                            style: TextStyle(color: p.inkPrimary, fontSize: 13),
                          ),
                          value: settings.notifShowElapsed,
                          onChanged: (v) => controller.updateSettings(
                            settings.copyWith(notifShowElapsed: v ?? true),
                          ),
                        ),
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          activeColor: p.peachAccent,
                          checkColor: p.peachAccentInk,
                          title: Text(
                            'Show time left toward daily goal',
                            style: TextStyle(color: p.inkPrimary, fontSize: 13),
                          ),
                          value: settings.notifShowDailyRemaining,
                          onChanged: (v) => controller.updateSettings(
                            settings.copyWith(
                              notifShowDailyRemaining: v ?? true,
                            ),
                          ),
                        ),
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          activeColor: p.peachAccent,
                          checkColor: p.peachAccentInk,
                          title: Text(
                            'Show time left toward weekly goal',
                            style: TextStyle(color: p.inkPrimary, fontSize: 13),
                          ),
                          value: settings.notifShowWeeklyRemaining,
                          onChanged: (v) => controller.updateSettings(
                            settings.copyWith(
                              notifShowWeeklyRemaining: v ?? true,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: p.ringTrack,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'SHADE PREVIEW',
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.9,
                                  color: p.inkSecondary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Clocked In · Since ${RoundingEngine.formatHourMinute(8, 6, use24Hour: use24Hour)}',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: p.inkPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _buildPreviewBody(settings),
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: p.inkSecondary,
                                  fontFeatures: ClockyTheme.tabularFeatures,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // 5. Theme / Appearance
                AcrylicCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.palette_rounded,
                              size: 18, color: p.peachAccent),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Appearance',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: AppThemePreference.values.map((pref) {
                          final selected = settings.themePreference == pref;
                          return Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 3),
                              child: GestureDetector(
                                onTap: () => controller.updateSettings(
                                  settings.copyWith(themePreference: pref),
                                ),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 160),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                    horizontal: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? p.peachAccent
                                        : p.ringTrack,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Text(
                                    switch (pref) {
                                      AppThemePreference.dark => 'Twilight',
                                      AppThemePreference.light => 'Morning',
                                      AppThemePreference.system => 'System',
                                    },
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: selected
                                          ? p.peachAccentInk
                                          : p.inkPrimary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // 6. Support Clocky (Optional Lifetime Goodwill Unlock)
                AcrylicCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.favorite_rounded,
                            size: 18,
                            color: p.accentStrong,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              controller.isSupporterUnlocked
                                  ? 'Clocky Supporter'
                                  : 'Support Clocky',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          if (controller.isSupporterUnlocked)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: p.peachAccent.withValues(alpha: 0.24),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                'Unlocked ✓',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: p.accentStrong,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        controller.isSupporterUnlocked
                            ? 'Thank you for supporting independent, ad-free software! Lifetime CSV backup & restore are unlocked.'
                            : 'Clocky is free and ad-free forever. If it helps your workday, leave a one-time goodwill tip to support development — and unlock CSV export & import as a thank-you.',
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.38,
                          color: p.inkSecondary,
                        ),
                      ),
                      if (!controller.isSupporterUnlocked) ...[
                        const SizedBox(height: 14),
                        SupporterTierGrid(
                          tiers: tiers,
                          selectedProductId: _selectedTierId,
                          onSelect: (id) =>
                              setState(() => _selectedTierId = id),
                        ),
                        const SizedBox(height: 14),
                        BorderlessPillButton(
                          key: const Key('settings_support_buy_button'),
                          label: controller.isPurchasePending
                              ? 'Processing...'
                              : 'Support Clocky · ${selectedTier.displayPrice}',
                          icon: Icons.favorite_rounded,
                          expanded: true,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          onPressed: controller.isPurchasePending
                              ? null
                              : () => controller
                                  .buySupporterTier(selectedTier.productId),
                        ),
                        const SizedBox(height: 4),
                        Center(
                          child: TextButton(
                            onPressed: controller.isPurchasePending
                                ? null
                                : () => controller.restoreSupporterPurchases(),
                            child: Text(
                              'Restore Previous Purchase',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: p.accentStrong,
                              ),
                            ),
                          ),
                        ),
                      ],
                      if (controller.supporterStatusMessage != null) ...[
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: p.ringTrack,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            controller.supporterStatusMessage!,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: p.inkPrimary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // 7. CSV Backup & Restore (Export & Import with Policy Carry-Over)
                HighlightBentoCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.table_chart_rounded,
                              size: 18, color: p.highlightCardInk),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'CSV Backup & Restore',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: p.highlightCardInk,
                              ),
                            ),
                          ),
                          if (!controller.isSupporterUnlocked)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color:
                                    p.highlightCardInk.withValues(alpha: 0.10),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                'Supporter',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: p.highlightCardInk,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        controller.isSupporterUnlocked
                            ? 'Exports include timestamps, durations, and an embedded settings policy so importing on a new device restores your setup automatically.'
                            : 'Export time cards or restore clocking history & settings on a new device — included with any one-time Support Clocky unlock.',
                        style: TextStyle(
                          fontSize: 12,
                          color: p.highlightCardMuted,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: BorderlessPillButton(
                              label: 'This Week',
                              icon: controller.isSupporterUnlocked
                                  ? Icons.ios_share_rounded
                                  : Icons.favorite_outline_rounded,
                              backgroundColor: p.peachAccent,
                              foregroundColor: p.peachAccentInk,
                              expanded: true,
                              onPressed: () =>
                                  _exportCurrentWeekCsv(context, controller),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: BorderlessPillButton(
                              label: 'All History',
                              icon: controller.isSupporterUnlocked
                                  ? Icons.download_rounded
                                  : Icons.favorite_outline_rounded,
                              backgroundColor:
                                  p.highlightCardInk.withValues(alpha: 0.10),
                              foregroundColor: p.highlightCardInk,
                              expanded: true,
                              onPressed: (controller.isSupporterUnlocked &&
                                      controller.shifts.isEmpty)
                                  ? null
                                  : () => _exportAllCsv(context, controller),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      BorderlessPillButton(
                        key: const Key('settings_import_csv_button'),
                        label: 'Import CSV Backup',
                        icon: controller.isSupporterUnlocked
                            ? Icons.upload_file_rounded
                            : Icons.favorite_outline_rounded,
                        backgroundColor:
                            p.highlightCardInk.withValues(alpha: 0.10),
                        foregroundColor: p.highlightCardInk,
                        expanded: true,
                        onPressed: () => _importCsv(context, controller),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),

                // 7. Minimal About Footer
                Center(
                  child: Column(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.asset(
                          'assets/icon/clocky_icon.png',
                          width: 44,
                          height: 44,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Clocky v1.0.0',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: p.inkPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '100% local · Ad-free · No subscriptions',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: p.inkSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
      ],
    );
  }

  String _buildPreviewBody(AppSettings s) {
    final parts = <String>[];
    if (s.notifShowElapsed) parts.add('Shift 3h 24m');
    if (s.notifShowDailyRemaining) parts.add('4h 36m left today');
    if (s.notifShowWeeklyRemaining) parts.add('12h 18m left this week');
    if (parts.isEmpty) return 'Tracking work hours';
    return parts.join('  •  ');
  }
}

class _HoursStepperRow extends StatelessWidget {
  const _HoursStepperRow({
    required this.title,
    required this.subtitle,
    required this.minutes,
    required this.stepMinutes,
    required this.minMinutes,
    required this.maxMinutes,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final int minutes;
  final int stepMinutes;
  final int minMinutes;
  final int maxMinutes;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = ClockyPalette.of(context);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: p.inkPrimary,
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(fontSize: 11.5, color: p.inkSecondary),
              ),
            ],
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: p.ringTrack,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                padding: EdgeInsets.zero,
                onPressed: () {
                  final next = (minutes - stepMinutes).clamp(
                    minMinutes,
                    maxMinutes,
                  );
                  onChanged(next);
                },
                icon: Icon(Icons.remove_rounded, size: 18, color: p.peachAccent),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  RoundingEngine.formatHm(Duration(minutes: minutes)),
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: p.inkPrimary,
                    fontFeatures: ClockyTheme.tabularFeatures,
                  ),
                ),
              ),
              IconButton(
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                padding: EdgeInsets.zero,
                onPressed: () {
                  final next = (minutes + stepMinutes).clamp(
                    minMinutes,
                    maxMinutes,
                  );
                  onChanged(next);
                },
                icon: Icon(Icons.add_rounded, size: 18, color: p.peachAccent),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
