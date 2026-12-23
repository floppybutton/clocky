import 'package:material_ui/material_ui.dart';
import 'dart:math' as math;

import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../app/theme/bento_widgets.dart';
import '../../app/theme/clocky_theme.dart';
import '../../core/export/csv_exporter.dart';
import '../../core/time/rounding_engine.dart';
import '../../core/time/week_calculator.dart';
import '../../data/models/shift_entry.dart';
import '../../state/clocky_controller.dart';
import '../dashboard/week_goal_sheet.dart';
import '../supporter/support_clocky_sheet.dart';
import 'shift_editor_sheet.dart';

class TimeCardsScreen extends StatefulWidget {
  const TimeCardsScreen({super.key, this.safeTopInset = 0});

  final double safeTopInset;

  @override
  State<TimeCardsScreen> createState() => _TimeCardsScreenState();
}

class _TimeCardsScreenState extends State<TimeCardsScreen>
    with AutomaticKeepAliveClientMixin {
  int _weekOffset = 0;

  @override
  bool get wantKeepAlive => true;

  DateTime _selectedWeekStart(ClockyController controller) {
    final base = WeekCalculator.weekStartFor(
      controller.now,
      controller.settings.weekStartDay,
    );
    return DateTime(base.year, base.month, base.day + (_weekOffset * 7));
  }

  Future<void> _openWeekGoalSheet(
    BuildContext context,
    ClockyController controller,
    DateTime weekStart,
  ) async {
    final res = await showWeekGoalSheet(
      context: context,
      weekStart: weekStart,
      defaultWeeklyMinutes: controller.settings.defaultWeeklyTargetMinutes,
      currentOverride: controller.weekGoalFor(weekStart),
    );
    if (res == null) return;
    if (res.resetToDefault) {
      await controller.clearWeekGoal(weekStart);
    } else if (res.targetMinutes != null) {
      await controller.setWeekGoal(
        weekStart: weekStart,
        targetMinutes: res.targetMinutes!,
        label: res.label,
      );
    }
  }

  Future<void> _openEditor(
    BuildContext context,
    ClockyController controller, {
    ShiftEntry? existing,
    required DateTime defaultDate,
  }) async {
    final result = await showShiftEditorSheet(
      context: context,
      settings: controller.settings,
      existing: existing,
      defaultDate: defaultDate,
    );
    if (result == null) return;
    if (result.action == ShiftEditorAction.deleted && existing != null) {
      await controller.deleteShift(existing.id);
    } else if (result.action == ShiftEditorAction.saved &&
        result.entry != null) {
      await controller.saveShift(result.entry!);
    }
  }

  Future<void> _exportCsv(
    BuildContext context,
    ClockyController controller,
    DateTime weekStart,
    List<ShiftEntry> weekShifts,
    Duration target,
  ) async {
    if (!controller.isSupporterUnlocked) {
      await showSupportClockySheet(context, fromCsvExport: true);
      return;
    }
    final key = WeekCalculator.dateKey(weekStart);
    final weekEnd = weekStart.add(const Duration(days: 6));
    final periodLabel =
        '${DateFormat('MMM d').format(weekStart)} - ${DateFormat('MMM d, yyyy').format(weekEnd)}';
    final override = controller.weekGoalFor(weekStart);
    try {
      await CsvExporter.exportAndShare(
        shifts: weekShifts,
        now: controller.now,
        fileName: 'clocky_week_$key.csv',
        targetDuration: target,
        periodLabel: periodLabel,
        settings: controller.settings,
        weekGoals: [?override],
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not export CSV: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final controller = context.watch<ClockyController>();
    final p = ClockyPalette.of(context);
    final settings = controller.settings;
    final now = controller.now;
    final use24Hour = MediaQuery.alwaysUse24HourFormatOf(context);

    final weekStart = _selectedWeekStart(controller);
    final weekEndDisplay = weekStart.add(const Duration(days: 6));
    final weekShifts = controller.shiftsForWeek(weekStart);
    final weekWorked = WeekCalculator.totalWorked(weekShifts, now);
    final weekTarget = controller.weeklyTargetFor(weekStart);
    final weekOverride = controller.weekGoalFor(weekStart);
    final diff = weekTarget - Duration(minutes: weekWorked.inMinutes);
    final isGoalMet = diff <= Duration.zero && weekTarget > Duration.zero;
    final dayGroups = WeekCalculator.groupWeekByDay(
      weekShifts: weekShifts,
      now: now,
    );

    final rangeStr =
        '${DateFormat('MMM d').format(weekStart)} – ${DateFormat('MMM d, yyyy').format(weekEndDisplay)}';

    final topInset = math.max(
      widget.safeTopInset,
      math.max(
        MediaQuery.paddingOf(context).top,
        MediaQuery.viewPaddingOf(context).top,
      ),
    );
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Stack(
      children: [
        ListView(
          primary: false,
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(18, topInset + 16, 18, bottomInset + 164),
          children: [
                    // Header
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Time Cards',
                                style:
                                    Theme.of(context).textTheme.headlineMedium,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Tap any shift to correct times · ${settings.timeInputMethod.label}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        BorderlessPillButton(
                          key: const Key('export_csv_button'),
                          label: 'CSV',
                          icon: controller.isSupporterUnlocked
                              ? Icons.ios_share_rounded
                              : Icons.favorite_outline_rounded,
                          backgroundColor: p.ringTrack,
                          foregroundColor: p.inkPrimary,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 9,
                          ),
                          onPressed: (controller.isSupporterUnlocked &&
                                  weekShifts.isEmpty)
                              ? null
                              : () => _exportCsv(
                                    context,
                                    controller,
                                    weekStart,
                                    weekShifts,
                                    weekTarget,
                                  ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Week Navigator + Weekly Summary Bento Card
                    AcrylicCard(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              IconButton(
                                tooltip: 'Previous week',
                                onPressed: () =>
                                    setState(() => _weekOffset -= 1),
                                icon: Icon(
                                  Icons.chevron_left_rounded,
                                  color: p.inkPrimary,
                                ),
                              ),
                              Expanded(
                                child: Column(
                                  children: [
                                    Text(
                                      rangeStr,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: p.inkPrimary,
                                      ),
                                    ),
                                    if (_weekOffset != 0)
                                      GestureDetector(
                                        onTap: () =>
                                            setState(() => _weekOffset = 0),
                                        child: Padding(
                                          padding:
                                              const EdgeInsets.only(top: 2),
                                          child: Text(
                                            'Jump to Current Week',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: p.peachAccent,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Next week',
                                onPressed: () =>
                                    setState(() => _weekOffset += 1),
                                icon: Icon(
                                  Icons.chevron_right_rounded,
                                  color: p.inkPrimary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: p.ringTrack,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${RoundingEngine.formatHm(weekWorked)} / ${RoundingEngine.formatHm(weekTarget)}',
                                        style: TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w800,
                                          color: p.inkPrimary,
                                          fontFeatures:
                                              ClockyTheme.tabularFeatures,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        isGoalMet
                                            ? (diff.abs().inMinutes > 0
                                                ? '+${RoundingEngine.formatHm(diff.abs())} overtime'
                                                : 'Weekly goal reached')
                                            : '${RoundingEngine.formatHm(diff)} left · ${RoundingEngine.formatDecimalHours(weekWorked)}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: isGoalMet
                                              ? p.accentStrong
                                              : p.inkSecondary,
                                          fontFeatures:
                                              ClockyTheme.tabularFeatures,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 136,
                                  ),
                                  child: BorderlessPillButton(
                                    label: weekOverride != null
                                        ? (weekOverride.label.isNotEmpty
                                            ? weekOverride.label
                                            : 'Custom Goal')
                                        : 'Week Goal',
                                    backgroundColor: p.peachAccent,
                                    foregroundColor: p.peachAccentInk,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    onPressed: () => _openWeekGoalSheet(
                                      context,
                                      controller,
                                      weekStart,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Day Cards
                    if (dayGroups.isEmpty)
                      HighlightBentoCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 28,
                        ),
                        child: Column(
                          children: [
                            Icon(
                              Icons.event_note_rounded,
                              size: 36,
                              color: p.highlightCardMuted,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'No time cards this week',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: p.highlightCardInk,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Clock in from Overview or add a manual shift below.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: p.highlightCardMuted,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      ...dayGroups.map((group) {
                        final dayTitle =
                            DateFormat('EEEE, MMM d').format(group.date);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: HighlightBentoCard(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        dayTitle,
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                          color: p.highlightCardInk,
                                        ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: p.highlightCardInk
                                            .withValues(alpha: 0.08),
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        '${RoundingEngine.formatHm(group.totalWorked)} · ${RoundingEngine.formatDecimalHours(group.totalWorked)}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                          color: p.highlightCardInk,
                                          fontFeatures:
                                              ClockyTheme.tabularFeatures,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                ...group.shifts.map((shift) {
                                  final duration = shift.alignedDurationAt(now);
                                  final inStr = RoundingEngine.formatClockTime(
                                    shift.alignedClockIn,
                                    use24Hour: use24Hour,
                                  );
                                  final outStr = shift.alignedClockOut != null
                                      ? RoundingEngine.formatClockTime(
                                          shift.alignedClockOut!,
                                          use24Hour: use24Hour,
                                        )
                                      : 'Active';
                                  final rawIn = RoundingEngine.formatClockTime(
                                    shift.rawClockIn,
                                    use24Hour: use24Hour,
                                  );
                                  final rawOut = shift.rawClockOut != null
                                      ? RoundingEngine.formatClockTime(
                                          shift.rawClockOut!,
                                          use24Hour: use24Hour,
                                        )
                                      : 'Now';
                                  final hasOverride = shift.clockInOverridden ||
                                      shift.clockOutOverridden;

                                  return Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: InkWell(
                                      onTap: () => _openEditor(
                                        context,
                                        controller,
                                        existing: shift,
                                        defaultDate: group.date,
                                      ),
                                      borderRadius: BorderRadius.circular(14),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 10,
                                        ),
                                        decoration: BoxDecoration(
                                          color: p.highlightCardInk
                                              .withValues(alpha: 0.06),
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Row(
                                                    children: [
                                                      Text(
                                                        '$inStr – $outStr',
                                                        style: TextStyle(
                                                          fontSize: 14.5,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          color:
                                                              p.highlightCardInk,
                                                          fontFeatures: ClockyTheme
                                                              .tabularFeatures,
                                                        ),
                                                      ),
                                                      if (hasOverride) ...[
                                                        const SizedBox(
                                                            width: 6),
                                                        Container(
                                                          padding:
                                                              const EdgeInsets
                                                                  .symmetric(
                                                            horizontal: 6,
                                                            vertical: 2,
                                                          ),
                                                          decoration:
                                                              BoxDecoration(
                                                            color: p.peachAccent
                                                                .withValues(
                                                                    alpha:
                                                                        0.35),
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(
                                                                        999),
                                                          ),
                                                          child: Text(
                                                            'EXACT',
                                                            style: TextStyle(
                                                              fontSize: 9,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w800,
                                                              color: p
                                                                  .highlightCardInk,
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ],
                                                  ),
                                                  if (settings
                                                      .showRawTimestamps)
                                                    Padding(
                                                      padding:
                                                          const EdgeInsets.only(
                                                              top: 2),
                                                      child: Text(
                                                        'Actual $rawIn – $rawOut',
                                                        style: TextStyle(
                                                          fontSize: 11.5,
                                                          color: p
                                                              .highlightCardMuted,
                                                          fontFeatures: ClockyTheme
                                                              .tabularFeatures,
                                                        ),
                                                      ),
                                                    ),
                                                  if (shift.note.isNotEmpty)
                                                    Padding(
                                                      padding:
                                                          const EdgeInsets.only(
                                                              top: 3),
                                                      child: Text(
                                                        shift.note,
                                                        style: TextStyle(
                                                          fontSize: 12,
                                                          fontStyle:
                                                              FontStyle.italic,
                                                          color: p
                                                              .highlightCardMuted,
                                                        ),
                                                      ),
                                                    ),
                                                ],
                                              ),
                                            ),
                                            Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.end,
                                              children: [
                                                Text(
                                                  RoundingEngine.formatHm(
                                                    duration,
                                                  ),
                                                  style: TextStyle(
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w800,
                                                    color: shift.isActive
                                                        ? p.successAccent
                                                        : p.highlightCardInk,
                                                    fontFeatures: ClockyTheme
                                                        .tabularFeatures,
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                Icon(
                                                  Icons.edit_rounded,
                                                  size: 14,
                                                  color: p.highlightCardMuted,
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ),
                        );
                      }),
          ],
        ),

        // Floating borderless "+ Add Shift" pill positioned cleanly above the tab bar
        Positioned(
          right: 20,
          bottom: bottomInset + 88,
          child: BorderlessPillButton(
            key: const Key('add_shift_fab'),
            label: 'Add Shift',
            icon: Icons.add_rounded,
            backgroundColor: p.peachAccent,
            foregroundColor: p.peachAccentInk,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
            onPressed: () {
              final defaultDate = _weekOffset == 0 ? now : weekStart;
              _openEditor(
                context,
                controller,
                defaultDate: defaultDate,
              );
            },
          ),
        ),
      ],
    );
  }
}
