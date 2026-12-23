import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/bento_widgets.dart';
import '../../app/theme/clocky_theme.dart';
import '../../core/export/csv_importer.dart';
import '../../core/export/csv_policy.dart';

class ImportCsvConfirmation {
  const ImportCsvConfirmation({required this.applyDetectedPolicy});

  final bool applyDetectedPolicy;
}

Future<ImportCsvConfirmation?> showImportCsvSheet(
  BuildContext context, {
  required CsvImportPreview preview,
}) {
  return showModalBottomSheet<ImportCsvConfirmation>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => _ImportCsvSheet(preview: preview),
  );
}

class _ImportCsvSheet extends StatefulWidget {
  const _ImportCsvSheet({required this.preview});

  final CsvImportPreview preview;

  @override
  State<_ImportCsvSheet> createState() => _ImportCsvSheetState();
}

class _ImportCsvSheetState extends State<_ImportCsvSheet> {
  late bool _applyDetectedPolicy;

  @override
  void initState() {
    super.initState();
    _applyDetectedPolicy = widget.preview.result.hasPolicy;
  }

  String? _dateSpanLabel() {
    final shifts = widget.preview.result.shifts;
    if (shifts.isEmpty) return null;
    final sorted = List.of(shifts)
      ..sort((a, b) => a.alignedClockIn.compareTo(b.alignedClockIn));
    final first = sorted.first.alignedClockIn;
    final last = sorted.last.alignedClockIn;
    final fmt = DateFormat('MMM d, yyyy');
    if (first.year == last.year &&
        first.month == last.month &&
        first.day == last.day) {
      return fmt.format(first);
    }
    return '${DateFormat('MMM d').format(first)} – ${fmt.format(last)}';
  }

  @override
  Widget build(BuildContext context) {
    final p = ClockyPalette.of(context);
    final preview = widget.preview;
    final result = preview.result;
    final policy = result.policy;
    final newCount = preview.newShifts.length;
    final canImport =
        newCount > 0 || (result.hasPolicy && _applyDetectedPolicy);
    final span = _dateSpanLabel();

    final actionLabel = newCount > 0
        ? (newCount == 1 ? 'Restore 1 Shift' : 'Restore $newCount Shifts')
        : (result.hasPolicy && _applyDetectedPolicy
            ? 'Apply Detected Settings'
            : 'Nothing New to Import');

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 14, 22, 26),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: p.inkSecondary.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: p.peachAccent.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.upload_file_rounded,
                  size: 22,
                  color: p.accentStrong,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Import CSV Backup',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    if (result.sourceFileName != null &&
                        result.sourceFileName!.isNotEmpty)
                      Text(
                        result.sourceFileName!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: p.inkSecondary),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Shift summary block
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: p.ringTrack,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  newCount == 0
                      ? 'No new shifts found'
                      : (newCount == 1
                          ? '1 new shift ready to restore'
                          : '$newCount new shifts ready to restore'),
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: p.inkPrimary,
                  ),
                ),
                if (span != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    'Covers $span',
                    style: TextStyle(fontSize: 12.5, color: p.inkSecondary),
                  ),
                ],
                if (preview.duplicateCount > 0) ...[
                  const SizedBox(height: 4),
                  Text(
                    '${preview.duplicateCount} duplicate ${preview.duplicateCount == 1 ? 'shift' : 'shifts'} already in Clocky will be skipped.',
                    style: TextStyle(fontSize: 12, color: p.inkSecondary),
                  ),
                ],
                if (preview.conflictingActiveCount > 0) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Skipped an active shift because you are already clocked in.',
                    style: TextStyle(fontSize: 12, color: p.inkSecondary),
                  ),
                ],
                if (result.skippedRows > 0) ...[
                  const SizedBox(height: 4),
                  Text(
                    '${result.skippedRows} unrecognized ${result.skippedRows == 1 ? 'row was' : 'rows were'} ignored.',
                    style: TextStyle(fontSize: 12, color: p.inkSecondary),
                  ),
                ],
              ],
            ),
          ),

          // Policy detector section
          if (policy != null) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: p.ringTrack,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.auto_awesome_rounded,
                        size: 16,
                        color: p.accentStrong,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          policy.source == PolicyDetectionSource.embedded
                              ? 'Clocky Policy Detected'
                              : 'Policy Inferred from Punches',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: p.inkPrimary,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: p.peachAccent.withValues(alpha: 0.24),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          policy.source == PolicyDetectionSource.embedded
                              ? 'Exact'
                              : 'Auto',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: p.accentStrong,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: policy.highlights
                        .map(
                          (item) => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: p.acrylicFillTop.withValues(alpha: 0.7),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              item,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: p.inkPrimary,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 10),
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => setState(
                      () => _applyDetectedPolicy = !_applyDetectedPolicy,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Carry over detected settings',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: p.inkPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  policy.weekGoals.isNotEmpty
                                      ? 'Applies rounding, workweek, appearance, and custom weekly goals'
                                      : 'Applies detected rounding & quota preferences automatically',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: p.inkSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Switch.adaptive(
                            key: const Key('import_apply_policy_switch'),
                            value: _applyDetectedPolicy,
                            onChanged: (v) =>
                                setState(() => _applyDetectedPolicy = v),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 18),
          BorderlessPillButton(
            key: const Key('confirm_import_csv_button'),
            label: actionLabel,
            icon: Icons.check_rounded,
            expanded: true,
            padding: const EdgeInsets.symmetric(vertical: 14),
            onPressed: canImport
                ? () => Navigator.of(context).pop(
                      ImportCsvConfirmation(
                        applyDetectedPolicy: _applyDetectedPolicy,
                      ),
                    )
                : null,
          ),
          const SizedBox(height: 6),
          Center(
            child: TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'Cancel',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: p.inkSecondary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
