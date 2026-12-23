import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/export/csv_importer.dart';
import '../core/time/rounding_engine.dart';
import '../core/time/week_calculator.dart';
import '../data/models/app_settings.dart';
import '../data/models/shift_entry.dart';
import '../data/models/week_goal_override.dart';
import '../data/repositories/clocky_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../services/notification_service.dart';
import '../services/supporter_service.dart';
import '../services/widget_sync_service.dart';

class ClockyController extends ChangeNotifier {
  ClockyController({
    required this._repository,
    required this._settingsRepository,
    ClockyNotificationService? notificationService,
    ClockyWidgetSyncService? widgetSyncService,
    ClockyBillingService? billingService,
    DateTime Function()? nowProvider,
    this._enableLiveTicker = true,
  })  : _notificationService =
            notificationService ?? NoopNotificationService(),
        _widgetSyncService = widgetSyncService ?? NoopWidgetSyncService(),
        _billingService = billingService ?? FakeClockyBillingService(),
        _nowProvider = nowProvider ?? DateTime.now;

  final ClockyRepository _repository;
  final SettingsRepository _settingsRepository;
  final ClockyNotificationService _notificationService;
  final ClockyWidgetSyncService _widgetSyncService;
  final ClockyBillingService _billingService;
  final DateTime Function() _nowProvider;
  final bool _enableLiveTicker;

  List<ShiftEntry> _shifts = const [];
  Map<String, WeekGoalOverride> _weekGoals = const {};
  AppSettings _settings = const AppSettings();
  bool _isLoaded = false;
  bool _isSupporterUnlocked = false;
  String? _supporterStatusMessage;
  Timer? _ticker;
  int _lastSyncedMinute = -1;

  bool get isLoaded => _isLoaded;
  bool get isSupporterUnlocked => _isSupporterUnlocked;
  bool get isPurchasePending => _billingService.isPurchasePending;
  List<SupporterTier> get supporterTiers => _billingService.tiers;
  String? get supporterStatusMessage => _supporterStatusMessage;
  List<ShiftEntry> get shifts => List.unmodifiable(_shifts);
  Map<String, WeekGoalOverride> get weekGoals => Map.unmodifiable(_weekGoals);
  AppSettings get settings => _settings;
  DateTime get now => _nowProvider();

  ShiftEntry? get activeShift {
    for (final s in _shifts) {
      if (s.isActive) return s;
    }
    return null;
  }

  bool get isClockedIn => activeShift != null;

  DashboardMetrics get currentMetrics {
    final currentNow = now;
    final weekStart =
        WeekCalculator.weekStartFor(currentNow, _settings.weekStartDay);
    final weekKey = WeekCalculator.dateKey(weekStart);
    return WeekCalculator.computeMetrics(
      allShifts: _shifts,
      settings: _settings,
      now: currentNow,
      weekOverride: _weekGoals[weekKey],
    );
  }

  List<ShiftEntry> get todayShifts => WeekCalculator.shiftsForDay(_shifts, now);

  List<ShiftEntry> shiftsForWeek(DateTime weekStart) {
    final end = WeekCalculator.weekEndExclusive(weekStart);
    return WeekCalculator.shiftsInRange(_shifts, weekStart, end);
  }

  WeekGoalOverride? weekGoalFor(DateTime weekStart) {
    return _weekGoals[WeekCalculator.dateKey(weekStart)];
  }

  Duration weeklyTargetFor(DateTime weekStart) {
    final override = weekGoalFor(weekStart);
    return Duration(
      minutes: override?.targetMinutes ?? _settings.defaultWeeklyTargetMinutes,
    );
  }

