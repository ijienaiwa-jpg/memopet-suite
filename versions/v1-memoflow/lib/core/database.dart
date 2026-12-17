import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'models.dart';

/// 本地优先数据库：所有数据落在设备 SQLite，离线可用。
class AppDatabase {
  static final AppDatabase instance = AppDatabase._();
  AppDatabase._();

  Database? _db;
  final StreamController<void> _changes = StreamController<void>.broadcast();
  Stream<void> get changes => _changes.stream;
  void notifyChanged() => _changes.add(null);

  Future<Database> get database async {
    final db = _db;
    if (db != null) return db;
    _db = await _open();
    return _db!;
  }

  static Future<void> initPlatform() async {
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }
  }

  Future<String> get _dbPath async {
    if (Platform.isAndroid || Platform.isIOS) {
      final dir = await getDatabasesPath();
      return p.join(dir, 'memoflow.db');
    }
    final dir = await getApplicationSupportDirectory();
    final appDir = p.join(dir.path, 'MemoFlow');
    await Directory(appDir).create(recursive: true);
    return p.join(appDir, 'memoflow.db');
  }

  Future<Database> _open() async {
    final path = await _dbPath;
    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        final batch = db.batch();
        batch.execute('''
          CREATE TABLE notes (
            id TEXT PRIMARY KEY, title TEXT NOT NULL, content TEXT NOT NULL,
            folderId TEXT, tagIds TEXT DEFAULT '[]', color TEXT DEFAULT 'default',
            pinned INTEGER DEFAULT 0, favorite INTEGER DEFAULT 0,
            archived INTEGER DEFAULT 0, deleted INTEGER DEFAULT 0,
            createdAt INTEGER NOT NULL, updatedAt INTEGER NOT NULL)
        ''');
        batch.execute('CREATE INDEX idx_notes_updated ON notes(updatedAt DESC)');
        batch.execute('''
          CREATE TABLE note_versions (
            id TEXT PRIMARY KEY, noteId TEXT NOT NULL, title TEXT, content TEXT,
            savedAt INTEGER NOT NULL)
        ''');
        batch.execute('CREATE INDEX idx_versions_note ON note_versions(noteId, savedAt DESC)');
        batch.execute('''
          CREATE TABLE attachments (
            id TEXT PRIMARY KEY, noteId TEXT NOT NULL, path TEXT, name TEXT,
            mime TEXT, size INTEGER, createdAt INTEGER NOT NULL)
        ''');
        batch.execute('''
          CREATE TABLE todos (
            id TEXT PRIMARY KEY, title TEXT NOT NULL, note TEXT,
            priority INTEGER DEFAULT 1, dueAt INTEGER, reminderAt INTEGER,
            done INTEGER DEFAULT 0, completedAt INTEGER, parentId TEXT,
            repeatRule TEXT DEFAULT 'none', orderIndex INTEGER DEFAULT 0,
            createdAt INTEGER NOT NULL, updatedAt INTEGER NOT NULL)
        ''');
        batch.execute('''
          CREATE TABLE folders (
            id TEXT PRIMARY KEY, name TEXT NOT NULL, color TEXT, createdAt INTEGER NOT NULL)
        ''');
        batch.execute('''
          CREATE TABLE tags (id TEXT PRIMARY KEY, name TEXT NOT NULL, color TEXT)
        ''');
        batch.execute('''
          CREATE TABLE sticky_notes (
            id TEXT PRIMARY KEY, content TEXT, x REAL, y REAL, width REAL, height REAL,
            opacity REAL, color TEXT, alwaysOnTop INTEGER DEFAULT 0)
        ''');
        batch.execute('''
          CREATE TABLE focus_sessions (
            id TEXT PRIMARY KEY, startedAt INTEGER, durationSec INTEGER,
            completed INTEGER, mode TEXT, label TEXT)
        ''');
        batch.execute('''
          CREATE TABLE calendar_events (
            id TEXT PRIMARY KEY, title TEXT, startAt INTEGER, endAt INTEGER,
            noteId TEXT, todoId TEXT, color TEXT, allDay INTEGER DEFAULT 0)
        ''');
        batch.execute('CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT)');
        await batch.commit(noResult: true);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        // 预留升级路径；当前版本为 1。
      },
    );
  }

  // ---------------- Notes ----------------
  Future<List<Note>> getNotes({bool includeArchived = false, bool includeDeleted = false}) async {
    final db = await database;
    final where = <String>[];
    if (!includeArchived) where.add('archived = 0');
    if (!includeDeleted) where.add('deleted = 0');
    final rows = await db.query(
      'notes',
      where: where.isEmpty ? null : where.join(' AND '),
      orderBy: 'pinned DESC, updatedAt DESC',
    );
    final notes = rows.map(Note.fromMap).toList();
    final attachments = await db.query('attachments');
    final byNote = <String, List<Attachment>>{};
    for (final row in attachments) {
      final a = Attachment.fromMap(row);
      byNote.putIfAbsent(a.noteId, () => []).add(a);
    }
    return notes.map((n) => n.copyWith(attachments: byNote[n.id] ?? const [])).toList();
  }

  Future<Note?> getNote(String id) async {
    final db = await database;
    final rows = await db.query('notes', where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return null;
    final attachments = await db.query('attachments', where: 'noteId = ?', whereArgs: [id]);
    return Note.fromMap(rows.first).copyWith(
      attachments: attachments.map(Attachment.fromMap).toList(),
    );
  }

  Future<void> saveNote(Note note, {bool version = true}) async {
    final db = await database;
    final old = await getNote(note.id);
    final now = DateTime.now().millisecondsSinceEpoch;
    final toSave = note.copyWith(updatedAt: now);
    await db.insert('notes', toSave.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
    if (version && old != null && old.content != note.content && old.title != note.title) {
      // 限制每个笔记最多 30 个历史版本
      final count = Sqflite.firstIntValue(await db.rawQuery(
          'SELECT COUNT(*) FROM note_versions WHERE noteId = ?', [note.id])) ?? 0;
      if (count >= 30) {
        final oldest = await db.query('note_versions',
            where: 'noteId = ?', whereArgs: [note.id], orderBy: 'savedAt ASC', limit: 1);
        if (oldest.isNotEmpty) {
          await db.delete('note_versions', where: 'id = ?', whereArgs: [oldest.first['id']]);
        }
      }
      await db.insert('note_versions', NoteVersion(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        noteId: note.id,
        title: old.title,
        content: old.content,
        savedAt: now,
      ).toMap());
    }
    notifyChanged();
  }

  Future<void> deleteNote(String id, {bool permanent = false}) async {
    final db = await database;
    if (permanent) {
      await db.delete('notes', where: 'id = ?', whereArgs: [id]);
      await db.delete('note_versions', where: 'noteId = ?', whereArgs: [id]);
      await db.delete('attachments', where: 'noteId = ?', whereArgs: [id]);
    } else {
      await db.update('notes', {'deleted': 1, 'updatedAt': DateTime.now().millisecondsSinceEpoch},
          where: 'id = ?', whereArgs: [id]);
    }
    notifyChanged();
  }

  Future<void> restoreNote(String id) async {
    final db = await database;
    await db.update('notes', {'deleted': 0}, where: 'id = ?', whereArgs: [id]);
    notifyChanged();
  }

  Future<List<NoteVersion>> getVersions(String noteId) async {
    final db = await database;
    final rows = await db.query('note_versions',
        where: 'noteId = ?', whereArgs: [noteId], orderBy: 'savedAt DESC');
    return rows.map(NoteVersion.fromMap).toList();
  }

  Future<void> addAttachment(Attachment a) async {
    final db = await database;
    await db.insert('attachments', a.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    notifyChanged();
  }

  Future<void> deleteAttachment(String id) async {
    final db = await database;
    await db.delete('attachments', where: 'id = ?', whereArgs: [id]);
    notifyChanged();
  }

  // ---------------- Todos ----------------
  Future<List<Todo>> getTodos() async {
    final db = await database;
    final rows = await db.query('todos', orderBy: 'done ASC, dueAt ASC, orderIndex ASC');
    return rows.map(Todo.fromMap).toList();
  }

  Future<void> saveTodo(Todo todo) async {
    final db = await database;
    await db.insert('todos', todo.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    notifyChanged();
  }

  Future<void> toggleTodo(String id) async {
    final db = await database;
    final rows = await db.query('todos', where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return;
    final todo = Todo.fromMap(rows.first);
    final now = DateTime.now().millisecondsSinceEpoch;
    final done = !todo.done;
    int? nextDue = todo.dueAt;
    if (done && todo.repeatRule != 'none' && todo.dueAt != null) {
      final base = DateTime.fromMillisecondsSinceEpoch(todo.dueAt!);
      switch (todo.repeatRule) {
        case 'daily':
          nextDue = base.add(const Duration(days: 1)).millisecondsSinceEpoch;
          break;
        case 'weekly':
          nextDue = base.add(const Duration(days: 7)).millisecondsSinceEpoch;
          break;
        case 'monthly':
          nextDue = DateTime(base.year, base.month + 1, base.day, base.hour, base.minute)
              .millisecondsSinceEpoch;
          break;
      }
    }
    await db.update('todos', {
      'done': done ? 1 : 0,
      'completedAt': done ? now : null,
      'dueAt': done ? nextDue : todo.dueAt,
      'updatedAt': now,
    }, where: 'id = ?', whereArgs: [id]);
    notifyChanged();
  }

  Future<void> deleteTodo(String id) async {
    final db = await database;
    await db.delete('todos', where: 'id = ?', whereArgs: [id]);
    await db.delete('todos', where: 'parentId = ?', whereArgs: [id]);
    await db.delete('calendar_events', where: 'todoId = ?', whereArgs: [id]);
    notifyChanged();
  }

  // ---------------- Folders & Tags ----------------
  Future<List<Folder>> getFolders() async {
    final db = await database;
    return (await db.query('folders', orderBy: 'createdAt ASC')).map(Folder.fromMap).toList();
  }

  Future<void> saveFolder(Folder f) async {
    final db = await database;
    await db.insert('folders', f.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    notifyChanged();
  }

  Future<void> deleteFolder(String id) async {
    final db = await database;
    await db.update('notes', {'folderId': null}, where: 'folderId = ?', whereArgs: [id]);
    await db.delete('folders', where: 'id = ?', whereArgs: [id]);
    notifyChanged();
  }

  Future<List<Tag>> getTags() async {
    final db = await database;
    return (await db.query('tags', orderBy: 'name ASC')).map(Tag.fromMap).toList();
  }

  Future<void> saveTag(Tag t) async {
    final db = await database;
    await db.insert('tags', t.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    notifyChanged();
  }

  Future<void> deleteTag(String id) async {
    final db = await database;
    await db.delete('tags', where: 'id = ?', whereArgs: [id]);
    final notes = await getNotes(includeArchived: true, includeDeleted: true);
    for (final n in notes) {
      if (n.tagIds.contains(id)) {
        await saveNote(n.copyWith(tagIds: n.tagIds.where((x) => x != id).toList()), version: false);
      }
    }
  }

  // ---------------- Sticky notes ----------------
  Future<List<StickyNote>> getStickies() async {
    final db = await database;
    return (await db.query('sticky_notes')).map(StickyNote.fromMap).toList();
  }

  Future<void> saveSticky(StickyNote s) async {
    final db = await database;
    await db.insert('sticky_notes', s.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    notifyChanged();
  }

  Future<void> deleteSticky(String id) async {
    final db = await database;
    await db.delete('sticky_notes', where: 'id = ?', whereArgs: [id]);
    notifyChanged();
  }

  // ---------------- Focus ----------------
  Future<List<FocusSession>> getFocusSessions({int limit = 200}) async {
    final db = await database;
    final rows = await db.query('focus_sessions', orderBy: 'startedAt DESC', limit: limit);
    return rows.map(FocusSession.fromMap).toList();
  }

  Future<void> saveFocusSession(FocusSession s) async {
    final db = await database;
    await db.insert('focus_sessions', s.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    notifyChanged();
  }

  // ---------------- Calendar ----------------
  Future<List<CalendarEvent>> getEvents() async {
    final db = await database;
    return (await db.query('calendar_events', orderBy: 'startAt ASC'))
        .map(CalendarEvent.fromMap)
        .toList();
  }

  Future<void> saveEvent(CalendarEvent e) async {
    final db = await database;
    await db.insert('calendar_events', e.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    notifyChanged();
  }

  Future<void> deleteEvent(String id) async {
    final db = await database;
    await db.delete('calendar_events', where: 'id = ?', whereArgs: [id]);
    notifyChanged();
  }

  // ---------------- Settings ----------------
  Future<AppSettings> getSettings() async {
    final db = await database;
    final rows = await db.query('settings');
    final map = <String, Object?>{};
    for (final r in rows) {
      map[r['key'] as String] = r['value'];
    }
    // 数值/布尔从字符串还原
    final decoded = <String, Object?>{...map};
    for (final k in ['lockEnabled', 'aiEnabled', 'syncEnabled']) {
      final v = decoded[k];
      if (v is String) decoded[k] = v == '1' ? 1 : 0;
      else if (v is bool) decoded[k] = v ? 1 : 0;
    }
    for (final k in ['fontSize', 'lastSyncAt']) {
      final v = decoded[k];
      if (v is String) decoded[k] = num.tryParse(v);
    }
    return AppSettings.fromMap(decoded);
  }

  Future<void> saveSettings(AppSettings s) async {
    final db = await database;
    final batch = db.batch();
    for (final entry in s.toMap().entries) {
      batch.insert('settings', {'key': entry.key, 'value': '${entry.value}'},
          conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
    notifyChanged();
  }

  Future<void> setSetting(String key, Object? value) async {
    final db = await database;
    await db.insert('settings', {'key': key, 'value': '$value'},
        conflictAlgorithm: ConflictAlgorithm.replace);
    notifyChanged();
  }

  // ---------------- Backup & Restore ----------------
  Future<Map<String, dynamic>> exportAll() async {
    return {
      'app': 'MemoFlow',
      'version': 1,
      'exportedAt': DateTime.now().millisecondsSinceEpoch,
      'notes': (await getNotes(includeArchived: true, includeDeleted: true))
          .map((e) => e.toJson())
          .toList(),
      'todos': (await getTodos()).map((e) => e.toJson()).toList(),
      'folders': (await getFolders()).map((e) => e.toJson()).toList(),
      'tags': (await getTags()).map((e) => e.toJson()).toList(),
      'stickies': (await getStickies()).map((e) => e.toJson()).toList(),
      'focus': (await getFocusSessions()).map((e) => e.toJson()).toList(),
      'events': (await getEvents()).map((e) => e.toJson()).toList(),
      'settings': (await getSettings()).toMap(),
    };
  }

  Future<void> importAll(Map<String, dynamic> data, {bool merge = false}) async {
    final db = await database;
    if (!merge) {
      for (final table in [
        'notes', 'note_versions', 'attachments', 'todos', 'folders', 'tags',
        'sticky_notes', 'focus_sessions', 'calendar_events'
      ]) {
        await db.delete(table);
      }
    }
    for (final raw in (data['notes'] as List?) ?? []) {
      final n = Note.fromJson(raw as Map<String, dynamic>);
      await db.insert('notes', n.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
      for (final a in n.attachments) {
        await db.insert('attachments', a.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
      }
    }
    for (final raw in (data['todos'] as List?) ?? []) {
      await db.insert('todos', Todo.fromJson(raw as Map<String, dynamic>).toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace);
    }
    for (final raw in (data['folders'] as List?) ?? []) {
      await db.insert('folders', Folder.fromJson(raw as Map<String, dynamic>).toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace);
    }
    for (final raw in (data['tags'] as List?) ?? []) {
      await db.insert('tags', Tag.fromJson(raw as Map<String, dynamic>).toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace);
    }
    for (final raw in (data['stickies'] as List?) ?? []) {
      await db.insert('sticky_notes', StickyNote.fromJson(raw as Map<String, dynamic>).toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace);
    }
    for (final raw in (data['focus'] as List?) ?? []) {
      await db.insert('focus_sessions', FocusSession.fromJson(raw as Map<String, dynamic>).toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace);
    }
    for (final raw in (data['events'] as List?) ?? []) {
      await db.insert('calendar_events', CalendarEvent.fromJson(raw as Map<String, dynamic>).toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace);
    }
    notifyChanged();
  }

  Future<void> clearAll() async {
    final db = await database;
    for (final table in [
      'notes', 'note_versions', 'attachments', 'todos', 'folders', 'tags',
      'sticky_notes', 'focus_sessions', 'calendar_events'
    ]) {
      await db.delete(table);
    }
    notifyChanged();
  }
}
