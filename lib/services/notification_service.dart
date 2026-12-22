import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../core/time/rounding_engine.dart';
import '../core/time/week_calculator.dart';
import '../data/models/app_settings.dart';
import '../data/models/shift_entry.dart';

typedef NotificationActionCallback = Future<void> Function(String actionId);

abstract class ClockyNotificationService {
  Future<void> init({NotificationActionCallback? onAction});
  Future<void> syncOngoingShift({
    required ShiftEntry? activeShift,
    required DashboardMetrics metrics,
    required AppSettings settings,
    required DateTime now,
  });
  Future<void> clear();
}

class LocalClockyNotificationService implements ClockyNotificationService {
  static const int _ongoingNotificationId = 1001;
  static const String _channelId = 'clocky_active_shift';
  static const String _channelName = 'Active Shift Status';
  static const String actionClockOut = 'clock_out';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  NotificationActionCallback? _onAction;

  @override
  Future<void> init({NotificationActionCallback? onAction}) async {
    _onAction = onAction;
    if (_initialized || kIsWeb) return;

    try {
      const androidInit = AndroidInitializationSettings('ic_stat_clocky');
      const iosInit = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      const initSettings = InitializationSettings(
        android: androidInit,
        iOS: iosInit,
      );

      await _plugin.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: (response) async {
          final actionId = response.actionId;
          if (actionId != null && actionId.isNotEmpty) {
            await _onAction?.call(actionId);
          }
        },
      );

      // Request Android 13+ runtime notification permission when available.
      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.requestNotificationsPermission();

      _initialized = true;
    } catch (_) {
      // Silently ignore on unsupported platforms (e.g., unit tests / desktop).
    }
  }

  @override
  Future<void> syncOngoingShift({
    required ShiftEntry? activeShift,
    required DashboardMetrics metrics,
    required AppSettings settings,
    required DateTime now,
  }) async {
    if (!_initialized || kIsWeb) return;

    if (activeShift == null || !settings.ongoingNotificationEnabled) {
      await clear();
      return;
    }

    final use24h = PlatformDispatcher.instance.alwaysUse24HourFormat;
    final alignedInStr = RoundingEngine.formatClockTime(
      activeShift.alignedClockIn,
      use24Hour: use24h,
    );
    final title = 'Clocked In · Since $alignedInStr';

    final parts = <String>[];
    if (settings.notifShowElapsed) {
      final elapsed = activeShift.liveElapsedAt(now);
      parts.add('Shift ${RoundingEngine.formatHm(elapsed)}');
    }
    if (settings.notifShowDailyRemaining) {
      if (metrics.isDailyGoalMet) {
        parts.add('Day goal met');
      } else {
        parts.add('${RoundingEngine.formatHm(metrics.dailyRemaining)} left today');
      }
    }
    if (settings.notifShowWeeklyRemaining) {
      if (metrics.isWeeklyGoalMet) {
        parts.add(
          metrics.weeklyOvertime.inMinutes > 0
              ? '+${RoundingEngine.formatHm(metrics.weeklyOvertime)} week OT'
              : 'Week goal met',
        );
      } else {
        parts.add('${RoundingEngine.formatHm(metrics.weeklyRemaining)} left this week');
      }
    }

    final body = parts.isEmpty
        ? 'Tracking work hours (${RoundingEngine.shortIncrementLabel(settings.defaultRoundingMinutes)})'
        : parts.join('  •  ');

    final androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription:
          'Shows live clocked-in status and remaining daily or weekly hours.',
      icon: 'ic_stat_clocky',
      importance: Importance.low,
      priority: Priority.low,
      ongoing: true,
      autoCancel: false,
      onlyAlertOnce: true,
      showWhen: true,
      when: activeShift.rawClockIn.millisecondsSinceEpoch,
      usesChronometer: true,
      styleInformation: BigTextStyleInformation(body),
      actions: const <AndroidNotificationAction>[
        AndroidNotificationAction(
          actionClockOut,
          'Clock Out',
          showsUserInterface: true,
        ),
      ],
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: false,
      presentBadge: false,
      presentSound: false,
    );

    try {
      await _plugin.show(
        id: _ongoingNotificationId,
        title: title,
        body: body,
        notificationDetails: NotificationDetails(
          android: androidDetails,
          iOS: iosDetails,
        ),
      );
    } catch (_) {
      // Ignore platform errors outside mobile runtime.
    }
  }

  @override
  Future<void> clear() async {
    if (!_initialized || kIsWeb) return;
    try {
      await _plugin.cancel(id: _ongoingNotificationId);
    } catch (_) {}
  }
}

class NoopNotificationService implements ClockyNotificationService {
  @override
  Future<void> init({NotificationActionCallback? onAction}) async {}

  @override
  Future<void> syncOngoingShift({
    required ShiftEntry? activeShift,
    required DashboardMetrics metrics,
    required AppSettings settings,
    required DateTime now,
  }) async {}

  @override
  Future<void> clear() async {}
}