  Future<void> load() async {
    final results = await Future.wait([
      _settingsRepository.load(),
      _repository.getAllShifts(),
      _repository.getAllWeekGoals(),
      _billingService.loadCachedUnlock(),
    ]);
    _settings = results[0] as AppSettings;
    _shifts = results[1] as List<ShiftEntry>;
    _weekGoals = results[2] as Map<String, WeekGoalOverride>;
    _isSupporterUnlocked = results[3] as bool;
    _isLoaded = true;

    await _billingService.init(
      onUnlockedChanged: (unlocked) {
        _isSupporterUnlocked = unlocked;
        notifyListeners();
      },
      onStatusMessage: (msg) {
        _supporterStatusMessage = msg;
        notifyListeners();
      },
      onStateChanged: notifyListeners,
    );

    await _notificationService.init(
      onAction: (actionId) async {
        if (actionId == LocalClockyNotificationService.actionClockOut &&
            isClockedIn) {
          await clockOut();
        }
      },
    );

    await _widgetSyncService.init(
      onWidgetClick: (uri) async {
        if (uri?.host == 'toggle_clock') {
          if (isClockedIn) {
            await clockOut();
          } else {
            await clockIn();
          }
        }
      },
    );

    _syncTicker();
    await _syncPlatformSurfaces();
    notifyListeners();
  }

  Future<ShiftEntry> clockIn({
    bool overrideExact = false,
    String note = '',
  }) async {
    // If somehow already clocked in, return existing active shift.
    final existing = activeShift;
    if (existing != null) return existing;

    final raw = now;
    final useRounding =
        !overrideExact && _settings.defaultRoundingMinutes > 0;
    final aligned = useRounding
        ? RoundingEngine.align(raw, _settings.defaultRoundingMinutes)
        : RoundingEngine.align(raw, 0);

    final entry = ShiftEntry(
      id: 'shift_${raw.microsecondsSinceEpoch}',
      rawClockIn: raw,
      alignedClockIn: aligned,
      clockInOverridden: overrideExact && _settings.defaultRoundingMinutes > 0,
      note: note,
    );

    await _repository.upsertShift(entry);
    _shifts = [entry, ..._shifts]
      ..sort((a, b) => b.alignedClockIn.compareTo(a.alignedClockIn));

    _syncTicker();
    await _syncPlatformSurfaces();
    notifyListeners();
    return entry;
  }

  Future<ShiftEntry?> clockOut({bool overrideExact = false}) async {
    final active = activeShift;
    if (active == null) return null;

    final raw = now;
    final useRounding =
        !overrideExact && _settings.defaultRoundingMinutes > 0;
    var aligned = useRounding
        ? RoundingEngine.align(raw, _settings.defaultRoundingMinutes)
        : RoundingEngine.align(raw, 0);

    // Prevent aligned clock-out from preceding aligned clock-in on ultra-short punches.
    if (aligned.isBefore(active.alignedClockIn)) {
      aligned = active.alignedClockIn;
    }

    final updated = active.copyWith(
      rawClockOut: raw,
      alignedClockOut: aligned,
      clockOutOverridden: overrideExact && _settings.defaultRoundingMinutes > 0,
    );

    await _repository.upsertShift(updated);
    _shifts = _shifts.map((s) => s.id == updated.id ? updated : s).toList()
      ..sort((a, b) => b.alignedClockIn.compareTo(a.alignedClockIn));

    _syncTicker();
    await _syncPlatformSurfaces();
    notifyListeners();
    return updated;
  }

  Future<void> saveShift(ShiftEntry entry) async {
    await _repository.upsertShift(entry);
    final idx = _shifts.indexWhere((s) => s.id == entry.id);
    if (idx >= 0) {
      final copy = List<ShiftEntry>.from(_shifts);
      copy[idx] = entry;
      _shifts = copy;
    } else {
      _shifts = [entry, ..._shifts];
    }
    _shifts.sort((a, b) => b.alignedClockIn.compareTo(a.alignedClockIn));

    _syncTicker();
    await _syncPlatformSurfaces();
    notifyListeners();
  }

  Future<void> deleteShift(String id) async {
    await _repository.deleteShift(id);
    _shifts = _shifts.where((s) => s.id != id).toList();

    _syncTicker();
    await _syncPlatformSurfaces();
    notifyListeners();
  }

