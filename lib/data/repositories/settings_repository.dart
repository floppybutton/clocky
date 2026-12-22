import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_settings.dart';

abstract class SettingsRepository {
  Future<AppSettings> load();
  Future<void> save(AppSettings settings);
}

class SharedPrefsSettingsRepository implements SettingsRepository {
  static const _kDefaultWeeklyTarget = 'default_weekly_target_min';
  static const _kWeekStartDay = 'week_start_day';
  static const _kDailyGoalMode = 'daily_goal_mode';
  static const _kFixedDailyTarget = 'fixed_daily_target_min';
  static const _kWorkdays = 'workdays';
  static const _kDefaultRounding = 'default_rounding_min';
  static const _kShowRaw = 'show_raw_timestamps';
  static const _kTimeInputMethod = 'time_input_method';
  static const _kThemePref = 'theme_preference';
  static const _kNotifEnabled = 'notif_enabled';
  static const _kNotifElapsed = 'notif_show_elapsed';
  static const _kNotifDaily = 'notif_show_daily_remaining';
  static const _kNotifWeekly = 'notif_show_weekly_remaining';

  @override
  Future<AppSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    final workdaysRaw = prefs.getStringList(_kWorkdays);
    final workdays = workdaysRaw == null
        ? const [1, 2, 3, 4, 5]
        : workdaysRaw.map(int.parse).toList();

    return AppSettings(
      defaultWeeklyTargetMinutes:
          prefs.getInt(_kDefaultWeeklyTarget) ?? 40 * 60,
      weekStartDay: prefs.getInt(_kWeekStartDay) ?? DateTime.monday,
      dailyGoalMode: DailyGoalMode.fromName(prefs.getString(_kDailyGoalMode)),
      fixedDailyTargetMinutes: prefs.getInt(_kFixedDailyTarget) ?? 8 * 60,
      workdays: workdays.isEmpty ? const [1, 2, 3, 4, 5] : workdays,
      defaultRoundingMinutes: prefs.getInt(_kDefaultRounding) ?? 6,
      showRawTimestamps: prefs.getBool(_kShowRaw) ?? true,
      timeInputMethod:
          TimeInputMethod.fromName(prefs.getString(_kTimeInputMethod)),
      themePreference:
          AppThemePreference.fromName(prefs.getString(_kThemePref)),
      ongoingNotificationEnabled: prefs.getBool(_kNotifEnabled) ?? true,
      notifShowElapsed: prefs.getBool(_kNotifElapsed) ?? true,
      notifShowDailyRemaining: prefs.getBool(_kNotifDaily) ?? true,
      notifShowWeeklyRemaining: prefs.getBool(_kNotifWeekly) ?? true,
    );
  }

  @override
  Future<void> save(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(
      _kDefaultWeeklyTarget,
      settings.defaultWeeklyTargetMinutes,
    );
    await prefs.setInt(_kWeekStartDay, settings.weekStartDay);
    await prefs.setString(_kDailyGoalMode, settings.dailyGoalMode.name);
    await prefs.setInt(_kFixedDailyTarget, settings.fixedDailyTargetMinutes);
    await prefs.setStringList(
      _kWorkdays,
      settings.workdays.map((d) => d.toString()).toList(),
    );
    await prefs.setInt(_kDefaultRounding, settings.defaultRoundingMinutes);
    await prefs.setBool(_kShowRaw, settings.showRawTimestamps);
    await prefs.setString(_kTimeInputMethod, settings.timeInputMethod.name);
    await prefs.setString(_kThemePref, settings.themePreference.name);
    await prefs.setBool(_kNotifEnabled, settings.ongoingNotificationEnabled);
    await prefs.setBool(_kNotifElapsed, settings.notifShowElapsed);
    await prefs.setBool(_kNotifDaily, settings.notifShowDailyRemaining);
    await prefs.setBool(_kNotifWeekly, settings.notifShowWeeklyRemaining);
  }
}

class InMemorySettingsRepository implements SettingsRepository {
  InMemorySettingsRepository({AppSettings? initial})
      : _settings = initial ?? const AppSettings();

  AppSettings _settings;

  @override
  Future<AppSettings> load() async => _settings;

  @override
  Future<void> save(AppSettings settings) async {
    _settings = settings;
  }
}
