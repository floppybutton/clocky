import 'package:material_ui/material_ui.dart';

enum TimeInputMethod {
  wheel,
  clock,
  typed;

  String get label {
    switch (this) {
      case TimeInputMethod.wheel:
        return 'Rolling Wheel';
      case TimeInputMethod.clock:
        return 'Clock Face';
      case TimeInputMethod.typed:
        return 'Typed Entry';
    }
  }

  String get shortLabel {
    switch (this) {
      case TimeInputMethod.wheel:
        return 'Wheel';
      case TimeInputMethod.clock:
        return 'Clock';
      case TimeInputMethod.typed:
        return 'Typed';
    }
  }

  static TimeInputMethod fromName(String? value) {
    return TimeInputMethod.values.firstWhere(
      (e) => e.name == value,
      orElse: () => TimeInputMethod.wheel,
    );
  }
}

enum DailyGoalMode {
  fixed,
  autoPaced;

  String get label {
    switch (this) {
      case DailyGoalMode.fixed:
        return 'Fixed Daily Target';
      case DailyGoalMode.autoPaced:
        return 'Auto-Paced (Weekly Split)';
    }
  }

  static DailyGoalMode fromName(String? value) {
    return DailyGoalMode.values.firstWhere(
      (e) => e.name == value,
      orElse: () => DailyGoalMode.fixed,
    );
  }
}

enum AppThemePreference {
  system,
  dark,
  light;

  ThemeMode get themeMode {
    switch (this) {
      case AppThemePreference.system:
        return ThemeMode.system;
      case AppThemePreference.dark:
        return ThemeMode.dark;
      case AppThemePreference.light:
        return ThemeMode.light;
    }
  }

  String get label {
    switch (this) {
      case AppThemePreference.system:
        return 'System';
      case AppThemePreference.dark:
        return 'Twilight (Dark)';
      case AppThemePreference.light:
        return 'Morning Mist (Light)';
    }
  }

  static AppThemePreference fromName(String? value) {
    return AppThemePreference.values.firstWhere(
      (e) => e.name == value,
      orElse: () => AppThemePreference.dark,
    );
  }
}

class AppSettings {
  const AppSettings({
    this.defaultWeeklyTargetMinutes = 40 * 60,
    this.weekStartDay = DateTime.monday,
    this.dailyGoalMode = DailyGoalMode.fixed,
    this.fixedDailyTargetMinutes = 8 * 60,
    this.workdays = const [
      DateTime.monday,
      DateTime.tuesday,
      DateTime.wednesday,
      DateTime.thursday,
      DateTime.friday,
    ],
    this.defaultRoundingMinutes = 6,
    this.showRawTimestamps = true,
    this.timeInputMethod = TimeInputMethod.wheel,
    this.themePreference = AppThemePreference.dark,
    this.ongoingNotificationEnabled = true,
    this.notifShowElapsed = true,
    this.notifShowDailyRemaining = true,
    this.notifShowWeeklyRemaining = true,
  });

  /// Default weekly target in minutes (2400 = 40h).
  final int defaultWeeklyTargetMinutes;

  /// Day of week the workweek starts (1 = Monday .. 7 = Sunday).
  final int weekStartDay;

  /// Fixed daily hours or auto-paced from remaining weekly hours.
  final DailyGoalMode dailyGoalMode;

  /// Fixed daily target in minutes (480 = 8h).
  final int fixedDailyTargetMinutes;

  /// Standard scheduled workdays (1 = Mon .. 7 = Sun), used for auto-paced daily quota.
  final List<int> workdays;

  /// Standard rounding increment in minutes. 6 = 0.1h, 0 = exact (no rounding).
  final int defaultRoundingMinutes;

  /// Whether to show the subtle raw timestamp alongside the aligned time.
  final bool showRawTimestamps;

  /// Preferred picker when editing time cards.
  final TimeInputMethod timeInputMethod;

  /// Light / Dark / System theme.
  final AppThemePreference themePreference;

  /// Show persistent notification shade while clocked in.
  final bool ongoingNotificationEnabled;
  final bool notifShowElapsed;
  final bool notifShowDailyRemaining;
  final bool notifShowWeeklyRemaining;

  static const List<int> supportedRoundingIncrements = [0, 5, 6, 10, 15];

  AppSettings copyWith({
    int? defaultWeeklyTargetMinutes,
    int? weekStartDay,
    DailyGoalMode? dailyGoalMode,
    int? fixedDailyTargetMinutes,
    List<int>? workdays,
    int? defaultRoundingMinutes,
    bool? showRawTimestamps,
    TimeInputMethod? timeInputMethod,
    AppThemePreference? themePreference,
    bool? ongoingNotificationEnabled,
    bool? notifShowElapsed,
    bool? notifShowDailyRemaining,
    bool? notifShowWeeklyRemaining,
  }) {
    return AppSettings(
      defaultWeeklyTargetMinutes:
          defaultWeeklyTargetMinutes ?? this.defaultWeeklyTargetMinutes,
      weekStartDay: weekStartDay ?? this.weekStartDay,
      dailyGoalMode: dailyGoalMode ?? this.dailyGoalMode,
      fixedDailyTargetMinutes:
          fixedDailyTargetMinutes ?? this.fixedDailyTargetMinutes,
      workdays: workdays ?? this.workdays,
      defaultRoundingMinutes:
          defaultRoundingMinutes ?? this.defaultRoundingMinutes,
      showRawTimestamps: showRawTimestamps ?? this.showRawTimestamps,
      timeInputMethod: timeInputMethod ?? this.timeInputMethod,
      themePreference: themePreference ?? this.themePreference,
      ongoingNotificationEnabled:
          ongoingNotificationEnabled ?? this.ongoingNotificationEnabled,
      notifShowElapsed: notifShowElapsed ?? this.notifShowElapsed,
      notifShowDailyRemaining:
          notifShowDailyRemaining ?? this.notifShowDailyRemaining,
      notifShowWeeklyRemaining:
          notifShowWeeklyRemaining ?? this.notifShowWeeklyRemaining,
    );
  }
}
