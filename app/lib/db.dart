import 'dart:convert';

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
      version: 2, // like the version number of SQLiteOpenHelper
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
            minutes TEXT,
            favorite INTEGER NOT NULL DEFAULT 0
          )
        ''');
      },
      // Called when the version on the phone is lower than the one above
      // (here: v1 -> v2 adds the "pin on top" column). Existing meetings are kept.
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
              'ALTER TABLE meetings ADD COLUMN favorite INTEGER NOT NULL DEFAULT 0');
        }
      },
    );
  }

  // ---------- C = Create ----------
  Future<int> insert(Meeting m) async {
    final d = await db;
    final values = m.toMap()..remove('id'); // let SQLite create the id
    return d.insert('meetings', values); // returns the new id
  }

  // ---------- R = Read ----------
  Future<List<Meeting>> all() async {
    final d = await db;
    final rows = await d.query('meetings',
        orderBy: 'favorite DESC, created_at DESC'); // pinned first
    return rows.map(Meeting.fromMap).toList();
  }

  /// Search in the title, the transcript and the tasks (owners are inside the
  /// tasks JSON). The ? placeholders + whereArgs avoid SQL injection.
  Future<List<Meeting>> search(String q) async {
    if (q.trim().isEmpty) return all();
    final d = await db;
    final like = '%${q.trim()}%';
    final rows = await d.query(
      'meetings',
      where: 'title LIKE ? OR transcript LIKE ? OR tasks LIKE ?',
      whereArgs: [like, like, like],
      orderBy: 'favorite DESC, created_at DESC',
    );
    return rows.map(Meeting.fromMap).toList();
  }

  /// rawQuery example of the course (a SELECT written by hand).
  Future<int> count() async {
    final d = await db;
    final rows = await d.rawQuery('SELECT COUNT(*) AS n FROM meetings');
    return Sqflite.firstIntValue(rows) ?? 0;
  }

  // ---------- U = Update ----------
  Future<int> updateTitle(int id, String title) async {
    final d = await db;
    return d.update('meetings', {'title': title},
        where: 'id = ?', whereArgs: [id]);
  }

  Future<int> setFavorite(int id, bool value) async {
    final d = await db;
    return d.update('meetings', {'favorite': value ? 1 : 0},
        where: 'id = ?', whereArgs: [id]);
  }

  /// Save the "done" checkboxes of the tasks.
  Future<int> updateTasks(int id, List<TaskItem> tasks) async {
    final d = await db;
    return d.update(
      'meetings',
      {'tasks': jsonEncode(tasks.map((t) => t.toJson()).toList())},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ---------- D = Delete ----------
  Future<int> delete(int id) async {
    final d = await db;
    return d.delete('meetings', where: 'id = ?', whereArgs: [id]);
  }
}
