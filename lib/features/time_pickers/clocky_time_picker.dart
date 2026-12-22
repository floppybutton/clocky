import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/bento_widgets.dart';
import '../../app/theme/clocky_theme.dart';
import '../../core/time/rounding_engine.dart';
import '../../data/models/app_settings.dart';

/// Shows a Cool Night / Warm Day time picker sheet supporting Rolling Wheel,
/// Clock Face, and Typed Entry. Automatically detects 24-hour vs 12-hour format
/// from the device's system clock setting unless [use24Hour] is explicitly passed.
Future<TimeOfDay?> showClockyTimePicker({
  required BuildContext context,
  required TimeOfDay initialTime,
  required TimeInputMethod initialMethod,
  required String title,
  int previewRoundingMinutes = 0,
  bool? use24Hour,
}) {
  final resolved24h =
      use24Hour ?? MediaQuery.alwaysUse24HourFormatOf(context);
  return showModalBottomSheet<TimeOfDay>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => _ClockyTimePickerSheet(
      initialTime: initialTime,
      initialMethod: initialMethod,
      title: title,
      previewRoundingMinutes: previewRoundingMinutes,
      use24Hour: resolved24h,
    ),
  );
}

class _ClockyTimePickerSheet extends StatefulWidget {
  const _ClockyTimePickerSheet({
    required this.initialTime,
    required this.initialMethod,
    required this.title,
    required this.previewRoundingMinutes,
    required this.use24Hour,
  });

  final TimeOfDay initialTime;
  final TimeInputMethod initialMethod;
  final String title;
  final int previewRoundingMinutes;
  final bool use24Hour;

  @override
  State<_ClockyTimePickerSheet> createState() => _ClockyTimePickerSheetState();
}

class _ClockyTimePickerSheetState extends State<_ClockyTimePickerSheet> {
  late TimeInputMethod _method;
  late int _hour24;
  late int _minute;

  // Controllers for wheel & typed modes
  late FixedExtentScrollController _hourWheelCtrl;
  late FixedExtentScrollController _minuteWheelCtrl;
  late FixedExtentScrollController _periodWheelCtrl;
  late TextEditingController _hourTextCtrl;
  late TextEditingController _minuteTextCtrl;

  // Clock face state
  bool _selectingHours = true;

  bool get _is24h => widget.use24Hour;
  bool get _isPm => _hour24 >= 12;
  int get _hour12 {
    final h = _hour24 % 12;
    return h == 0 ? 12 : h;
  }

  @override
  void initState() {
    super.initState();
    _method = widget.initialMethod;
    _hour24 = widget.initialTime.hour;
    _minute = widget.initialTime.minute;

    _hourWheelCtrl = FixedExtentScrollController(
      initialItem: _is24h ? _hour24 : _hour12 - 1,
    );
    _minuteWheelCtrl = FixedExtentScrollController(initialItem: _minute);
    _periodWheelCtrl = FixedExtentScrollController(initialItem: _isPm ? 1 : 0);
    _hourTextCtrl = TextEditingController(
      text: _is24h ? _hour24.toString().padLeft(2, '0') : _hour12.toString(),
    );
    _minuteTextCtrl =
        TextEditingController(text: _minute.toString().padLeft(2, '0'));
  }

  @override
  void dispose() {
    _hourWheelCtrl.dispose();
    _minuteWheelCtrl.dispose();
    _periodWheelCtrl.dispose();
    _hourTextCtrl.dispose();
    _minuteTextCtrl.dispose();
    super.dispose();
  }

  void _syncControllers() {
    _hourTextCtrl.text =
        _is24h ? _hour24.toString().padLeft(2, '0') : _hour12.toString();
    _minuteTextCtrl.text = _minute.toString().padLeft(2, '0');
    if (_hourWheelCtrl.hasClients) {
      _hourWheelCtrl.jumpToItem(_is24h ? _hour24 : _hour12 - 1);
    }
    if (_minuteWheelCtrl.hasClients) {
      _minuteWheelCtrl.jumpToItem(_minute);
    }
    if (!_is24h && _periodWheelCtrl.hasClients) {
      _periodWheelCtrl.jumpToItem(_isPm ? 1 : 0);
    }
  }

