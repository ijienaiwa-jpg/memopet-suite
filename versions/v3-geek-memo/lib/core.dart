import 'dart:io';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:path/path.dart' as p;

/// 手记模型（保留第二版字段，兼容原数据库）
class Note {
  final String id;
  final String title;
  final String content;
  final String category;
  final int colorIndex;
  final bool favorite;
  final bool pinned;
  final int createdAt;
  final int updatedAt;

  Note({
    required this.id,
    required this.title,
    required this.content,
    this.category = 'life',
    this.colorIndex = 0,
    this.favorite = false,
    this.pinned = false,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'title': title,
        'content': content,
        'category': category,
        'colorIndex': colorIndex,
        'favorite': favorite ? 1 : 0,
        'pinned': pinned ? 1 : 0,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
      };

  factory Note.fromMap(Map<String, Object?> m) => Note(
        id: m['id'] as String,
        title: m['title'] as String? ?? '',
        content: m['content'] as String? ?? '',
        category: m['category'] as String? ?? 'life',
        colorIndex: (m['colorIndex'] as int?) ?? 0,
        favorite: (m['favorite'] as int?) == 1,
        pinned: (m['pinned'] as int?) == 1,
        createdAt: (m['createdAt'] as int?) ?? 0,
        updatedAt: (m['updatedAt'] as int?) ?? 0,
      );

  Note copyWith({
    String? title,
    String? content,
    String? category,
    int? colorIndex,
    bool? favorite,
    bool? pinned,
    int? updatedAt,
  }) =>
      Note(
        id: id,
        title: title ?? this.title,
        content: content ?? this.content,
        category: category ?? this.category,
        colorIndex: colorIndex ?? this.colorIndex,
        favorite: favorite ?? this.favorite,
        pinned: pinned ?? this.pinned,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  int get wordCount => content.replaceAll(RegExp(r'\s'), '').length;
}

/// 待办模型：date 为当地日期 00:00 的毫秒时间戳
class Todo {
  final String id;
  final String title;
  final int date;
  final bool done;
  final int createdAt;

  Todo({
    required this.id,
    required this.title,
    required this.date,
    this.done = false,
    required this.createdAt,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'title': title,
        'date': date,
        'done': done ? 1 : 0,
        'createdAt': createdAt,
      };

  factory Todo.fromMap(Map<String, Object?> m) => Todo(
        id: m['id'] as String,
        title: m['title'] as String? ?? '',
        date: (m['date'] as int?) ?? 0,
        done: (m['done'] as int?) == 1,
        createdAt: (m['createdAt'] as int?) ?? 0,
      );

  Todo copyWith({String? title, int? date, bool? done}) => Todo(
        id: id,
        title: title ?? this.title,
        date: date ?? this.date,
        done: done ?? this.done,
        createdAt: createdAt,
      );
}

class CategoryDef {
  final String id;
  final String name;
  final IconDataLike icon;
  const CategoryDef(this.id, this.name, this.icon);
}

/// 仅存图标名称，避免 core 依赖 Flutter Widgets
enum IconDataLike { all, star, work, bulb, book, check }

const categories = <CategoryDef>[
  CategoryDef('all', '全部', IconDataLike.all),
  CategoryDef('life', '生活', IconDataLike.star),
  CategoryDef('work', '工作', IconDataLike.work),
  CategoryDef('idea', '灵感', IconDataLike.bulb),
  CategoryDef('study', '学习', IconDataLike.book),
];

/// 各主题下的便签底色 / 强调色
const noteColors = <List<int>>[
  [0xFF142B44, 0xFF38E1D0],
  [0xFF2A1D3D, 0xFFC77DFF],
  [0xFF3A2418, 0xFFFF9F43],
  [0xFF12263A, 0xFF4DA6FF],
  [0xFF112E2B, 0xFF3DDC97],
  [0xFF241B2E, 0xFFFF6B9D],
];

/// 本地优先 SQLite 存储
class NoteStore {
  static final NoteStore instance = NoteStore._();
  NoteStore._();
  Database? _db;

  Future<void> init() async {
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }
    _db ??= await openDatabase(
      p.join(await getDatabasesPath(), 'memopet.db'),
      version: 2,
      onCreate: (db, v) async => _createTables(db),
      onUpgrade: (db, oldV, newV) async => _createTables(db),
    );
  }

  Future<void> _createTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS notes (
        id TEXT PRIMARY KEY, title TEXT, content TEXT, category TEXT,
        colorIndex INTEGER, favorite INTEGER, pinned INTEGER,
        createdAt INTEGER, updatedAt INTEGER)
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS todos (
        id TEXT PRIMARY KEY, title TEXT, date INTEGER, done INTEGER, createdAt INTEGER)
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS settings (key TEXT PRIMARY KEY, value TEXT)
    ''');
  }

  Future<Database> _ensure() async {
    if (_db == null) await init();
    return _db!;
  }

  Future<List<Note>> allNotes() async {
    final rows = await (await _ensure()).query('notes');
    return rows.map(Note.fromMap).toList();
  }

  Future<void> upsertNote(Note n) async =>
      (await _ensure()).insert('notes', n.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace);

  Future<void> deleteNote(String id) async =>
      (await _ensure()).delete('notes', where: 'id = ?', whereArgs: [id]);

  Future<List<Todo>> allTodos() async {
    final rows = await (await _ensure()).query('todos', orderBy: 'date ASC');
    return rows.map(Todo.fromMap).toList();
  }

  Future<void> upsertTodo(Todo t) async =>
      (await _ensure()).insert('todos', t.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace);

  Future<void> deleteTodo(String id) async =>
      (await _ensure()).delete('todos', where: 'id = ?', whereArgs: [id]);

  Future<String?> getSetting(String key) async {
    final rows = await (await _ensure())
        .query('settings', where: 'key = ?', whereArgs: [key], limit: 1);
    return rows.isEmpty ? null : rows.first['value'] as String?;
  }

  Future<void> setSetting(String key, String value) async =>
      (await _ensure()).insert('settings', {'key': key, 'value': value},
          conflictAlgorithm: ConflictAlgorithm.replace);
}
