import 'dart:io';

import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/models/app_settings.dart';
import '../../data/models/shift_entry.dart';
import '../../data/models/week_goal_override.dart';
import '../time/rounding_engine.dart';
import 'csv_policy.dart';

class CsvExporter {
  const CsvExporter._();

  static String generateCsv({
    required List<ShiftEntry> shifts,
    required DateTime now,
    Duration? targetDuration,
    String? periodLabel,
    AppSettings? settings,
    List<WeekGoalOverride> weekGoals = const [],
  }) {
    final dateFmt = DateFormat('yyyy-MM-dd');
    final timeFmt = DateFormat('HH:mm:ss');
    final alignedFmt = DateFormat('HH:mm');

    final sorted = List<ShiftEntry>.from(shifts)
      ..sort((a, b) => a.alignedClockIn.compareTo(b.alignedClockIn));

    final buffer = StringBuffer();
    buffer.writeln(
      'Date,Actual Clock In,Adjusted Clock In,In Overridden,Actual Clock Out,Adjusted Clock Out,Out Overridden,Duration (H:M),Decimal Hours,Note',
    );

    var totalMinutes = 0;
    for (final s in sorted) {
      final duration = s.alignedDurationAt(now);
      totalMinutes += duration.inMinutes;
      final decimalHours = (duration.inMinutes / 60.0).toStringAsFixed(2);
      final row = [
        dateFmt.format(s.alignedClockIn),
        timeFmt.format(s.rawClockIn),
        alignedFmt.format(s.alignedClockIn),
        s.clockInOverridden ? 'Yes' : 'No',
        s.rawClockOut != null ? timeFmt.format(s.rawClockOut!) : 'Active',
        s.alignedClockOut != null
            ? alignedFmt.format(s.alignedClockOut!)
            : 'Active',
        s.clockOutOverridden ? 'Yes' : 'No',
        RoundingEngine.formatHm(duration),
        decimalHours,
        s.note,
      ].map(_escape).join(',');
      buffer.writeln(row);
    }

    final totalDuration = Duration(minutes: totalMinutes);
    buffer.writeln();
    buffer.writeln(
      [
        periodLabel ?? 'Total',
        '',
        '',
        '',
        '',
        '',
        '',
        RoundingEngine.formatHm(totalDuration),
        (totalDuration.inMinutes / 60.0).toStringAsFixed(2),
        targetDuration != null
            ? 'Target: ${RoundingEngine.formatHm(targetDuration)}'
            : '',
      ].map(_escape).join(','),
    );

    if (settings != null) {
      final policyToken = CsvPolicyCodec.encodeToken(
        settings: settings,
        weekGoals: weekGoals,
      );
      final summary = CsvPolicyCodec.formatSummaryLine(
        settings,
        weekGoalCount: weekGoals.length,
      );
      buffer.writeln(
        [
          CsvPolicyCodec.markerV1,
          policyToken,
          summary,
        ].map(_escape).join(','),
      );
    }

    return buffer.toString();
  }

  static Future<File> writeCsvFile({
    required String csvContent,
    required String fileName,
  }) async {
    final dir = await getTemporaryDirectory();
    final safeName = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final file = File(p.join(dir.path, safeName));
    return file.writeAsString(csvContent);
  }

  static Future<void> exportAndShare({
    required List<ShiftEntry> shifts,
    required DateTime now,
    required String fileName,
    Duration? targetDuration,
    String? periodLabel,
    AppSettings? settings,
    List<WeekGoalOverride> weekGoals = const [],
  }) async {
    final content = generateCsv(
      shifts: shifts,
      now: now,
      targetDuration: targetDuration,
      periodLabel: periodLabel,
      settings: settings,
      weekGoals: weekGoals,
    );
    final file = await writeCsvFile(csvContent: content, fileName: fileName);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'text/csv')],
        subject:
            'Clocky Time Card Export${periodLabel != null ? ' - $periodLabel' : ''}',
      ),
    );
  }

  static String _escape(String value) {
    if (value.contains(',') ||
        value.contains('"') ||
        value.contains('\n') ||
        value.contains('\r')) {
      return '"${value.replaceAll('"', '""')}"';
    }
    return value;
  }
}
