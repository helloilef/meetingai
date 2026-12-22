import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import 'models.dart';

/// Equivalent of the SQLiteOpenHelper + the CRUD class of Chapter 5.
class MeetingDb {
  MeetingDb._();
  static final MeetingDb instance = MeetingDb._(); // one single instance

  Database? _db;

  Future<Database> get db async => _db ??= await _open();

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), 'meetings.db');
    return openDatabase(
      path,
      version: 1, // like the version number of SQLiteOpenHelper
      onCreate: (db, version) async {
        // called only when the database does not exist yet
        await db.execute('''
          CREATE TABLE meetings(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            created_at TEXT NOT NULL,
            transcript TEXT NOT NULL,
            summary TEXT,
            decisions TEXT,
            tasks TEXT,
            minutes TEXT
          )
        ''');
      },
      // onUpgrade: (db, oldVersion, newVersion) async { ... } when you raise the version
    );
  }

  Future<int> insert(Meeting m) async {
    final d = await db;
    final values = m.toMap()..remove('id'); // let SQLite create the id
    return d.insert('meetings', values); // returns the new id
  }

  Future<List<Meeting>> all() async {
    final d = await db;
    final rows = await d.query('meetings', orderBy: 'created_at DESC');
    return rows.map(Meeting.fromMap).toList();
  }

  Future<int> delete(int id) async {
    final d = await db;
    return d.delete('meetings', where: 'id = ?', whereArgs: [id]);
  }
}