  Future<void> setWeekGoal({
    required DateTime weekStart,
    required int targetMinutes,
    String label = '',
  }) async {
    final key = WeekCalculator.dateKey(weekStart);
    final override = WeekGoalOverride(
      weekStartIso: key,
      targetMinutes: targetMinutes,
      label: label.trim(),
    );
    await _repository.upsertWeekGoal(override);
    _weekGoals = {..._weekGoals, key: override};

    await _syncPlatformSurfaces();
    notifyListeners();
  }

  Future<void> clearWeekGoal(DateTime weekStart) async {
    final key = WeekCalculator.dateKey(weekStart);
    await _repository.deleteWeekGoal(key);
    final copy = Map<String, WeekGoalOverride>.from(_weekGoals)..remove(key);
    _weekGoals = copy;

    await _syncPlatformSurfaces();
    notifyListeners();
  }

  Future<void> updateSettings(AppSettings updated) async {
    _settings = updated;
    await _settingsRepository.save(updated);
    await _syncPlatformSurfaces();
    notifyListeners();
  }

  CsvImportPreview previewCsvImport(CsvImportResult result) {
    return CsvImporter.buildPreview(
      result: result,
      existingShifts: _shifts,
    );
  }

  Future<CsvImportSummary> importCsvPreview(
    CsvImportPreview preview, {
    bool applyDetectedPolicy = true,
  }) async {
    for (final shift in preview.newShifts) {
      await _repository.upsertShift(shift);
    }

    if (preview.newShifts.isNotEmpty) {
      _shifts = [..._shifts, ...preview.newShifts]
        ..sort((a, b) => b.alignedClockIn.compareTo(a.alignedClockIn));
    }

    var appliedSettings = false;
    var importedWeekGoals = 0;

    if (applyDetectedPolicy) {
      final detectedSettings = preview.result.detectedSettings;
      if (detectedSettings != null) {
        _settings = detectedSettings;
        await _settingsRepository.save(detectedSettings);
        appliedSettings = true;
      }

      if (preview.result.detectedWeekGoals.isNotEmpty) {
        final nextGoals = Map<String, WeekGoalOverride>.from(_weekGoals);
        for (final goal in preview.result.detectedWeekGoals) {
          await _repository.upsertWeekGoal(goal);
          nextGoals[goal.weekStartIso] = goal;
          importedWeekGoals++;
        }
        _weekGoals = nextGoals;
      }
    }

    _syncTicker();
    await _syncPlatformSurfaces();
    notifyListeners();

    return CsvImportSummary(
      importedShifts: preview.newShifts.length,
      skippedDuplicates:
          preview.duplicateCount + preview.conflictingActiveCount,
      appliedSettings: appliedSettings,
      importedWeekGoals: importedWeekGoals,
    );
  }

  void _syncTicker() {
    if (!_enableLiveTicker) return;
    _ticker?.cancel();
    if (isClockedIn) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        final currentNow = now;
        notifyListeners();
        if (currentNow.minute != _lastSyncedMinute) {
          _lastSyncedMinute = currentNow.minute;
          _syncPlatformSurfaces();
        }
      });
    } else {
      _lastSyncedMinute = -1;
      // Keep the clock display and real-time sun/moon sky arc updated every minute.
      _ticker = Timer.periodic(const Duration(seconds: 30), (_) {
        notifyListeners();
      });
    }
  }

  Future<void> _syncPlatformSurfaces() async {
    final currentNow = now;
    final metrics = currentMetrics;
    await Future.wait([
      _notificationService.syncOngoingShift(
        activeShift: activeShift,
        metrics: metrics,
        settings: _settings,
        now: currentNow,
      ),
      _widgetSyncService.sync(
        activeShift: activeShift,
        metrics: metrics,
        now: currentNow,
      ),
    ]);
  }

  Future<void> buySupporterTier(String productId) async {
    await _billingService.buyTier(productId);
  }

  Future<void> restoreSupporterPurchases() async {
    await _billingService.restorePurchases();
  }

  void clearSupporterMessage() {
    if (_supporterStatusMessage == null) return;
    _supporterStatusMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _billingService.dispose();
    super.dispose();
  }
}
