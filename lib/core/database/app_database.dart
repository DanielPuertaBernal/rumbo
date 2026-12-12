import 'package:sqflite_common/sqlite_api.dart';

/// Opens the local SQLite database and owns its schema.
class AppDatabase {
  static const fileName = 'rumbo.db';
  static const _version = 1;

  static Future<Database> open(DatabaseFactory factory, String path) {
    return factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: _version,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, _) async {
          await db.execute('''
            CREATE TABLE tasks (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              parent_id INTEGER REFERENCES tasks(id) ON DELETE CASCADE,
              title TEXT NOT NULL,
              notes TEXT,
              kind INTEGER NOT NULL DEFAULT 0,
              priority INTEGER NOT NULL DEFAULT 0,
              start_date INTEGER,
              due_date INTEGER,
              created_at INTEGER NOT NULL,
              completed_at INTEGER
            )''');
          await db.execute('CREATE INDEX idx_tasks_parent ON tasks(parent_id)');
          await db.execute('CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT NOT NULL)');
        },
      ),
    );
  }

  static Future<String?> readSetting(Database db, String key) async {
    final rows = await db.query('settings', where: 'key = ?', whereArgs: [key], limit: 1);
    return rows.isEmpty ? null : rows.first['value'] as String;
  }

  static Future<void> writeSetting(Database db, String key, String value) {
    return db.insert('settings', {'key': key, 'value': value}, conflictAlgorithm: ConflictAlgorithm.replace);
  }
}
