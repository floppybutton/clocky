import '../../data/models/app_settings.dart';
import '../../data/models/shift_entry.dart';
import '../../data/models/week_goal_override.dart';
import '../time/rounding_engine.dart';
import 'csv_policy.dart';

class CsvImportResult {
  const CsvImportResult({
    required this.shifts,
    required this.policy,
    this.skippedRows = 0,
    this.sourceFileName,
  });

  final List<ShiftEntry> shifts;
  final CsvPolicyPayload? policy;
  final int skippedRows;
  final String? sourceFileName;

  PolicyDetectionSource get policySource =>
      policy?.source ?? PolicyDetectionSource.none;

  AppSettings? get detectedSettings => policy?.settings;

  List<WeekGoalOverride> get detectedWeekGoals =>
      policy?.weekGoals ?? const [];

  bool get hasPolicy => policy != null;
}

class CsvImportPreview {
  const CsvImportPreview({
    required this.result,
    required this.newShifts,
    required this.duplicateCount,
    required this.conflictingActiveCount,
  });

  final CsvImportResult result;
  final List<ShiftEntry> newShifts;
  final int duplicateCount;
  final int conflictingActiveCount;
}

class CsvImportSummary {
  const CsvImportSummary({
    required this.importedShifts,
    required this.skippedDuplicates,
    required this.appliedSettings,
    required this.importedWeekGoals,
  });

  final int importedShifts;
  final int skippedDuplicates;
  final bool appliedSettings;
  final int importedWeekGoals;
}

class CsvImporter {
  const CsvImporter._();

  /// Parses a Clocky-exported CSV string into shifts and detects any embedded
  /// `#CLOCKY_POLICY_V1` settings payload (or falls back to heuristic policy
  /// detection if importing a legacy/edited CSV).
  static CsvImportResult parse(
    String csvContent, {
    AppSettings currentSettings = const AppSettings(),
    String? sourceFileName,
  }) {
    final cleaned = csvContent.startsWith('\uFEFF')
        ? csvContent.substring(1)
        : csvContent;
    final rows = parseCsvRows(cleaned);
    if (rows.isEmpty) {
      throw const FormatException('The selected CSV file is empty.');
    }

    // 1. Scan for an embedded Clocky policy row anywhere in the file.
    CsvPolicyPayload? embeddedPolicy;
    for (final row in rows) {
      if (row.length >= 2 && row[0].trim() == CsvPolicyCodec.markerV1) {
        embeddedPolicy = CsvPolicyCodec.decodeToken(
          row[1],
          fallback: currentSettings,
        );
        if (embeddedPolicy != null) break;
      }
    }

    // 2. Locate the header row (supports both current "Actual/Adjusted" and
    //    legacy "Raw/Aligned" column names).
    int headerIndex = -1;
    _ColumnMap? columns;
    for (var i = 0; i < rows.length; i++) {
      final candidate = _ColumnMap.tryFromHeader(rows[i]);
      if (candidate != null) {
        headerIndex = i;
        columns = candidate;
        break;
      }
    }

    if (headerIndex < 0 || columns == null) {
      if (embeddedPolicy != null) {
        return CsvImportResult(
          shifts: const [],
          policy: embeddedPolicy,
          sourceFileName: sourceFileName,
        );
      }
      throw const FormatException(
        'Unrecognized CSV format. Expected Clocky time card columns (Date, Clock In, Clock Out).',
      );
    }

    final shifts = <ShiftEntry>[];
    var skippedRows = 0;
    Duration? summaryTarget;

    for (var i = headerIndex + 1; i < rows.length; i++) {
      final row = rows[i];
      if (_isEmptyRow(row)) continue;

      final firstCell = row[0].trim();
      if (firstCell == CsvPolicyCodec.markerV1 || firstCell.startsWith('#')) {
        continue;
      }

      // Check for summary row target (e.g. "Target: 40h 00m") in any cell.
      final date = _parseDate(firstCell);
      if (date == null) {
        for (final cell in row) {
          final parsedTarget = _parseTargetCell(cell);
          if (parsedTarget != null) {
            summaryTarget = parsedTarget;
          }
        }
        continue;
      }

      final shift = _parseShiftRow(
        row: row,
        date: date,
        columns: columns,
        rowIndex: i,
        fallbackRoundingMinutes: embeddedPolicy?.settings.defaultRoundingMinutes ??
            currentSettings.defaultRoundingMinutes,
      );

      if (shift != null) {
        shifts.add(shift);
      } else {
        skippedRows++;
      }
    }

    final policy = embeddedPolicy ??
        CsvPolicyCodec.inferFromShifts(
          shifts: shifts,
          baseSettings: currentSettings,
          summaryTargetDuration: summaryTarget,
        );

    return CsvImportResult(
      shifts: shifts,
      policy: policy,
      skippedRows: skippedRows,
      sourceFileName: sourceFileName,
    );
  }

