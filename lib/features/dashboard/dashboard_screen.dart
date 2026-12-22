import 'package:material_ui/material_ui.dart';
import 'dart:math' as math;

import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../app/theme/bento_widgets.dart';
import '../../app/theme/clocky_theme.dart';
import '../../app/theme/horizon_art.dart';
import '../../core/time/rounding_engine.dart';
import '../../data/models/app_settings.dart';
import '../../data/models/shift_entry.dart';
import '../../state/clocky_controller.dart';
import '../time_cards/shift_editor_sheet.dart';
import 'week_goal_sheet.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    this.safeTopInset = 0,
    required this.onOpenTimeCards,
    required this.onOpenSettings,
  });

  final double safeTopInset;
  final VoidCallback onOpenTimeCards;
  final VoidCallback onOpenSettings;

  Future<void> _openWeekGoalSheet(
    BuildContext context,
    ClockyController controller,
  ) async {
    final metrics = controller.currentMetrics;
    final res = await showWeekGoalSheet(
      context: context,
      weekStart: metrics.weekStart,
      defaultWeeklyMinutes: controller.settings.defaultWeeklyTargetMinutes,
      currentOverride: controller.weekGoalFor(metrics.weekStart),
    );
    if (res == null) return;
    if (res.resetToDefault) {
      await controller.clearWeekGoal(metrics.weekStart);
    } else if (res.targetMinutes != null) {
      await controller.setWeekGoal(
        weekStart: metrics.weekStart,
        targetMinutes: res.targetMinutes!,
        label: res.label,
      );
    }
  }

  Future<void> _openShiftEditor(
    BuildContext context,
    ClockyController controller, {
    ShiftEntry? shift,
  }) async {
    final result = await showShiftEditorSheet(
      context: context,
      settings: controller.settings,
      existing: shift,
      defaultDate: controller.now,
    );
    if (result == null) return;
    if (result.action == ShiftEditorAction.deleted && shift != null) {
      await controller.deleteShift(shift.id);
    } else if (result.action == ShiftEditorAction.saved &&
        result.entry != null) {
      await controller.saveShift(result.entry!);
    }
  }

  void _toggleQuickTheme(ClockyController controller) {
    final current = controller.settings.themePreference;
    final next = current == AppThemePreference.dark
        ? AppThemePreference.light
        : AppThemePreference.dark;
    controller.updateSettings(
      controller.settings.copyWith(themePreference: next),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<ClockyController>();
    final p = ClockyPalette.of(context);
    final metrics = controller.currentMetrics;
    final active = controller.activeShift;
    final todayShifts = controller.todayShifts;
    final settings = controller.settings;
    final now = controller.now;

    final use24Hour = MediaQuery.alwaysUse24HourFormatOf(context);
    final weekEndDisplay = metrics.weekEndExclusive.subtract(
      const Duration(days: 1),
    );
    final weekRangeStr =
        '${DateFormat('MMM d').format(metrics.weekStart)} – ${DateFormat('MMM d').format(weekEndDisplay)}';

    final topInset = math.max(
      safeTopInset,
      math.max(
        MediaQuery.paddingOf(context).top,
        MediaQuery.viewPaddingOf(context).top,
      ),
    );

    return ListView(
      primary: false,
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(18, topInset + 16, 18, 114),
      children: [
                // Top Header
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Clocky',
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Week of $weekRangeStr',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    // Quick rounding badge
                    GestureDetector(
                      onTap: onOpenSettings,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: p.ringTrack,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.schedule_rounded,
                              size: 14,
                              color: p.peachAccent,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              RoundingEngine.shortIncrementLabel(
                                settings.defaultRoundingMinutes,
                              ),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: p.inkPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Quick theme toggle pill
                    Material(
                      color: p.ringTrack,
                      borderRadius: BorderRadius.circular(999),
                      child: InkWell(
                        onTap: () => _toggleQuickTheme(controller),
                        borderRadius: BorderRadius.circular(999),
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: Icon(
                            p.isDark
                                ? Icons.wb_sunny_rounded
                                : Icons.nights_stay_rounded,
                            size: 18,
                            color: p.peachAccent,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Hero Horizon Art Clock In / Clock Out Card
                HorizonArtBackground(
                  isDark: p.isDark,
                  isClockedIn: active != null,
                  now: now,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 11,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.28),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 8,
                                      height: 8,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: active != null
                                            ? const Color(0xFF83CFAF)
                                            : p.peachAccent,
                                      ),
                                    ),
                                    const SizedBox(width: 7),
                                    Flexible(
                                      child: Text(
                                        active != null
                                            ? 'Clocked In'
                                            : 'Off the Clock',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              DateFormat('EEE, MMM d').format(now),
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.9),
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),

                        // Center focal circle/timer readout
                        Center(
                          child: Column(
                            children: [
                              Text(
                                active != null
                                    ? RoundingEngine.formatStopwatch(
                                        active.liveElapsedAt(now),
                                      )
                                    : RoundingEngine.formatClockTime(
                                        now,
                                        use24Hour: use24Hour,
                                      ),
                                style: const TextStyle(
                                  fontSize: 38,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  letterSpacing: -1,
                                  fontFeatures: ClockyTheme.tabularFeatures,
                                  shadows: [
                                    Shadow(
                                      color: Color(0x661C1730),
                                      blurRadius: 12,
                                      offset: Offset(0, 3),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                active != null
                                    ? _activeSubtitle(
                                        active,
                                        use24Hour,
                                        settings.showRawTimestamps,
                                      )
                                    : 'Adjusts punches to ${RoundingEngine.incrementLabel(settings.defaultRoundingMinutes)}',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white.withValues(alpha: 0.88),
                                  fontFeatures: ClockyTheme.tabularFeatures,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 22),

                        // Action Buttons Row
                        Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: BorderlessPillButton(
                                key: const Key('clock_action_button'),
                                label: active != null
                                    ? 'Clock Out'
                                    : 'Clock In',
                                icon: active != null
                                    ? Icons.stop_rounded
                                    : Icons.play_arrow_rounded,
                                backgroundColor: active != null
                                    ? (p.isDark
                                        ? const Color(0xFFF2EEFA)
                                        : const Color(0xFFFAF6F2))
                                    : p.peachAccent,
                                foregroundColor: p.peachAccentInk,
                                expanded: true,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                  horizontal: 18,
                                ),
                                onPressed: () async {
                                  if (active != null) {
                                    await controller.clockOut();
                                  } else {
                                    await controller.clockIn();
                                  }
                                },
                              ),
                            ),
                            if (settings.defaultRoundingMinutes > 0) ...[
                              const SizedBox(width: 10),
                              BorderlessPillButton(
                                key: const Key('exact_punch_button'),
                                label: 'Exact',
                                backgroundColor:
                                    Colors.white.withValues(alpha: 0.22),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                  horizontal: 14,
                                ),
                                onPressed: () async {
                                  if (active != null) {
                                    await controller.clockOut(
                                      overrideExact: true,
                                    );
                                  } else {
                                    await controller.clockIn(
                                      overrideExact: true,
                                    );
                                  }
                                },
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Bento Row: Daily & Weekly Circular Quota Graphs
                Row(
                  children: [
                    // Daily Quota Circle Graph (Acrylic)
                    Expanded(
                      child: AcrylicCard(
                        padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Daily Quota',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: p.inkPrimary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: p.ringTrack,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    settings.dailyGoalMode ==
                                            DailyGoalMode.fixed
                                        ? 'Fixed'
                                        : 'Auto',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: p.inkSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            QuotaRingGauge(
                              progress: metrics.dailyProgress,
                              centerPrimary: RoundingEngine.formatHm(
                                metrics.dailyWorked,
                              ),
                              centerSecondary:
                                  'of ${RoundingEngine.formatHm(metrics.dailyTarget)}',
                              startColor: metrics.isDailyGoalMet
                                  ? p.goalMetRingStart
                                  : p.dailyRingStart,
                              endColor: metrics.isDailyGoalMet
                                  ? p.goalMetRingEnd
                                  : p.dailyRingEnd,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              metrics.isDailyGoalMet
                                  ? 'Daily goal reached ✓'
                                  : '${RoundingEngine.formatHm(metrics.dailyRemaining)} left today',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: metrics.isDailyGoalMet
                                    ? p.accentStrong
                                    : p.inkSecondary,
                                fontFeatures: ClockyTheme.tabularFeatures,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),

                    // Weekly Quota Circle Graph (High-contrast bento card)
                    Expanded(
                      child: HighlightBentoCard(
                        padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
                        onTap: () => _openWeekGoalSheet(context, controller),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Weekly Quota',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: p.highlightCardInk,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Icon(
                                  Icons.tune_rounded,
                                  size: 15,
                                  color: p.highlightCardMuted,
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            QuotaRingGauge(
                              progress: metrics.weeklyProgress,
                              centerPrimary: RoundingEngine.formatHm(
                                metrics.weeklyWorked,
                              ),
                              centerSecondary:
                                  'of ${RoundingEngine.formatHm(metrics.weeklyTarget)}',
                              startColor: metrics.isWeeklyGoalMet
                                  ? p.goalMetRingStart
                                  : p.weeklyRingStart,
                              endColor: metrics.isWeeklyGoalMet
                                  ? p.goalMetRingEnd
                                  : p.weeklyRingEnd,
                              trackColor: p.highlightCardInk
                                  .withValues(alpha: 0.12),
                              primaryTextColor: p.highlightCardInk,
                              secondaryTextColor: p.highlightCardMuted,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              '${(metrics.weeklyProgress * 100).round()}% · ${RoundingEngine.formatDecimalHours(metrics.weeklyWorked)}',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: p.highlightCardMuted,
                                fontFeatures: ClockyTheme.tabularFeatures,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Hours & Minutes Left to Reach Weekly Goal Card
                AcrylicCard(
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  metrics.isWeeklyGoalMet
                                      ? 'WEEKLY GOAL MET'
                                      : 'WEEKLY TIME REMAINING',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.9,
                                    color: p.inkSecondary,
                                  ),
                                ),
                                if (metrics.hasCustomWeekGoal)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          p.peachAccent.withValues(alpha: 0.24),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      metrics.customWeekGoalLabel.isNotEmpty
                                          ? metrics.customWeekGoalLabel
                                          : 'Custom Goal',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        color: p.accentStrong,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              metrics.isWeeklyGoalMet
                                  ? (metrics.weeklyOvertime.inMinutes > 0
                                      ? '+${RoundingEngine.formatHm(metrics.weeklyOvertime)} over'
                                      : '0h 00m left')
                                  : RoundingEngine.formatHm(
                                      metrics.weeklyRemaining,
                                    ),
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                                color: metrics.isWeeklyGoalMet
                                    ? p.accentStrong
                                    : p.inkPrimary,
                                fontFeatures: ClockyTheme.tabularFeatures,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Target: ${RoundingEngine.formatHm(metrics.weeklyTarget)} (${RoundingEngine.formatDecimalHours(metrics.weeklyTarget)})',
                              style: TextStyle(
                                fontSize: 12,
                                color: p.inkSecondary,
                                fontFeatures: ClockyTheme.tabularFeatures,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      BorderlessPillButton(
                        key: const Key('adjust_week_goal_button'),
                        label: 'Adjust',
                        icon: Icons.edit_calendar_rounded,
                        backgroundColor: p.peachAccent,
                        foregroundColor: p.peachAccentInk,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        onPressed: () =>
                            _openWeekGoalSheet(context, controller),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Today's Punches Quick Card
                AcrylicCard(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            "Today's Punches",
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const Spacer(),
                          GestureDetector(
                            onTap: () =>
                                _openShiftEditor(context, controller),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: p.ringTrack,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.add_rounded,
                                    size: 15,
                                    color: p.peachAccent,
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    'Add',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: p.inkPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (todayShifts.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Row(
                            children: [
                              Icon(
                                Icons.wb_twilight_rounded,
                                size: 20,
                                color: p.inkSecondary,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'No shifts logged yet today. Tap Clock In above to begin.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: p.inkSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        ...todayShifts.map((shift) {
                          final duration = shift.alignedDurationAt(now);
                          final inText = RoundingEngine.formatClockTime(
                            shift.alignedClockIn,
                            use24Hour: use24Hour,
                          );
                          final outText = shift.alignedClockOut != null
                              ? RoundingEngine.formatClockTime(
                                  shift.alignedClockOut!,
                                  use24Hour: use24Hour,
                                )
                              : 'Now';
                          final rawInText = RoundingEngine.formatClockTime(
                            shift.rawClockIn,
                            use24Hour: use24Hour,
                          );
                          final rawOutText = shift.rawClockOut != null
                              ? RoundingEngine.formatClockTime(
                                  shift.rawClockOut!,
                                  use24Hour: use24Hour,
                                )
                              : 'Active';
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: InkWell(
                              onTap: () => _openShiftEditor(
                                context,
                                controller,
                                shift: shift,
                              ),
                              borderRadius: BorderRadius.circular(14),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: p.ringTrack,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '$inText – $outText',
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                              color: p.inkPrimary,
                                              fontFeatures:
                                                  ClockyTheme.tabularFeatures,
                                            ),
                                          ),
                                          if (settings.showRawTimestamps)
                                            Text(
                                              'Actual $rawInText – $rawOutText',
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: p.inkSecondary,
                                                fontFeatures:
                                                    ClockyTheme.tabularFeatures,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: shift.isActive
                                            ? p.successAccent
                                                .withValues(alpha: 0.22)
                                            : p.peachAccent
                                                .withValues(alpha: 0.22),
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        RoundingEngine.formatHm(duration),
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                          color: shift.isActive
                                              ? p.successAccent
                                              : p.accentStrong,
                                          fontFeatures:
                                              ClockyTheme.tabularFeatures,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                      if (todayShifts.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: onOpenTimeCards,
                            child: Text(
                              'View Full Time Cards →',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: p.accentStrong,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
      ],
    );
  }

  String _activeSubtitle(
    ShiftEntry active,
    bool use24Hour,
    bool showRaw,
  ) {
    final alignedStr = RoundingEngine.formatClockTime(
      active.alignedClockIn,
      use24Hour: use24Hour,
    );
    if (!showRaw) {
      return 'In since $alignedStr';
    }
    final rawStr = RoundingEngine.formatClockTime(
      active.rawClockIn,
      use24Hour: use24Hour,
    );
    if (alignedStr == rawStr) {
      return 'In since $alignedStr${active.clockInOverridden ? ' (Exact)' : ''}';
    }
    return 'Adjusted $alignedStr · actual $rawStr';
  }
}
