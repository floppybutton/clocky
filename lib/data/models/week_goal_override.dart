class WeekGoalOverride {
  const WeekGoalOverride({
    required this.weekStartIso,
    required this.targetMinutes,
    this.label = '',
  });

  /// Local calendar date of the workweek start formatted as YYYY-MM-DD.
  final String weekStartIso;

  /// Custom target for this specific week in minutes (e.g. 1920 = 32h).
  final int targetMinutes;

  /// Optional reason/tag (e.g., "Holiday Week", "PTO Friday").
  final String label;

  WeekGoalOverride copyWith({
    String? weekStartIso,
    int? targetMinutes,
    String? label,
  }) {
    return WeekGoalOverride(
      weekStartIso: weekStartIso ?? this.weekStartIso,
      targetMinutes: targetMinutes ?? this.targetMinutes,
      label: label ?? this.label,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'week_start_iso': weekStartIso,
      'target_minutes': targetMinutes,
      'label': label,
    };
  }

  factory WeekGoalOverride.fromMap(Map<String, Object?> map) {
    return WeekGoalOverride(
      weekStartIso: map['week_start_iso'] as String,
      targetMinutes: map['target_minutes'] as int,
      label: map['label'] as String? ?? '',
    );
  }
}