  /// Computes which shifts in [result] are new vs duplicates of [existingShifts].
  static CsvImportPreview buildPreview({
    required CsvImportResult result,
    required List<ShiftEntry> existingShifts,
  }) {
    final existingFingerprints = existingShifts.map(_fingerprint).toSet();
    final seenInImport = <String>{};
    var hasActive = existingShifts.any((s) => s.isActive);

    final newShifts = <ShiftEntry>[];
    var duplicateCount = 0;
    var conflictingActiveCount = 0;

    for (final shift in result.shifts) {
      final fp = _fingerprint(shift);
      if (existingFingerprints.contains(fp) || seenInImport.contains(fp)) {
        duplicateCount++;
        continue;
      }
      if (shift.isActive && hasActive) {
        conflictingActiveCount++;
        continue;
      }
      if (shift.isActive) {
        hasActive = true;
      }
      seenInImport.add(fp);
      newShifts.add(shift);
    }

    return CsvImportPreview(
      result: result,
      newShifts: newShifts,
      duplicateCount: duplicateCount,
      conflictingActiveCount: conflictingActiveCount,
    );
  }

  static String _fingerprint(ShiftEntry s) {
    final rawInSec = s.rawClockIn.millisecondsSinceEpoch ~/ 1000;
    final alignedInMin = s.alignedClockIn.millisecondsSinceEpoch ~/ 60000;
    final rawOutSec = s.rawClockOut == null
        ? 'active'
        : '${s.rawClockOut!.millisecondsSinceEpoch ~/ 1000}';
    final alignedOutMin = s.alignedClockOut == null
        ? 'active'
        : '${s.alignedClockOut!.millisecondsSinceEpoch ~/ 60000}';
    return '$rawInSec|$alignedInMin|$rawOutSec|$alignedOutMin';
  }

  static ShiftEntry? _parseShiftRow({
    required List<String> row,
    required DateTime date,
    required _ColumnMap columns,
    required int rowIndex,
    required int fallbackRoundingMinutes,
  }) {
    String cell(int? idx) =>
        (idx != null && idx >= 0 && idx < row.length) ? row[idx].trim() : '';

    final rawInStr = cell(columns.rawIn);
    final alignedInStr = cell(columns.alignedIn);
    final inOverrideStr = cell(columns.inOverridden);
    final rawOutStr = cell(columns.rawOut);
    final alignedOutStr = cell(columns.alignedOut);
    final outOverrideStr = cell(columns.outOverridden);
    final note = cell(columns.note);

    final alignedInTod = _parseTime(alignedInStr);
    final rawInTod = _parseTime(rawInStr);

    if (alignedInTod == null && rawInTod == null) {
      return null;
    }

    final inOverridden = _parseBool(inOverrideStr);
    final outOverridden = _parseBool(outOverrideStr);

    late final DateTime alignedIn;
    late final DateTime rawIn;

    if (alignedInTod != null && rawInTod != null) {
      alignedIn = _combine(date, alignedInTod);
      rawIn = _alignNearReference(_combine(date, rawInTod), alignedIn);
    } else if (alignedInTod != null) {
      alignedIn = _combine(date, alignedInTod);
      rawIn = alignedIn;
    } else {
      rawIn = _combine(date, rawInTod!);
      alignedIn = inOverridden
          ? RoundingEngine.align(rawIn, 0)
          : RoundingEngine.align(rawIn, fallbackRoundingMinutes);
    }

    DateTime? rawOut;
    DateTime? alignedOut;

    final isActiveOut = _isActiveMarker(rawOutStr) &&
        (_isActiveMarker(alignedOutStr) || alignedOutStr.isEmpty);

    if (!isActiveOut) {
      final alignedOutTod = _parseTime(alignedOutStr);
      final rawOutTod = _parseTime(rawOutStr);

      if (alignedOutTod != null && rawOutTod != null) {
        var candidateAlignedOut = _combine(date, alignedOutTod);
        if (candidateAlignedOut.isBefore(alignedIn)) {
          candidateAlignedOut = candidateAlignedOut.add(const Duration(days: 1));
        }
        alignedOut = candidateAlignedOut;
        rawOut = _alignNearReference(
          _combine(
            DateTime(
              candidateAlignedOut.year,
              candidateAlignedOut.month,
              candidateAlignedOut.day,
            ),
            rawOutTod,
          ),
          candidateAlignedOut,
        );
      } else if (alignedOutTod != null) {
        var candidateAlignedOut = _combine(date, alignedOutTod);
        if (candidateAlignedOut.isBefore(alignedIn)) {
          candidateAlignedOut = candidateAlignedOut.add(const Duration(days: 1));
        }
        alignedOut = candidateAlignedOut;
        rawOut = candidateAlignedOut;
      } else if (rawOutTod != null) {
        var candidateRawOut = _combine(date, rawOutTod);
        if (candidateRawOut.isBefore(rawIn)) {
          candidateRawOut = candidateRawOut.add(const Duration(days: 1));
        }
        rawOut = candidateRawOut;
        var candidateAlignedOut = outOverridden
            ? RoundingEngine.align(candidateRawOut, 0)
            : RoundingEngine.align(candidateRawOut, fallbackRoundingMinutes);
        if (candidateAlignedOut.isBefore(alignedIn)) {
          candidateAlignedOut = alignedIn;
        }
        alignedOut = candidateAlignedOut;
      }
    }

    return ShiftEntry(
      id: 'import_${rawIn.millisecondsSinceEpoch}_$rowIndex',
      rawClockIn: rawIn,
      alignedClockIn: alignedIn,
      clockInOverridden: inOverridden,
      rawClockOut: rawOut,
      alignedClockOut: alignedOut,
      clockOutOverridden: outOverridden,
      note: note,
    );
  }

