import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

import '../core/time/rounding_engine.dart';
import '../core/time/week_calculator.dart';
import '../data/models/shift_entry.dart';

abstract class ClockyWidgetSyncService {
  Future<void> init({Future<void> Function(Uri? uri)? onWidgetClick});
  Future<void> sync({
    required ShiftEntry? activeShift,
    required DashboardMetrics metrics,
    required DateTime now,
  });
}

class HomeWidgetSyncService implements ClockyWidgetSyncService {
  static const String androidProviderName = 'ClockyWidgetProvider';

  @override
  Future<void> init({Future<void> Function(Uri? uri)? onWidgetClick}) async {
    if (kIsWeb) return;
    try {
      final initialUri = await HomeWidget.initiallyLaunchedFromHomeWidget();
      if (initialUri != null && onWidgetClick != null) {
        await onWidgetClick(initialUri);
      }
      if (onWidgetClick != null) {
        HomeWidget.widgetClicked.listen((uri) {
          onWidgetClick(uri);
        });
      }
    } catch (_) {
      // Ignore on unsupported platforms.
    }
  }

  @override
  Future<void> sync({
    required ShiftEntry? activeShift,
    required DashboardMetrics metrics,
    required DateTime now,
  }) async {
    if (kIsWeb) return;
    try {
      final isClockedIn = activeShift != null;
      final use24h = PlatformDispatcher.instance.alwaysUse24HourFormat;

      final statusLabel = isClockedIn
          ? 'Clocked In · ${RoundingEngine.formatClockTime(activeShift.alignedClockIn, use24Hour: use24h)}'
          : 'Off the Clock';
      final todayLabel =
          '${RoundingEngine.formatHm(metrics.dailyWorked)} / ${RoundingEngine.formatHm(metrics.dailyTarget)}';
      final weekRemainingLabel = metrics.isWeeklyGoalMet
          ? (metrics.weeklyOvertime.inMinutes > 0
              ? '+${RoundingEngine.formatHm(metrics.weeklyOvertime)} OT'
              : 'Goal Met')
          : '${RoundingEngine.formatHm(metrics.weeklyRemaining)} left';
      final dailyPct = (metrics.dailyProgress * 100).round();
      final weeklyPct = (metrics.weeklyProgress * 100).round();

      await Future.wait([
        HomeWidget.saveWidgetData<bool>('is_clocked_in', isClockedIn),
        HomeWidget.saveWidgetData<String>('status_label', statusLabel),
        HomeWidget.saveWidgetData<String>('today_label', todayLabel),
        HomeWidget.saveWidgetData<String>(
          'week_remaining_label',
          weekRemainingLabel,
        ),
        HomeWidget.saveWidgetData<int>('daily_pct', dailyPct),
        HomeWidget.saveWidgetData<int>('weekly_pct', weeklyPct),
        HomeWidget.saveWidgetData<String>(
          'action_label',
          isClockedIn ? 'Clock Out' : 'Clock In',
        ),
      ]);

      await HomeWidget.updateWidget(androidName: androidProviderName);
    } catch (_) {
      // Safe no-op when running on desktop/tests without Android widget host.
    }
  }
}

class NoopWidgetSyncService implements ClockyWidgetSyncService {
  @override
  Future<void> init({Future<void> Function(Uri? uri)? onWidgetClick}) async {}

  @override
  Future<void> sync({
    required ShiftEntry? activeShift,
    required DashboardMetrics metrics,
    required DateTime now,
  }) async {}
}
