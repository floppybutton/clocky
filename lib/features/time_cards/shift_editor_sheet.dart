import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../app/theme/bento_widgets.dart';
import '../../app/theme/clocky_theme.dart';
import '../../core/time/rounding_engine.dart';
import '../../data/models/app_settings.dart';
import '../../data/models/shift_entry.dart';
import '../time_pickers/clocky_time_picker.dart';

enum ShiftEditorAction { saved, deleted }

class ShiftEditorResult {
  const ShiftEditorResult({required this.action, this.entry});

  final ShiftEditorAction action;
  final ShiftEntry? entry;
}

Future<ShiftEditorResult?> showShiftEditorSheet({
  required BuildContext context,
  required AppSettings settings,
  ShiftEntry? existing,
  DateTime? defaultDate,
}) {
  return showModalBottomSheet<ShiftEditorResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => _ShiftEditorSheet(
      settings: settings,
      existing: existing,
      defaultDate: defaultDate ?? DateTime.now(),
    ),
  );
}

class _ShiftEditorSheet extends StatefulWidget {
  const _ShiftEditorSheet({
    required this.settings,
    required this.existing,
    required this.defaultDate,
  });

  final AppSettings settings;
  final ShiftEntry? existing;
  final DateTime defaultDate;

  @override
  State<_ShiftEditorSheet> createState() => _ShiftEditorSheetState();
}

class _ShiftEditorSheetState extends State<_ShiftEditorSheet> {
  late DateTime _date;
  late DateTime _rawIn;
  late DateTime? _rawOut;
  late bool _inOverrideExact;
  late bool _outOverrideExact;
  late bool _hasClockOut;
  late TextEditingController _noteCtrl;

