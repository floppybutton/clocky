import 'package:sqflite/sqflite.dart';

import '../database/clocky_database.dart';
import '../models/shift_entry.dart';
import '../models/week_goal_override.dart';

abstract class ClockyRepository {
  Future<List<ShiftEntry>> getAllShifts();
  Future<void> upsertShift(ShiftEntry entry);
  Future<void> deleteShift(String id);

  Future<Map<String, WeekGoalOverride>> getAllWeekGoals();
  Future<void> upsertWeekGoal(WeekGoalOverride override);
  Future<void> deleteWeekGoal(String weekStartIso);
}

class SqliteClockyRepository implements ClockyRepository {
  SqliteClockyRepository({Future<Database> Function()? dbProvider})
      : _dbProvider = dbProvider ?? ClockyDatabase.open;

  final Future<Database> Function() _dbProvider;

  @override
  Future<List<ShiftEntry>> getAllShifts() async {
    final db = await _dbProvider();
    final rows = await db.query('shifts', orderBy: 'aligned_clock_in DESC');
    return rows.map(ShiftEntry.fromMap).toList();
  }

  @override
  Future<void> upsertShift(ShiftEntry entry) async {
    final db = await _dbProvider();
    await db.insert(
      'shifts',
      entry.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteShift(String id) async {
    final db = await _dbProvider();
    await db.delete('shifts', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<Map<String, WeekGoalOverride>> getAllWeekGoals() async {
    final db = await _dbProvider();
    final rows = await db.query('week_goals');
    final map = <String, WeekGoalOverride>{};
    for (final row in rows) {
      final goal = WeekGoalOverride.fromMap(row);
      map[goal.weekStartIso] = goal;
    }
    return map;
  }

  @override
  Future<void> upsertWeekGoal(WeekGoalOverride override) async {
    final db = await _dbProvider();
    await db.insert(
      'week_goals',
      override.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteWeekGoal(String weekStartIso) async {
    final db = await _dbProvider();
    await db.delete(
      'week_goals',
      where: 'week_start_iso = ?',
      whereArgs: [weekStartIso],
    );
  }
}

/// Lightweight in-memory repository for unit and widget tests.
class InMemoryClockyRepository implements ClockyRepository {
  InMemoryClockyRepository({
    List<ShiftEntry>? initialShifts,
    Map<String, WeekGoalOverride>? initialWeekGoals,
  })  : _shifts = {
          for (final s in initialShifts ?? const <ShiftEntry>[]) s.id: s,
        },
        _weekGoals = Map<String, WeekGoalOverride>.from(
          initialWeekGoals ?? const {},
        );

  final Map<String, ShiftEntry> _shifts;
  final Map<String, WeekGoalOverride> _weekGoals;

  @override
  Future<List<ShiftEntry>> getAllShifts() async {
    final list = _shifts.values.toList()
      ..sort((a, b) => b.alignedClockIn.compareTo(a.alignedClockIn));
    return list;
  }

  @override
  Future<void> upsertShift(ShiftEntry entry) async {
    _shifts[entry.id] = entry;
  }

  @override
  Future<void> deleteShift(String id) async {
    _shifts.remove(id);
  }

  @override
  Future<Map<String, WeekGoalOverride>> getAllWeekGoals() async {
    return Map<String, WeekGoalOverride>.from(_weekGoals);
  }

  @override
  Future<void> upsertWeekGoal(WeekGoalOverride override) async {
    _weekGoals[override.weekStartIso] = override;
  }

  @override
  Future<void> deleteWeekGoal(String weekStartIso) async {
    _weekGoals.remove(weekStartIso);
  }
}
