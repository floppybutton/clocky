class ShiftEntry {
  const ShiftEntry({
    required this.id,
    required this.rawClockIn,
    required this.alignedClockIn,
    this.clockInOverridden = false,
    this.rawClockOut,
    this.alignedClockOut,
    this.clockOutOverridden = false,
    this.note = '',
  });

  final String id;
  final DateTime rawClockIn;
  final DateTime alignedClockIn;
  final bool clockInOverridden;
  final DateTime? rawClockOut;
  final DateTime? alignedClockOut;
  final bool clockOutOverridden;
  final String note;

  bool get isActive => rawClockOut == null;

  /// Effective aligned duration for completed shifts, or live aligned progress
  /// when still clocked in (clamped >= 0 so rounding slightly ahead never goes negative).
  Duration alignedDurationAt(DateTime now) {
    final end = alignedClockOut ?? now;
    final diff = end.difference(alignedClockIn);
    return diff.isNegative ? Duration.zero : diff;
  }

  /// Real-time elapsed stopwatch since the raw clock-in punch.
  Duration liveElapsedAt(DateTime now) {
    final end = rawClockOut ?? now;
    final diff = end.difference(rawClockIn);
    return diff.isNegative ? Duration.zero : diff;
  }

  /// Whether the raw and aligned clock-in differ by at least 1 minute.
  bool get clockInDiffersFromRaw =>
      rawClockIn.hour != alignedClockIn.hour ||
      rawClockIn.minute != alignedClockIn.minute ||
      rawClockIn.day != alignedClockIn.day;

  bool get clockOutDiffersFromRaw {
    final raw = rawClockOut;
    final aligned = alignedClockOut;
    if (raw == null || aligned == null) return false;
    return raw.hour != aligned.hour ||
        raw.minute != aligned.minute ||
        raw.day != aligned.day;
  }

  ShiftEntry copyWith({
    String? id,
    DateTime? rawClockIn,
    DateTime? alignedClockIn,
    bool? clockInOverridden,
    DateTime? rawClockOut,
    DateTime? alignedClockOut,
    bool? clockOutOverridden,
    bool clearClockOut = false,
    String? note,
  }) {
    return ShiftEntry(
      id: id ?? this.id,
      rawClockIn: rawClockIn ?? this.rawClockIn,
      alignedClockIn: alignedClockIn ?? this.alignedClockIn,
      clockInOverridden: clockInOverridden ?? this.clockInOverridden,
      rawClockOut: clearClockOut ? null : (rawClockOut ?? this.rawClockOut),
      alignedClockOut:
          clearClockOut ? null : (alignedClockOut ?? this.alignedClockOut),
      clockOutOverridden: clearClockOut
          ? false
          : (clockOutOverridden ?? this.clockOutOverridden),
      note: note ?? this.note,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'raw_clock_in': rawClockIn.millisecondsSinceEpoch,
      'aligned_clock_in': alignedClockIn.millisecondsSinceEpoch,
      'clock_in_overridden': clockInOverridden ? 1 : 0,
      'raw_clock_out': rawClockOut?.millisecondsSinceEpoch,
      'aligned_clock_out': alignedClockOut?.millisecondsSinceEpoch,
      'clock_out_overridden': clockOutOverridden ? 1 : 0,
      'note': note,
    };
  }

  factory ShiftEntry.fromMap(Map<String, Object?> map) {
    final rawOutMs = map['raw_clock_out'] as int?;
    final alignedOutMs = map['aligned_clock_out'] as int?;
    return ShiftEntry(
      id: map['id'] as String,
      rawClockIn: DateTime.fromMillisecondsSinceEpoch(
        map['raw_clock_in'] as int,
      ),
      alignedClockIn: DateTime.fromMillisecondsSinceEpoch(
        map['aligned_clock_in'] as int,
      ),
      clockInOverridden: (map['clock_in_overridden'] as int? ?? 0) == 1,
      rawClockOut: rawOutMs == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(rawOutMs),
      alignedClockOut: alignedOutMs == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(alignedOutMs),
      clockOutOverridden: (map['clock_out_overridden'] as int? ?? 0) == 1,
      note: map['note'] as String? ?? '',
    );
  }
}
