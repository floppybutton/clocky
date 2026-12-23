import 'dart:convert';

import '../../data/models/app_settings.dart';
import '../../data/models/shift_entry.dart';
import '../../data/models/week_goal_override.dart';
import '../time/rounding_engine.dart';

enum PolicyDetectionSource {
  none,
  embedded,
  inferred,
}

class CsvPolicyPayload {
  const CsvPolicyPayload({
    required this.settings,
    this.weekGoals = const [],
    this.source = PolicyDetectionSource.embedded,
    this.highlights = const [],
  });

  final AppSettings settings;
  final List<WeekGoalOverride> weekGoals;
  final PolicyDetectionSource source;
  final List<String> highlights;
}

class CsvPolicyCodec {
  const CsvPolicyCodec._();

  static const String markerV1 = '#CLOCKY_POLICY_V1';

  /// Encodes [AppSettings] and optional [WeekGoalOverride]s into a compact,
  /// URL-safe base64 token that safely lives inside a CSV cell without commas
  /// or quotes.
  static String encodeToken({
    required AppSettings settings,
    List<WeekGoalOverride> weekGoals = const [],
  }) {
    final sortedGoals = List<WeekGoalOverride>.from(weekGoals)
      ..sort((a, b) => a.weekStartIso.compareTo(b.weekStartIso));

    final map = <String, Object?>{
      'v': 1,
      's': <String, Object?>{
        'wt': settings.defaultWeeklyTargetMinutes,
        'ws': settings.weekStartDay,
        'dm': settings.dailyGoalMode.name,
        'dt': settings.fixedDailyTargetMinutes,
        'wd': settings.workdays,
        'rm': settings.defaultRoundingMinutes,
        'sr': settings.showRawTimestamps,
        'ti': settings.timeInputMethod.name,
        'th': settings.themePreference.name,
        'ne': settings.ongoingNotificationEnabled,
        'nel': settings.notifShowElapsed,
        'ndr': settings.notifShowDailyRemaining,
        'nwr': settings.notifShowWeeklyRemaining,
      },
      if (sortedGoals.isNotEmpty)
        'g': sortedGoals
            .map(
              (g) => <String, Object?>{
                'w': g.weekStartIso,
                'm': g.targetMinutes,
                if (g.label.isNotEmpty) 'l': g.label,
              },
            )
            .toList(),
    };

    final jsonBytes = utf8.encode(jsonEncode(map));
    return base64UrlEncode(jsonBytes);
  }

  /// Human-readable summary placed beside the encoded token in exported CSVs
  /// and displayed in the import preview sheet.
  static List<String> buildHighlights(
    AppSettings settings, {
    int weekGoalCount = 0,
  }) {
    final items = <String>[
      RoundingEngine.incrementLabel(settings.defaultRoundingMinutes),
      '${RoundingEngine.weekdayShort(settings.weekStartDay)} start',
      '${RoundingEngine.formatHm(Duration(minutes: settings.defaultWeeklyTargetMinutes))}/wk',
      settings.dailyGoalMode == DailyGoalMode.fixed
          ? 'Fixed ${RoundingEngine.formatHm(Duration(minutes: settings.fixedDailyTargetMinutes))}/day'
          : 'Auto-paced (${settings.workdays.length}d)',
      settings.timeInputMethod.label,
      settings.themePreference.label,
    ];
    if (weekGoalCount > 0) {
      items.add(
        weekGoalCount == 1
            ? '1 custom week goal'
            : '$weekGoalCount custom week goals',
      );
    }
    return items;
  }

  static String formatSummaryLine(
    AppSettings settings, {
    int weekGoalCount = 0,
  }) {
    final highlights = buildHighlights(
      settings,
      weekGoalCount: weekGoalCount,
    );
    return 'Clocky Policy: ${highlights.join(' | ')}';
  }

