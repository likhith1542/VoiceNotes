import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/note_model.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  static Database? _db;

  Future<Database> get database async {
    _db ??= await _initDB();
    return _db!;
  }

  Future<Database> _initDB() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'voicenotes.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE notes (
            id TEXT PRIMARY KEY,
            created_at TEXT NOT NULL,
            duration_seconds INTEGER DEFAULT 0,
            raw_transcript TEXT,
            title TEXT,
            category TEXT,
            body TEXT,
            action_items TEXT,
            tags TEXT,
            audio_path TEXT
          )
        ''');
      },
    );
  }

  Future<void> insertNote(NoteModel note) async {
    final db = await database;
    await db.insert(
      'notes',
      note.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<NoteModel>> getAllNotes() async {
    final db = await database;
    final maps = await db.query('notes', orderBy: 'created_at DESC');
    return maps.map((m) => NoteModel.fromMap(m)).toList();
  }

  Future<List<NoteModel>> getNotesByCategory(NoteCategory category) async {
    final db = await database;
    final maps = await db.query(
      'notes',
      where: 'category = ?',
      whereArgs: [category.name],
      orderBy: 'created_at DESC',
    );
    return maps.map((m) => NoteModel.fromMap(m)).toList();
  }

  Future<List<NoteModel>> searchNotes(String query) async {
    final db = await database;
    final q = '%$query%';
    final maps = await db.query(
      'notes',
      where: 'title LIKE ? OR body LIKE ? OR raw_transcript LIKE ?',
      whereArgs: [q, q, q],
      orderBy: 'created_at DESC',
    );
    return maps.map((m) => NoteModel.fromMap(m)).toList();
  }

  Future<void> updateNote(NoteModel note) async {
    final db = await database;
    await db.update(
      'notes',
      note.toMap(),
      where: 'id = ?',
      whereArgs: [note.id],
    );
  }

  Future<void> deleteNote(String id) async {
    final db = await database;
    await db.delete('notes', where: 'id = ?', whereArgs: [id]);
  }

  Future<Map<String, int>> getCategoryStats() async {
    final db = await database;
    final result = await db.rawQuery(
        'SELECT category, COUNT(*) as count FROM notes GROUP BY category');
    return {for (var r in result) r['category'] as String: r['count'] as int};
  }
}