  bool get _isEditing => widget.existing != null;
  int get _roundingMin => widget.settings.defaultRoundingMinutes;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _date = DateTime(
        e.alignedClockIn.year,
        e.alignedClockIn.month,
        e.alignedClockIn.day,
      );
      _rawIn = e.rawClockIn;
      _inOverrideExact = e.clockInOverridden;
      _hasClockOut = e.rawClockOut != null;
      _rawOut = e.rawClockOut;
      _outOverrideExact = e.clockOutOverridden;
      _noteCtrl = TextEditingController(text: e.note);
    } else {
      final d = widget.defaultDate;
      _date = DateTime(d.year, d.month, d.day);
      _rawIn = DateTime(d.year, d.month, d.day, 8, 0);
      _rawOut = DateTime(d.year, d.month, d.day, 16, 0);
      _hasClockOut = true;
      _inOverrideExact = false;
      _outOverrideExact = false;
      _noteCtrl = TextEditingController();
    }
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  DateTime _alignedIn() {
    if (_inOverrideExact || _roundingMin <= 0) {
      return RoundingEngine.align(_rawIn, 0);
    }
    return RoundingEngine.align(_rawIn, _roundingMin);
  }

  DateTime? _alignedOut() {
    if (!_hasClockOut || _rawOut == null) return null;
    if (_outOverrideExact || _roundingMin <= 0) {
      return RoundingEngine.align(_rawOut!, 0);
    }
    return RoundingEngine.align(_rawOut!, _roundingMin);
  }

  bool get _autoAlignEnabled =>
      !_inOverrideExact && (!_hasClockOut || !_outOverrideExact);

  void _toggleAutoAlign(bool autoAlign) {
    setState(() {
      _inOverrideExact = !autoAlign;
      _outOverrideExact = !autoAlign;
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked == null) return;
    setState(() {
      _date = picked;
      _rawIn = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _rawIn.hour,
        _rawIn.minute,
        _rawIn.second,
      );
      if (_rawOut != null) {
        final rawInDay = DateTime(_rawIn.year, _rawIn.month, _rawIn.day);
        final rawOutDay = DateTime(_rawOut!.year, _rawOut!.month, _rawOut!.day);
        final dayDelta = rawOutDay.difference(rawInDay).inDays.clamp(0, 1);
        _rawOut = DateTime(
          picked.year,
          picked.month,
          picked.day + dayDelta,
          _rawOut!.hour,
          _rawOut!.minute,
          _rawOut!.second,
        );
      }
    });
  }

  Future<void> _pickClockIn() async {
    final picked = await showClockyTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_rawIn),
      initialMethod: widget.settings.timeInputMethod,
      title: 'Clock In Time',
      previewRoundingMinutes: _inOverrideExact ? 0 : _roundingMin,
    );
    if (picked == null) return;
    setState(() {
      _rawIn = DateTime(
        _date.year,
        _date.month,
        _date.day,
        picked.hour,
        picked.minute,
      );
    });
  }

  Future<void> _pickClockOut() async {
    final base = _rawOut ?? _rawIn.add(const Duration(hours: 4));
    final picked = await showClockyTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(base),
      initialMethod: widget.settings.timeInputMethod,
      title: 'Clock Out Time',
      previewRoundingMinutes: _outOverrideExact ? 0 : _roundingMin,
    );
    if (picked == null) return;
    var candidate = DateTime(
      _date.year,
      _date.month,
      _date.day,
      picked.hour,
      picked.minute,
    );
    // Support overnight shifts if clock-out is earlier than clock-in
    if (candidate.isBefore(_rawIn)) {
      candidate = candidate.add(const Duration(days: 1));
    }
    setState(() {
      _hasClockOut = true;
      _rawOut = candidate;
    });
  }

  void _save() {
    final alignedIn = _alignedIn();
    var alignedOut = _alignedOut();
    var rawOut = _hasClockOut ? _rawOut : null;

    if (alignedOut != null && alignedOut.isBefore(alignedIn)) {
      alignedOut = alignedOut.add(const Duration(days: 1));
    }
    if (rawOut != null && rawOut.isBefore(_rawIn)) {
      rawOut = rawOut.add(const Duration(days: 1));
    }

    final entry = ShiftEntry(
      id: widget.existing?.id ??
          'shift_${DateTime.now().microsecondsSinceEpoch}',
      rawClockIn: _rawIn,
      alignedClockIn: alignedIn,
      clockInOverridden: _inOverrideExact && _roundingMin > 0,
      rawClockOut: rawOut,
      alignedClockOut: alignedOut,
      clockOutOverridden:
          _hasClockOut && _outOverrideExact && _roundingMin > 0,
      note: _noteCtrl.text.trim(),
    );

    Navigator.of(context).pop(
      ShiftEditorResult(action: ShiftEditorAction.saved, entry: entry),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = ClockyPalette.of(context);
    final dateFmt = DateFormat('EEE, MMM d, yyyy');
    final use24Hour = MediaQuery.alwaysUse24HourFormatOf(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    final alignedIn = _alignedIn();
    var alignedOut = _alignedOut();
    if (alignedOut != null && alignedOut.isBefore(alignedIn)) {
      alignedOut = alignedOut.add(const Duration(days: 1));
    }
    final duration = alignedOut != null
        ? alignedOut.difference(alignedIn)
        : DateTime.now().difference(alignedIn);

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
          Row(
            children: [
              Expanded(
                child: Text(
                  _isEditing ? 'Edit Time Card' : 'Add Shift',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              if (_isEditing)
                IconButton(
                  tooltip: 'Delete Shift',
                  onPressed: () {
                    Navigator.of(context).pop(
                      const ShiftEditorResult(action: ShiftEditorAction.deleted),
                    );
                  },
                  icon: Icon(Icons.delete_outline_rounded, color: p.dangerAccent),
                ),
            ],
          ),
          const SizedBox(height: 12),

          // Readily visible Auto-Align toggle (ON = Auto-Align, OFF = Manual Exact)
          if (_roundingMin > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: p.ringTrack,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Icon(
                    _autoAlignEnabled
                        ? Icons.auto_fix_high_rounded
                        : Icons.tune_rounded,
                    size: 18,
                    color: p.accentStrong,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _autoAlignEnabled
                              ? 'Auto-Adjust: ${RoundingEngine.incrementLabel(_roundingMin)}'
                              : 'Manual Mode: Exact Times',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: p.inkPrimary,
                          ),
                        ),
                        Text(
                          _autoAlignEnabled
                              ? 'Turn off to enter exact minutes manually'
                              : 'Rounding disabled for this entry',
                          style: TextStyle(fontSize: 11, color: p.inkSecondary),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    key: const Key('shift_override_switch'),
                    value: _autoAlignEnabled,
                    onChanged: _toggleAutoAlign,
                  ),
                ],
              ),
            ),
          if (_roundingMin > 0) const SizedBox(height: 12),

          // Date row
          InkWell(
            onTap: _pickDate,
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: p.ringTrack,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Icon(Icons.calendar_today_rounded,
                      size: 18, color: p.lavenderAccent),
                  const SizedBox(width: 10),
                  Text(
                    dateFmt.format(_date),
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: p.inkPrimary,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'Change',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: p.peachAccent,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Clock In & Clock Out pickers side by side
          Row(
            children: [
              Expanded(
                child: _TimeSlotTile(
                  label: 'CLOCK IN',
                  alignedText: RoundingEngine.formatClockTime(
                    alignedIn,
                    use24Hour: use24Hour,
                  ),
                  rawText:
                      'Actual ${RoundingEngine.formatClockTime(_rawIn, use24Hour: use24Hour)}',
                  isOverridden: _inOverrideExact && _roundingMin > 0,
                  onTap: _pickClockIn,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _TimeSlotTile(
                  label: 'CLOCK OUT',
                  alignedText: _hasClockOut && alignedOut != null
                      ? RoundingEngine.formatClockTime(
                          alignedOut,
                          use24Hour: use24Hour,
                        )
                      : 'Active',
                  rawText: _hasClockOut && _rawOut != null
                      ? 'Actual ${RoundingEngine.formatClockTime(_rawOut!, use24Hour: use24Hour)}'
                      : 'Still clocked in',
                  isOverridden:
                      _hasClockOut && _outOverrideExact && _roundingMin > 0,
                  onTap: _pickClockOut,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Summary & Active Shift Toggle
          Row(
            children: [
              Text(
                'Total: ${RoundingEngine.formatHm(duration.isNegative ? Duration.zero : duration)} (${RoundingEngine.formatDecimalHours(duration.isNegative ? Duration.zero : duration)})',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: p.peachAccent,
                  fontFeatures: ClockyTheme.tabularFeatures,
                ),
              ),
              const Spacer(),
              if (_isEditing)
                TextButton(
                  onPressed: () {
                    setState(() {
                      if (_hasClockOut) {
                        _hasClockOut = false;
                      } else {
                        _hasClockOut = true;
                        _rawOut ??= DateTime.now();
                      }
                    });
                  },
                  child: Text(
                    _hasClockOut ? 'Mark Active' : 'Set Clock Out',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: p.lavenderAccent,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),

          // Optional Note
          TextField(
            controller: _noteCtrl,
            style: TextStyle(color: p.inkPrimary, fontSize: 14),
            decoration: InputDecoration(
              hintText: 'Add a note (optional, e.g. Lunch, Overtime)',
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

          BorderlessPillButton(
            label: _isEditing ? 'Save Changes' : 'Add Shift',
            icon: Icons.check_rounded,
            expanded: true,
            padding: const EdgeInsets.symmetric(vertical: 14),
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}

class _TimeSlotTile extends StatelessWidget {
  const _TimeSlotTile({
    required this.label,
    required this.alignedText,
    required this.rawText,
    required this.isOverridden,
    required this.onTap,
  });

  final String label;
  final String alignedText;
  final String rawText;
  final bool isOverridden;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = ClockyPalette.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: p.ringTrack,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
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
                const Spacer(),
                if (isOverridden)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: p.peachAccent.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'EXACT',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        color: p.peachAccent,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              alignedText,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: p.inkPrimary,
                fontFeatures: ClockyTheme.tabularFeatures,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              rawText,
              style: TextStyle(
                fontSize: 11,
                color: p.inkSecondary,
                fontFeatures: ClockyTheme.tabularFeatures,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
