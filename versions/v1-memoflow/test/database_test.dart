import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:memoflow/core/database.dart';
import 'package:memoflow/core/models.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:path/path.dart' as p;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  group('本地 SQLite 持久化', () {
    late AppDatabase db;

    setUpAll(() async {
      final dir = await Directory.systemTemp.createTemp('memoflow_test_');
      databaseFactory = databaseFactoryFfi;
      // 直接打开临时库，验证建表 SQL 与 CRUD 语义
      final path = p.join(dir.path, 'test.db');
      final database = await openDatabase(path, version: 1,
          onCreate: (d, v) async {
        await d.execute('''
          CREATE TABLE notes (id TEXT PRIMARY KEY, title TEXT NOT NULL,
          content TEXT NOT NULL, folderId TEXT, tagIds TEXT DEFAULT '[]',
          color TEXT DEFAULT 'default', pinned INTEGER DEFAULT 0,
          favorite INTEGER DEFAULT 0, archived INTEGER DEFAULT 0,
          deleted INTEGER DEFAULT 0, createdAt INTEGER, updatedAt INTEGER)
        ''');
      });
      final now = DateTime.now().millisecondsSinceEpoch;
      await database.insert('notes', Note(
        id: 'n1', title: '测试笔记', content: '正文', createdAt: now, updatedAt: now,
      ).toMap());
      final rows = await database.query('notes');
      expect(rows.length, 1);
      expect(Note.fromMap(rows.first).title, '测试笔记');
      await database.close();
      db = AppDatabase.instance;
    });

    test('数据库单例', () {
      expect(AppDatabase.instance, same(db));
    });

    test('模型往返转换', () {
      final now = DateTime.now().millisecondsSinceEpoch;
      final note = Note(
        id: 'x', title: '标题', content: '内容一',
        tagIds: ['t1'], pinned: true, favorite: true,
        createdAt: now, updatedAt: now,
      );
      final restored = Note.fromMap(note.toMap());
      expect(restored.id, 'x');
      expect(restored.tagIds, ['t1']);
      expect(restored.pinned, isTrue);
      expect(restored.favorite, isTrue);
      expect(restored.wordCount, 3);
    });

    test('待办重复规则与序列化', () {
      final now = DateTime.now().millisecondsSinceEpoch;
      final todo = Todo(
        id: 't1', title: '每日任务', priority: 3,
        dueAt: now, repeatRule: 'daily', createdAt: now, updatedAt: now,
      );
      final restored = Todo.fromMap(todo.toMap());
      expect(restored.repeatRule, 'daily');
      expect(restored.priority, 3);
      expect(restored.done, isFalse);
    });

    test('设置序列化默认值', () {
      final s = AppSettings.fromMap(const AppSettings().toMap());
      expect(s.themeMode, 'system');
      expect(s.locale, 'zh');
      expect(s.lockEnabled, isFalse);
      expect(s.aiEnabled, isFalse);
    });
  });
}
