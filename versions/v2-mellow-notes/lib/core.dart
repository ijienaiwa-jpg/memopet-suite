import 'dart:io';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:path/path.dart' as p;

/// 备忘录数据模型
class Note {
  final String id;
  final String title;
  final String content;
  final String category; // all/work/life/idea/study 对应分类 id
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

/// 分类定义
class CategoryDef {
  final String id;
  final String name;
  final int color;
  final String emoji;
  const CategoryDef(this.id, this.name, this.color, this.emoji);
}

const categories = <CategoryDef>[
  CategoryDef('life', '生活', 0xFF57C7A3, '🌿'),
  CategoryDef('work', '工作', 0xFF7286F6, '💼'),
  CategoryDef('idea', '灵感', 0xFFA98BF4, '💡'),
  CategoryDef('study', '学习', 0xFFF4B740, '📚'),
];

/// 卡片配色（浅色便签）
const noteColors = <List<int>>[
  [0xFFFFF6E3, 0xFFF4B740], // 奶油黄
  [0xFFFDEBF0, 0xFFFF90AC], // 蜜桃粉
  [0xFFE7F7F0, 0xFF57C7A3], // 薄荷绿
  [0xFFEAF0FF, 0xFF7286F6], // 晴空蓝
  [0xFFF2EBFF, 0xFFA98BF4], // 薰衣草
  [0xFFFFFFFF, 0xFF9AA5C8], // 云朵白
];

/// SQLite 本地存储（本地优先，离线可用）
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
      version: 1,
      onCreate: (db, v) async {
        await db.execute('''
          CREATE TABLE notes (
            id TEXT PRIMARY KEY,
            title TEXT,
            content TEXT,
            category TEXT,
            colorIndex INTEGER,
            favorite INTEGER,
            pinned INTEGER,
            createdAt INTEGER,
            updatedAt INTEGER
          )
        ''');
      },
    );
  }

  Future<List<Note>> all() async {
    final d = await _ensure();
    final rows = await d.query('notes');
    return rows.map(Note.fromMap).toList();
  }

  Future<void> upsert(Note n) async {
    final d = await _ensure();
    await d.insert('notes', n.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> delete(String id) async {
    final d = await _ensure();
    await d.delete('notes', where: 'id = ?', whereArgs: [id]);
  }

  Future<Database> _ensure() async {
    if (_db == null) await init();
    return _db!;
  }
}