  void _setHour24(int h24) {
    setState(() {
      _hour24 = h24.clamp(0, 23);
    });
  }

  void _setHour12(int h12, {bool? pm}) {
    final targetPm = pm ?? _isPm;
    final normalized = h12.clamp(1, 12);
    final next24 = (normalized % 12) + (targetPm ? 12 : 0);
    setState(() {
      _hour24 = next24;
    });
  }

  void _setMinute(int m) {
    setState(() {
      _minute = m.clamp(0, 59);
    });
  }

  void _switchMethod(TimeInputMethod next) {
    setState(() {
      _method = next;
      _selectingHours = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncControllers());
  }

  String _formatTime(int hour24, int minute) {
    return RoundingEngine.formatHourMinute(
      hour24,
      minute,
      use24Hour: _is24h,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = ClockyPalette.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    final previewRaw = DateTime(2026, 1, 1, _hour24, _minute);
    final previewAligned = widget.previewRoundingMinutes > 0
        ? RoundingEngine.align(previewRaw, widget.previewRoundingMinutes)
        : previewRaw;
    final showsRoundingNote = widget.previewRoundingMinutes > 0 &&
        (previewAligned.hour != previewRaw.hour ||
            previewAligned.minute != previewRaw.minute);

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: p.inkSecondary.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      showsRoundingNote
                          ? 'Selected ${_formatTime(_hour24, _minute)} → adjusts to ${_formatTime(previewAligned.hour, previewAligned.minute)}'
                          : 'Selected ${_formatTime(_hour24, _minute)}',
                      style: TextStyle(
                        fontSize: 12,
                        color: showsRoundingNote
                            ? p.accentStrong
                            : p.inkSecondary,
                        fontWeight: FontWeight.w600,
                        fontFeatures: ClockyTheme.tabularFeatures,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Input method selector bar
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: p.ringTrack,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              children: TimeInputMethod.values.map((m) {
                final selected = _method == m;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => _switchMethod(m),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: selected ? p.peachAccent : Colors.transparent,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Center(
                        child: Text(
                          m.shortLabel,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: selected
                                ? p.peachAccentInk
                                : p.inkSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 18),
          // Active picker surface
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: switch (_method) {
              TimeInputMethod.wheel => _buildWheelPicker(p),
              TimeInputMethod.clock => _buildClockFacePicker(p),
              TimeInputMethod.typed => _buildTypedPicker(p),
            },
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: BorderlessPillButton(
                  label: 'Cancel',
                  backgroundColor: p.ringTrack,
                  foregroundColor: p.inkPrimary,
                  expanded: true,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: BorderlessPillButton(
                  label: 'Set ${_formatTime(_hour24, _minute)}',
                  icon: Icons.check_rounded,
                  expanded: true,
                  onPressed: () {
                    Navigator.of(context).pop(
                      TimeOfDay(hour: _hour24, minute: _minute),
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

  Widget _buildWheelPicker(ClockyPalette p) {
    final hourCount = _is24h ? 24 : 12;
    return SizedBox(
      key: const ValueKey('wheel_picker'),
      height: 196,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            height: 44,
            margin: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: p.peachAccent.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          Row(
            children: [
              // Hour (00..23 in 24h mode, 1..12 in 12h mode)
              Expanded(
                child: ListWheelScrollView.useDelegate(
                  controller: _hourWheelCtrl,
                  itemExtent: 42,
                  perspective: 0.003,
                  diameterRatio: 1.5,
                  physics: const FixedExtentScrollPhysics(),
                  onSelectedItemChanged: (idx) {
                    if (_is24h) {
                      _setHour24(idx % 24);
                    } else {
                      _setHour12((idx % 12) + 1);
                    }
                  },
                  childDelegate: ListWheelChildLoopingListDelegate(
                    children: List.generate(hourCount, (i) {
                      final label =
                          _is24h ? i.toString().padLeft(2, '0') : '${i + 1}';
                      return Center(
                        child: Text(
                          label,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: p.inkPrimary,
                            fontFeatures: ClockyTheme.tabularFeatures,
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ),
              Text(
                ':',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: p.inkSecondary,
                ),
              ),
              // Minute 00..59
              Expanded(
                child: ListWheelScrollView.useDelegate(
                  controller: _minuteWheelCtrl,
                  itemExtent: 42,
                  perspective: 0.003,
                  diameterRatio: 1.5,
                  physics: const FixedExtentScrollPhysics(),
                  onSelectedItemChanged: (idx) => _setMinute(idx % 60),
                  childDelegate: ListWheelChildLoopingListDelegate(
                    children: List.generate(60, (i) {
                      return Center(
                        child: Text(
                          i.toString().padLeft(2, '0'),
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: p.inkPrimary,
                            fontFeatures: ClockyTheme.tabularFeatures,
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ),
              // AM / PM (only in 12-hour mode)
              if (!_is24h)
                Expanded(
                  child: ListWheelScrollView(
                    controller: _periodWheelCtrl,
                    itemExtent: 42,
                    perspective: 0.003,
                    diameterRatio: 1.5,
                    physics: const FixedExtentScrollPhysics(),
                    onSelectedItemChanged: (idx) {
                      _setHour12(_hour12, pm: idx == 1);
                    },
                    children: ['AM', 'PM'].map((label) {
                      return Center(
                        child: Text(
                          label,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: p.accentStrong,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildClockFacePicker(ClockyPalette p) {
    final hourDisplay = _is24h
        ? _hour24.toString().padLeft(2, '0')
        : _hour12.toString().padLeft(2, '0');

    return Column(
      key: const ValueKey('clock_face_picker'),
      mainAxisSize: MainAxisSize.min,
      children: [
        // Digital readout pills to toggle Hour vs Minute (+ AM/PM in 12h mode)
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _DialPartPill(
              text: hourDisplay,
              selected: _selectingHours,
              onTap: () => setState(() => _selectingHours = true),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                ':',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  color: p.inkSecondary,
                ),
              ),
            ),
            _DialPartPill(
              text: _minute.toString().padLeft(2, '0'),
              selected: !_selectingHours,
              onTap: () => setState(() => _selectingHours = false),
            ),
            if (!_is24h) ...[
              const SizedBox(width: 14),
              Column(
                children: [
                  _PeriodMiniPill(
                    label: 'AM',
                    selected: !_isPm,
                    onTap: () => _setHour12(_hour12, pm: false),
                  ),
                  const SizedBox(height: 6),
                  _PeriodMiniPill(
                    label: 'PM',
                    selected: _isPm,
                    onTap: () => _setHour12(_hour12, pm: true),
                  ),
                ],
              ),
            ],
          ],
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: _is24h ? 244 : 224,
          height: _is24h ? 244 : 224,
          child: _InteractiveClockDial(
            use24Hour: _is24h,
            selectingHours: _selectingHours,
            selectedValue: _selectingHours
                ? (_is24h ? _hour24 : _hour12)
                : _minute,
            onChanged: (val, isEnd) {
              if (_selectingHours) {
                if (_is24h) {
                  _setHour24(val);
                } else {
                  _setHour12(val);
                }
                if (isEnd) {
                  setState(() => _selectingHours = false);
                }
              } else {
                _setMinute(val);
              }
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTypedPicker(ClockyPalette p) {
    return Padding(
      key: const ValueKey('typed_picker'),
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 84,
                child: TextField(
                  key: const Key('typed_hour_field'),
                  controller: _hourTextCtrl,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(2),
                  ],
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: p.inkPrimary,
                    fontFeatures: ClockyTheme.tabularFeatures,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Hour',
                    labelStyle: TextStyle(color: p.inkSecondary, fontSize: 12),
                    filled: true,
                    fillColor: p.ringTrack,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  onChanged: (val) {
                    final parsed = int.tryParse(val);
                    if (parsed == null) return;
                    if (_is24h) {
                      if (parsed >= 0 && parsed <= 23) {
                        _setHour24(parsed);
                      }
                    } else if (parsed >= 1 && parsed <= 12) {
                      _setHour12(parsed);
                    }
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text(
                  ':',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: p.inkSecondary,
                  ),
                ),
              ),
              SizedBox(
                width: 84,
                child: TextField(
                  key: const Key('typed_minute_field'),
                  controller: _minuteTextCtrl,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(2),
                  ],
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: p.inkPrimary,
                    fontFeatures: ClockyTheme.tabularFeatures,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Min',
                    labelStyle: TextStyle(color: p.inkSecondary, fontSize: 12),
                    filled: true,
                    fillColor: p.ringTrack,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  onChanged: (val) {
                    final parsed = int.tryParse(val);
                    if (parsed != null && parsed >= 0 && parsed <= 59) {
                      _setMinute(parsed);
                    }
                  },
                ),
              ),
              if (!_is24h) ...[
                const SizedBox(width: 14),
                Column(
                  children: [
                    _PeriodMiniPill(
                      label: 'AM',
                      selected: !_isPm,
                      onTap: () => _setHour12(_hour12, pm: false),
                    ),
                    const SizedBox(height: 8),
                    _PeriodMiniPill(
                      label: 'PM',
                      selected: _isPm,
                      onTap: () => _setHour12(_hour12, pm: true),
                    ),
                  ],
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          Text(
            _is24h
                ? 'Enter hours (00–23) and minutes (00–59)'
                : 'Enter hours (1–12) and minutes (00–59)',
            style: TextStyle(fontSize: 12, color: p.inkSecondary),
          ),
        ],
      ),
    );
  }
}

class _DialPartPill extends StatelessWidget {
  const _DialPartPill({
    required this.text,
    required this.selected,
    required this.onTap,
  });

  final String text;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = ClockyPalette.of(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? p.peachAccent : p.ringTrack,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            color: selected ? p.peachAccentInk : p.inkPrimary,
            fontFeatures: ClockyTheme.tabularFeatures,
          ),
        ),
      ),
    );
  }
}

class _PeriodMiniPill extends StatelessWidget {
  const _PeriodMiniPill({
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
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? p.lavenderAccent : p.ringTrack,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: selected ? p.peachAccentInk : p.inkSecondary,
          ),
        ),
      ),
    );
  }
}

class _InteractiveClockDial extends StatelessWidget {
  const _InteractiveClockDial({
    required this.use24Hour,
    required this.selectingHours,
    required this.selectedValue,
    required this.onChanged,
  });

  final bool use24Hour;
  final bool selectingHours;
  final int selectedValue;
  final void Function(int value, bool isEnd) onChanged;

  void _handlePointer(Offset localPos, Size size, {required bool isEnd}) {
    final center = Offset(size.width / 2, size.height / 2);
    final dx = localPos.dx - center.dx;
    final dy = localPos.dy - center.dy;
    final dist = math.sqrt(dx * dx + dy * dy);
    final radius = size.width / 2;

    var angle = math.atan2(dy, dx) + math.pi / 2;
    if (angle < 0) angle += 2 * math.pi;

    if (selectingHours) {
      final step = (angle / (2 * math.pi) * 12).round() % 12;
      if (use24Hour) {
        // Outer ring = 00, 13..23; Inner ring = 12, 1..11 (Android Material 24h standard)
        final isInnerRing = dist < radius * 0.65;
        final hour24 = isInnerRing
            ? (step == 0 ? 12 : step)
            : (step == 0 ? 0 : step + 12);
        onChanged(hour24, isEnd);
      } else {
        final hour12 = step == 0 ? 12 : step;
        onChanged(hour12, isEnd);
      }
    } else {
      final minute = (angle / (2 * math.pi) * 60).round() % 60;
      onChanged(minute, isEnd);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = ClockyPalette.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        return GestureDetector(
          onPanUpdate: (d) =>
              _handlePointer(d.localPosition, size, isEnd: false),
          onPanEnd: (_) => onChanged(selectedValue, true),
          onTapUp: (d) => _handlePointer(d.localPosition, size, isEnd: true),
          child: CustomPaint(
            size: size,
            painter: _ClockDialPainter(
              use24Hour: use24Hour,
              selectingHours: selectingHours,
              selectedValue: selectedValue,
              palette: p,
            ),
          ),
        );
      },
    );
  }
}

class _ClockDialPainter extends CustomPainter {
  const _ClockDialPainter({
    required this.use24Hour,
    required this.selectingHours,
    required this.selectedValue,
    required this.palette,
  });

  final bool use24Hour;
  final bool selectingHours;
  final int selectedValue;
  final ClockyPalette palette;

  bool get _isSelectedInner =>
      use24Hour && selectingHours && selectedValue >= 1 && selectedValue <= 12;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final outerLabelRadius = radius - 24;
    final innerLabelRadius = radius - 58;

    // Dial background circle
    canvas.drawCircle(
      center,
      radius,
      Paint()..color = palette.ringTrack,
    );

    // Hand angle & tip radius
    final fraction = selectingHours
        ? (selectedValue % 12) / 12.0
        : selectedValue / 60.0;
    final angle = fraction * 2 * math.pi - math.pi / 2;
    final activeRadius = _isSelectedInner ? innerLabelRadius : outerLabelRadius;
    final tip = Offset(
      center.dx + math.cos(angle) * activeRadius,
      center.dy + math.sin(angle) * activeRadius,
    );

    // Hand line
    canvas.drawLine(
      center,
      tip,
      Paint()
        ..color = palette.peachAccent
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(center, 4.5, Paint()..color = palette.peachAccent);
    canvas.drawCircle(
      tip,
      _isSelectedInner ? 15.5 : 17.5,
      Paint()..color = palette.peachAccent,
    );

    // Outer ring labels
    for (var i = 0; i < 12; i++) {
      final int numVal;
      final String text;
      if (selectingHours && use24Hour) {
        numVal = i == 0 ? 0 : i + 12;
        text = numVal.toString().padLeft(2, '0');
      } else if (selectingHours) {
        numVal = i == 0 ? 12 : i;
        text = '$numVal';
      } else {
        numVal = i * 5;
        text = numVal.toString().padLeft(2, '0');
      }

      final numAngle = (i / 12.0) * 2 * math.pi - math.pi / 2;
      final pos = Offset(
        center.dx + math.cos(numAngle) * outerLabelRadius,
        center.dy + math.sin(numAngle) * outerLabelRadius,
      );
      final isSelected = selectedValue == numVal;
      _paintLabel(
        canvas,
        pos,
        text,
        fontSize: 13,
        isSelected: isSelected,
        muted: false,
      );
    }

    // Inner ring labels for 24-hour mode (12, 1..11)
    if (use24Hour && selectingHours) {
      for (var i = 0; i < 12; i++) {
        final numVal = i == 0 ? 12 : i;
        final numAngle = (i / 12.0) * 2 * math.pi - math.pi / 2;
        final pos = Offset(
          center.dx + math.cos(numAngle) * innerLabelRadius,
          center.dy + math.sin(numAngle) * innerLabelRadius,
        );
        final isSelected = selectedValue == numVal;
        _paintLabel(
          canvas,
          pos,
          '$numVal',
          fontSize: 11.5,
          isSelected: isSelected,
          muted: !isSelected,
        );
      }
    }
  }

  void _paintLabel(
    Canvas canvas,
    Offset pos,
    String text, {
    required double fontSize,
    required bool isSelected,
    required bool muted,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
          color: isSelected
              ? palette.peachAccentInk
              : (muted ? palette.inkSecondary : palette.inkPrimary),
          fontFeatures: ClockyTheme.tabularFeatures,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, pos - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _ClockDialPainter oldDelegate) {
    return oldDelegate.use24Hour != use24Hour ||
        oldDelegate.selectingHours != selectingHours ||
        oldDelegate.selectedValue != selectedValue ||
        oldDelegate.palette != palette;
  }
}
