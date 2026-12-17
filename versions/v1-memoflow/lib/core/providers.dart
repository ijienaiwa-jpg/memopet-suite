import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import 'database.dart';
import 'models.dart';

final dbProvider = Provider<AppDatabase>((ref) => AppDatabase.instance);

/// 将数据库变更事件转换为可刷新的流
Stream<T> _watch<T>(Future<T> Function() loader) async* {
  yield await loader();
  await for (final _ in AppDatabase.instance.changes) {
    yield await loader();
  }
}

final notesProvider = StreamProvider<List<Note>>((ref) =>
    _watch(() => AppDatabase.instance.getNotes()));

final allNotesProvider = StreamProvider<List<Note>>((ref) =>
    _watch(() => AppDatabase.instance.getNotes(includeArchived: true, includeDeleted: true)));

final todosProvider = StreamProvider<List<Todo>>((ref) =>
    _watch(() => AppDatabase.instance.getTodos()));

final foldersProvider = StreamProvider<List<Folder>>((ref) =>
    _watch(() => AppDatabase.instance.getFolders()));

final tagsProvider = StreamProvider<List<Tag>>((ref) =>
    _watch(() => AppDatabase.instance.getTags()));

final stickiesProvider = StreamProvider<List<StickyNote>>((ref) =>
    _watch(() => AppDatabase.instance.getStickies()));

final focusSessionsProvider = StreamProvider<List<FocusSession>>((ref) =>
    _watch(() => AppDatabase.instance.getFocusSessions()));

final eventsProvider = StreamProvider<List<CalendarEvent>>((ref) =>
    _watch(() => AppDatabase.instance.getEvents()));

final settingsProvider = StreamProvider<AppSettings>((ref) =>
    _watch(() => AppDatabase.instance.getSettings()));

/// 当前选中的文件夹（null = 全部）
final selectedFolderProvider = StateProvider<String?>((ref) => null);
/// 当前笔记筛选视图
final noteViewProvider = StateProvider<String>((ref) => 'all'); // all/favorites/archived/trash
/// 全局搜索关键词
final searchQueryProvider = StateProvider<String>((ref) => '');
/// 当前打开的笔记 ID
final openNoteIdProvider = StateProvider<String?>((ref) => null);

/// 选中文件夹 + 搜索 + 视图 过滤后的笔记
final filteredNotesProvider = Provider<AsyncValue<List<Note>>>((ref) {
  final notesAsync = ref.watch(allNotesProvider);
  final folder = ref.watch(selectedFolderProvider);
  final view = ref.watch(noteViewProvider);
  final query = ref.watch(searchQueryProvider).trim().toLowerCase();
  return notesAsync.whenData((notes) {
    var list = notes.where((n) {
      switch (view) {
        case 'favorites':
          return n.favorite && !n.deleted && !n.archived;
        case 'archived':
          return n.archived && !n.deleted;
        case 'trash':
          return n.deleted;
        default:
          return !n.deleted && !n.archived;
      }
    }).toList();
    if (folder != null) list = list.where((n) => n.folderId == folder).toList();
    if (query.isNotEmpty) {
      list = list
          .where((n) =>
              n.title.toLowerCase().contains(query) || n.content.toLowerCase().contains(query))
          .toList();
    }
    return list;
  });
});

/// 今日待办（含逾期未完成）
final todayTodosProvider = Provider<AsyncValue<List<Todo>>>((ref) {
  final todosAsync = ref.watch(todosProvider);
  return todosAsync.whenData((todos) {
    final now = DateTime.now();
    final todayEnd = DateTime(now.year, now.month, now.day + 1).millisecondsSinceEpoch;
    return todos.where((t) {
      if (t.done || t.parentId != null) return false;
      if (t.dueAt == null) return true;
      return t.dueAt! <= todayEnd;
    }).toList();
  });
});

/// 今日专注统计
final todayFocusProvider = Provider<AsyncValue<Map<String, int>>>((ref) {
  final sessionsAsync = ref.watch(focusSessionsProvider);
  return sessionsAsync.whenData((sessions) {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day).millisecondsSinceEpoch;
    final today = sessions.where((s) => s.startedAt >= start && s.mode == 'focus').toList();
    return {
      'minutes': today.fold<int>(0, (sum, s) => sum + (s.durationSec ~/ 60)),
      'count': today.length,
    };
  });
});