  /// Decodes a `#CLOCKY_POLICY_V1` token back into [CsvPolicyPayload].
  /// Returns `null` if the token is malformed or unsupported.
  static CsvPolicyPayload? decodeToken(
    String token, {
    AppSettings fallback = const AppSettings(),
  }) {
    try {
      final normalized = base64Url.normalize(token.trim());
      final jsonStr = utf8.decode(base64Url.decode(normalized));
      final decoded = jsonDecode(jsonStr);
      if (decoded is! Map<String, dynamic>) return null;

      final s = decoded['s'];
      if (s is! Map<String, dynamic>) return null;

      final roundingRaw = _asInt(s['rm']) ?? fallback.defaultRoundingMinutes;
      final rounding = AppSettings.supportedRoundingIncrements.contains(
        roundingRaw,
      )
          ? roundingRaw
          : fallback.defaultRoundingMinutes;

      final weekStartRaw = _asInt(s['ws']) ?? fallback.weekStartDay;
      final weekStart = weekStartRaw.clamp(DateTime.monday, DateTime.sunday);

      final weeklyTarget = (_asInt(s['wt']) ??
              fallback.defaultWeeklyTargetMinutes)
          .clamp(60, 100 * 60);

      final dailyTarget = (_asInt(s['dt']) ?? fallback.fixedDailyTargetMinutes)
          .clamp(60, 24 * 60);

      final workdaysList = <int>[];
      final rawWorkdays = s['wd'];
      if (rawWorkdays is List) {
        for (final item in rawWorkdays) {
          final day = _asInt(item);
          if (day != null &&
              day >= DateTime.monday &&
              day <= DateTime.sunday &&
              !workdaysList.contains(day)) {
            workdaysList.add(day);
          }
        }
        workdaysList.sort();
      }

      final settings = AppSettings(
        defaultWeeklyTargetMinutes: weeklyTarget,
        weekStartDay: weekStart,
        dailyGoalMode: DailyGoalMode.fromName(s['dm'] as String?),
        fixedDailyTargetMinutes: dailyTarget,
        workdays: workdaysList.isNotEmpty ? workdaysList : fallback.workdays,
        defaultRoundingMinutes: rounding,
        showRawTimestamps: s['sr'] is bool
            ? s['sr'] as bool
            : fallback.showRawTimestamps,
        timeInputMethod: TimeInputMethod.fromName(s['ti'] as String?),
        themePreference: AppThemePreference.fromName(s['th'] as String?),
        ongoingNotificationEnabled: s['ne'] is bool
            ? s['ne'] as bool
            : fallback.ongoingNotificationEnabled,
        notifShowElapsed: s['nel'] is bool
            ? s['nel'] as bool
            : fallback.notifShowElapsed,
        notifShowDailyRemaining: s['ndr'] is bool
            ? s['ndr'] as bool
            : fallback.notifShowDailyRemaining,
        notifShowWeeklyRemaining: s['nwr'] is bool
            ? s['nwr'] as bool
            : fallback.notifShowWeeklyRemaining,
      );

      final goals = <WeekGoalOverride>[];
      final rawGoals = decoded['g'];
      if (rawGoals is List) {
        for (final item in rawGoals) {
          if (item is! Map<String, dynamic>) continue;
          final iso = item['w'] as String?;
          final minutes = _asInt(item['m']);
          if (iso == null ||
              !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(iso) ||
              minutes == null ||
              minutes < 60 ||
              minutes > 100 * 60) {
            continue;
          }
          goals.add(
            WeekGoalOverride(
              weekStartIso: iso,
              targetMinutes: minutes,
              label: (item['l'] as String? ?? '').trim(),
            ),
          );
        }
      }

      return CsvPolicyPayload(
        settings: settings,
        weekGoals: goals,
        source: PolicyDetectionSource.embedded,
        highlights: buildHighlights(settings, weekGoalCount: goals.length),
      );
    } catch (_) {
      return null;
    }
  }

  /// Fallback heuristic policy detector for legacy or hand-edited CSVs that do
  /// not include an embedded `#CLOCKY_POLICY_V1` row.
  ///
  /// Inspects non-overridden actual vs adjusted punch timestamps to infer the
  /// rounding increment and parses any `Target: Xh YYm` summary note.
  static CsvPolicyPayload? inferFromShifts({
    required List<ShiftEntry> shifts,
    required AppSettings baseSettings,
    Duration? summaryTargetDuration,
  }) {
    final highlights = <String>[];
    var detectedRounding = baseSettings.defaultRoundingMinutes;
    var detectedWeeklyMinutes = baseSettings.defaultWeeklyTargetMinutes;
    var foundAnything = false;

    // Collect non-overridden punch pairs to score rounding increments.
    final punchPairs = <(DateTime, DateTime)>[];
    for (final s in shifts) {
      if (!s.clockInOverridden) {
        punchPairs.add((s.rawClockIn, s.alignedClockIn));
      }
      if (s.rawClockOut != null &&
          s.alignedClockOut != null &&
          !s.clockOutOverridden) {
        punchPairs.add((s.rawClockOut!, s.alignedClockOut!));
      }
    }

    if (punchPairs.isNotEmpty) {
      // Check how many punches actually shifted from raw -> adjusted.
      final shiftedPairs = punchPairs
          .where((pair) => pair.$1.hour != pair.$2.hour || pair.$1.minute != pair.$2.minute)
          .toList();

      // Priority order prefers 6m (Clocky's signature 0.1h), then 15m, 10m, 5m, 0m.
      const candidates = [6, 15, 10, 5, 0];
      int? bestIncrement;
      var bestScore = -1;

      for (final inc in candidates) {
        var matches = 0;
        for (final pair in punchPairs) {
          if (RoundingEngine.align(pair.$1, inc) == pair.$2) {
            matches++;
          }
        }
        // If no punches shifted at all, prefer 0 (exact) when non-aligned
        // minutes appear untouched.
        if (shiftedPairs.isEmpty && inc != 0) {
          final allAlreadyOnGrid = punchPairs.every(
            (pair) => pair.$2.minute % inc == 0,
          );
          if (!allAlreadyOnGrid) continue;
        }
        if (matches > bestScore) {
          bestScore = matches;
          bestIncrement = inc;
        }
      }

      if (bestIncrement != null &&
          bestScore > 0 &&
          bestScore >= (punchPairs.length * 0.75)) {
        detectedRounding = bestIncrement;
        foundAnything = true;
        highlights.add(
          '${RoundingEngine.incrementLabel(bestIncrement)} rounding',
        );
      }
    }

    if (summaryTargetDuration != null &&
        summaryTargetDuration.inMinutes >= 60 &&
        summaryTargetDuration.inMinutes <= 100 * 60) {
      detectedWeeklyMinutes = summaryTargetDuration.inMinutes;
      foundAnything = true;
      highlights.add(
        '${RoundingEngine.formatHm(summaryTargetDuration)}/wk target',
      );
    }

    if (!foundAnything) return null;

    final updated = baseSettings.copyWith(
      defaultRoundingMinutes: detectedRounding,
      defaultWeeklyTargetMinutes: detectedWeeklyMinutes,
    );

    return CsvPolicyPayload(
      settings: updated,
      weekGoals: const [],
      source: PolicyDetectionSource.inferred,
      highlights: highlights,
    );
  }

  static int? _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }
}