  /// Resolves midnight rounding rollovers where `raw` (e.g., 23:58:00) rounded
  /// to `aligned` on the next day (00:00), or vice-versa.
  static DateTime _alignNearReference(DateTime candidate, DateTime reference) {
    final diff = candidate.difference(reference);
    if (diff > const Duration(hours: 12)) {
      return candidate.subtract(const Duration(days: 1));
    }
    if (diff < const Duration(hours: -12)) {
      return candidate.add(const Duration(days: 1));
    }
    return candidate;
  }

  static DateTime _combine(DateTime date, _ParsedTime time) {
    return DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
      time.second,
    );
  }

  static DateTime? _parseDate(String value) {
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value.trim());
    if (match == null) return null;
    final y = int.tryParse(match.group(1)!);
    final m = int.tryParse(match.group(2)!);
    final d = int.tryParse(match.group(3)!);
    if (y == null || m == null || d == null || m < 1 || m > 12 || d < 1 || d > 31) {
      return null;
    }
    return DateTime(y, m, d);
  }

  static _ParsedTime? _parseTime(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty || _isActiveMarker(trimmed)) return null;

    // 24-hour HH:mm or HH:mm:ss
    final match24 = RegExp(r'^(\d{1,2}):(\d{2})(?::(\d{2}))?$').firstMatch(trimmed);
    if (match24 != null) {
      final h = int.tryParse(match24.group(1)!);
      final m = int.tryParse(match24.group(2)!);
      final s = match24.group(3) != null ? int.tryParse(match24.group(3)!) : 0;
      if (h != null &&
          m != null &&
          s != null &&
          h >= 0 &&
          h <= 23 &&
          m >= 0 &&
          m <= 59 &&
          s >= 0 &&
          s <= 59) {
        return _ParsedTime(h, m, s);
      }
      return null;
    }

    // Optional 12-hour format (e.g. "8:06 AM" or "4:15:30 PM") if edited in Excel
    final match12 = RegExp(
      r'^(\d{1,2}):(\d{2})(?::(\d{2}))?\s*(AM|PM)$',
      caseSensitive: false,
    ).firstMatch(trimmed);
    if (match12 != null) {
      var h = int.tryParse(match12.group(1)!);
      final m = int.tryParse(match12.group(2)!);
      final s = match12.group(3) != null ? int.tryParse(match12.group(3)!) : 0;
      final period = match12.group(4)!.toUpperCase();
      if (h == null ||
          m == null ||
          s == null ||
          h < 1 ||
          h > 12 ||
          m < 0 ||
          m > 59 ||
          s < 0 ||
          s > 59) {
        return null;
      }
      if (period == 'AM') {
        if (h == 12) h = 0;
      } else {
        if (h != 12) h += 12;
      }
      return _ParsedTime(h, m, s);
    }

    return null;
  }

  static Duration? _parseTargetCell(String value) {
    final match = RegExp(
      r'Target:\s*(\d+)h\s*(\d{1,2})m',
      caseSensitive: false,
    ).firstMatch(value);
    if (match == null) return null;
    final hours = int.tryParse(match.group(1)!);
    final minutes = int.tryParse(match.group(2)!);
    if (hours == null || minutes == null) return null;
    return Duration(hours: hours, minutes: minutes);
  }

  static bool _isActiveMarker(String value) {
    final lower = value.trim().toLowerCase();
    return lower.isEmpty || lower == 'active' || lower == 'now';
  }

  static bool _parseBool(String value) {
    final lower = value.trim().toLowerCase();
    return lower == 'yes' || lower == 'true' || lower == '1';
  }

  static bool _isEmptyRow(List<String> row) {
    return row.every((c) => c.trim().isEmpty);
  }

  /// RFC-4180 compliant CSV parser handling quoted commas, escaped quotes,
  /// and embedded newlines.
  static List<List<String>> parseCsvRows(String input) {
    final rows = <List<String>>[];
    var currentRow = <String>[];
    final currentField = StringBuffer();
    var inQuotes = false;

    for (var i = 0; i < input.length; i++) {
      final ch = input[i];

      if (inQuotes) {
        if (ch == '"') {
          if (i + 1 < input.length && input[i + 1] == '"') {
            currentField.write('"');
            i++;
          } else {
            inQuotes = false;
          }
        } else {
          currentField.write(ch);
        }
      } else {
        if (ch == '"') {
          inQuotes = true;
        } else if (ch == ',') {
          currentRow.add(currentField.toString());
          currentField.clear();
        } else if (ch == '\r') {
          if (i + 1 < input.length && input[i + 1] == '\n') {
            i++;
          }
          currentRow.add(currentField.toString());
          currentField.clear();
          rows.add(currentRow);
          currentRow = <String>[];
        } else if (ch == '\n') {
          currentRow.add(currentField.toString());
          currentField.clear();
          rows.add(currentRow);
          currentRow = <String>[];
        } else {
          currentField.write(ch);
        }
      }
    }

    if (currentField.isNotEmpty || currentRow.isNotEmpty) {
      currentRow.add(currentField.toString());
      rows.add(currentRow);
    }

    return rows;
  }
}

