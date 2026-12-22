import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../app/theme/bento_widgets.dart';
import '../../app/theme/clocky_theme.dart';
import '../../core/time/rounding_engine.dart';
import '../../data/models/week_goal_override.dart';

class WeekGoalResult {
  const WeekGoalResult({
    required this.resetToDefault,
    this.targetMinutes,
    this.label = '',
  });

  final bool resetToDefault;
  final int? targetMinutes;
  final String label;
}

Future<WeekGoalResult?> showWeekGoalSheet({
  required BuildContext context,
  required DateTime weekStart,
  required int defaultWeeklyMinutes,
  WeekGoalOverride? currentOverride,
}) {
  return showModalBottomSheet<WeekGoalResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => _WeekGoalSheet(
      weekStart: weekStart,
      defaultWeeklyMinutes: defaultWeeklyMinutes,
      currentOverride: currentOverride,
    ),
  );
}

class _WeekGoalSheet extends StatefulWidget {
  const _WeekGoalSheet({
    required this.weekStart,
    required this.defaultWeeklyMinutes,
    required this.currentOverride,
  });

  final DateTime weekStart;
  final int defaultWeeklyMinutes;
  final WeekGoalOverride? currentOverride;

  @override
  State<_WeekGoalSheet> createState() => _WeekGoalSheetState();
}

class _WeekGoalSheetState extends State<_WeekGoalSheet> {
  late int _hours;
  late int _minutes;
  late TextEditingController _labelCtrl;

  @override
  void initState() {
    super.initState();
    final initial =
        widget.currentOverride?.targetMinutes ?? widget.defaultWeeklyMinutes;
    _hours = initial ~/ 60;
    _minutes = initial % 60;
    _labelCtrl = TextEditingController(
      text: widget.currentOverride?.label ?? '',
    );
  }

  @override
  void dispose() {
    _labelCtrl.dispose();
    super.dispose();
  }

  void _applyPreset(int hours, String presetLabel, {int minutes = 0}) {
    setState(() {
      _hours = hours;
      _minutes = minutes;
      _labelCtrl.text = presetLabel;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = ClockyPalette.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final weekEnd = widget.weekStart.add(const Duration(days: 6));
    final rangeLabel =
        '${DateFormat('MMM d').format(widget.weekStart)} – ${DateFormat('MMM d').format(weekEnd)}';
    final totalMin = _hours * 60 + _minutes;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 14, 20, 22 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: p.inkSecondary.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Weekly Hour Target',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 2),
          Text(
            'Week of $rangeLabel · Default is ${RoundingEngine.formatHm(Duration(minutes: widget.defaultWeeklyMinutes))}',
            style: TextStyle(fontSize: 12, color: p.inkSecondary),
          ),
          const SizedBox(height: 16),

          // Quick holiday presets
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _PresetChip(
                label:
                    '${RoundingEngine.formatHm(Duration(minutes: widget.defaultWeeklyMinutes)).replaceAll(' 00m', '')} Standard',
                selected: totalMin == widget.defaultWeeklyMinutes &&
                    _labelCtrl.text.trim().isEmpty,
                onTap: () => _applyPreset(
                  widget.defaultWeeklyMinutes ~/ 60,
                  '',
                  minutes: widget.defaultWeeklyMinutes % 60,
                ),
              ),
              _PresetChip(
                label: '36h Half Day',
                selected: _hours == 36 && _minutes == 0,
                onTap: () => _applyPreset(36, 'Half Day'),
              ),
              _PresetChip(
                label: '32h (1 Holiday)',
                selected: _hours == 32 && _minutes == 0,
                onTap: () => _applyPreset(32, 'Holiday Week'),
              ),
              _PresetChip(
                label: '24h (2 Holidays)',
                selected: _hours == 24 && _minutes == 0,
                onTap: () => _applyPreset(24, 'Holiday Week'),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Hours & Minutes steppers
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: p.ringTrack,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _StepperUnit(
                    label: 'HOURS',
                    value: '$_hours',
                    onMinus: () => setState(() => _hours = (_hours - 1).clamp(0, 120)),
                    onPlus: () => setState(() => _hours = (_hours + 1).clamp(0, 120)),
                  ),
                ),
                Container(
                  width: 1,
                  height: 44,
                  color: p.inkSecondary.withValues(alpha: 0.2),
                ),
                Expanded(
                  child: _StepperUnit(
                    label: 'MINUTES',
                    value: _minutes.toString().padLeft(2, '0'),
                    onMinus: () => setState(() {
                      _minutes = (_minutes - 6) < 0 ? 54 : _minutes - 6;
                    }),
                    onPlus: () => setState(() {
                      _minutes = (_minutes + 6) >= 60 ? 0 : _minutes + 6;
                    }),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          TextField(
            controller: _labelCtrl,
            style: TextStyle(color: p.inkPrimary, fontSize: 14),
            decoration: InputDecoration(
              hintText: 'Optional label (e.g., Holiday, PTO Friday)',
              hintStyle: TextStyle(color: p.inkSecondary, fontSize: 13),
              filled: true,
              fillColor: p.ringTrack,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
          ),
          const SizedBox(height: 16),

          Row(
            children: [
              if (widget.currentOverride != null) ...[
                Expanded(
                  child: BorderlessPillButton(
                    label: 'Reset',
                    backgroundColor: p.ringTrack,
                    foregroundColor: p.inkPrimary,
                    expanded: true,
                    onPressed: () {
                      Navigator.of(context).pop(
                        const WeekGoalResult(resetToDefault: true),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                flex: 2,
                child: BorderlessPillButton(
                  label:
                      'Save ${RoundingEngine.formatHm(Duration(minutes: totalMin))}',
                  icon: Icons.check_rounded,
                  expanded: true,
                  onPressed: () {
                    final trimmedLabel = _labelCtrl.text.trim();
                    final isDefault =
                        totalMin == widget.defaultWeeklyMinutes &&
                            trimmedLabel.isEmpty;
                    Navigator.of(context).pop(
                      WeekGoalResult(
                        resetToDefault: isDefault,
                        targetMinutes: totalMin,
                        label: trimmedLabel,
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PresetChip extends StatelessWidget {
  const _PresetChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = ClockyPalette.of(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? p.peachAccent : p.ringTrack,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? p.peachAccentInk : p.inkPrimary,
          ),
        ),
      ),
    );
  }
}

class _StepperUnit extends StatelessWidget {
  const _StepperUnit({
    required this.label,
    required this.value,
    required this.onMinus,
    required this.onPlus,
  });

  final String label;
  final String value;
  final VoidCallback onMinus;
  final VoidCallback onPlus;

  @override
  Widget build(BuildContext context) {
    final p = ClockyPalette.of(context);
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.8,
            color: p.inkSecondary,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              onPressed: onMinus,
              icon: Icon(Icons.remove_circle_outline_rounded,
                  color: p.peachAccent),
            ),
            Text(
              value,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: p.inkPrimary,
                fontFeatures: ClockyTheme.tabularFeatures,
              ),
            ),
            IconButton(
              onPressed: onPlus,
              icon:
                  Icon(Icons.add_circle_outline_rounded, color: p.peachAccent),
            ),
          ],
        ),
      ],
    );
  }
}
