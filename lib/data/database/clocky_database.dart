import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class ClockyDatabase {
  ClockyDatabase._();

  static const _dbName = 'clocky.db';
  static const _dbVersion = 1;

  static Database? _instance;

  static Future<Database> open() async {
    if (_instance != null && _instance!.isOpen) {
      return _instance!;
    }
    final dir = await getDatabasesPath();
    final dbPath = p.join(dir, _dbName);
    _instance = await openDatabase(
      dbPath,
      version: _dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE shifts (
            id TEXT PRIMARY KEY,
            raw_clock_in INTEGER NOT NULL,
            aligned_clock_in INTEGER NOT NULL,
            clock_in_overridden INTEGER NOT NULL DEFAULT 0,
            raw_clock_out INTEGER,
            aligned_clock_out INTEGER,
            clock_out_overridden INTEGER NOT NULL DEFAULT 0,
            note TEXT NOT NULL DEFAULT ''
          )
        ''');
        await db.execute(
          'CREATE INDEX idx_shifts_aligned_in ON shifts(aligned_clock_in)',
        );
        await db.execute('''
          CREATE TABLE week_goals (
            week_start_iso TEXT PRIMARY KEY,
            target_minutes INTEGER NOT NULL,
            label TEXT NOT NULL DEFAULT ''
          )
        ''');
      },
    );
    return _instance!;
  }
}