class _ParsedTime {
  const _ParsedTime(this.hour, this.minute, this.second);

  final int hour;
  final int minute;
  final int second;
}

class _ColumnMap {
  const _ColumnMap({
    required this.date,
    required this.rawIn,
    required this.alignedIn,
    required this.inOverridden,
    required this.rawOut,
    required this.alignedOut,
    required this.outOverridden,
    required this.note,
  });

  final int date;
  final int? rawIn;
  final int? alignedIn;
  final int? inOverridden;
  final int? rawOut;
  final int? alignedOut;
  final int? outOverridden;
  final int? note;

  static _ColumnMap? tryFromHeader(List<String> row) {
    final normalized = row.map((c) => c.trim().toLowerCase()).toList();
    final dateIdx = normalized.indexOf('date');
    if (dateIdx < 0) return null;

    int? findAny(List<String> names) {
      for (final name in names) {
        final idx = normalized.indexOf(name);
        if (idx >= 0) return idx;
      }
      return null;
    }

    final rawIn = findAny(['actual clock in', 'raw clock in', 'clock in']);
    final alignedIn = findAny(['adjusted clock in', 'aligned clock in']);
    if (rawIn == null && alignedIn == null) return null;

    return _ColumnMap(
      date: dateIdx,
      rawIn: rawIn,
      alignedIn: alignedIn,
      inOverridden: findAny(['in overridden', 'clock in overridden']),
      rawOut: findAny(['actual clock out', 'raw clock out', 'clock out']),
      alignedOut: findAny(['adjusted clock out', 'aligned clock out']),
      outOverridden: findAny(['out overridden', 'clock out overridden']),
      note: findAny(['note', 'notes']),
    );
  }
}
