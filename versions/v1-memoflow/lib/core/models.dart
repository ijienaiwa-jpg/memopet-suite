import 'dart:convert';

/// 备忘录数据模型
class Note {
  final String id;
  final String title;
  final String content;
  final String? folderId;
  final List<String> tagIds;
  final String color;
  final bool pinned;
  final bool favorite;
  final bool archived;
  final bool deleted;
  final int createdAt;
  final int updatedAt;
  final List<Attachment> attachments;

  const Note({
    required this.id,
    required this.title,
    required this.content,
    this.folderId,
    this.tagIds = const [],
    this.color = 'default',
    this.pinned = false,
    this.favorite = false,
    this.archived = false,
    this.deleted = false,
    required this.createdAt,
    required this.updatedAt,
    this.attachments = const [],
  });

  int get wordCount => content.replaceAll(RegExp(r'\s'), '').length;

  Map<String, Object?> toMap() => {
        'id': id,
        'title': title,
        'content': content,
        'folderId': folderId,
        'tagIds': jsonEncode(tagIds),
        'color': color,
        'pinned': pinned ? 1 : 0,
        'favorite': favorite ? 1 : 0,
        'archived': archived ? 1 : 0,
        'deleted': deleted ? 1 : 0,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
      };

  factory Note.fromMap(Map<String, Object?> m) => Note(
        id: m['id'] as String,
        title: m['title'] as String? ?? '',
        content: m['content'] as String? ?? '',
        folderId: m['folderId'] as String?,
        tagIds: (() {
          try {
            final raw = m['tagIds'] as String?;
            if (raw == null || raw.isEmpty) return <String>[];
            return List<String>.from(jsonDecode(raw) as List);
          } catch (_) {
            return <String>[];
          }
        })(),
        color: m['color'] as String? ?? 'default',
        pinned: (m['pinned'] as int?) == 1,
        favorite: (m['favorite'] as int?) == 1,
        archived: (m['archived'] as int?) == 1,
        deleted: (m['deleted'] as int?) == 1,
        createdAt: (m['createdAt'] as int?) ?? 0,
        updatedAt: (m['updatedAt'] as int?) ?? 0,
      );

  Note copyWith({
    String? id,
    String? title,
    String? content,
    String? folderId,
    List<String>? tagIds,
    String? color,
    bool? pinned,
    bool? favorite,
    bool? archived,
    bool? deleted,
    int? createdAt,
    int? updatedAt,
    List<Attachment>? attachments,
  }) =>
      Note(
        id: id ?? this.id,
        title: title ?? this.title,
        content: content ?? this.content,
        folderId: folderId ?? this.folderId,
        tagIds: tagIds ?? this.tagIds,
        color: color ?? this.color,
        pinned: pinned ?? this.pinned,
        favorite: favorite ?? this.favorite,
        archived: archived ?? this.archived,
        deleted: deleted ?? this.deleted,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        attachments: attachments ?? this.attachments,
      );

  Map<String, dynamic> toJson() => {
        ...toMap(),
        'attachments': attachments.map((a) => a.toJson()).toList(),
      };

  factory Note.fromJson(Map<String, dynamic> j) => Note.fromMap(j).copyWith(
        attachments: ((j['attachments'] as List?) ?? [])
            .map((e) => Attachment.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class Attachment {
  final String id;
  final String noteId;
  final String path;
  final String name;
  final String mime;
  final int size;
  final int createdAt;

  const Attachment({
    required this.id,
    required this.noteId,
    required this.path,
    required this.name,
    required this.mime,
    required this.size,
    required this.createdAt,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'noteId': noteId,
        'path': path,
        'name': name,
        'mime': mime,
        'size': size,
        'createdAt': createdAt,
      };

  factory Attachment.fromMap(Map<String, Object?> m) => Attachment(
        id: m['id'] as String,
        noteId: m['noteId'] as String,
        path: m['path'] as String? ?? '',
        name: m['name'] as String? ?? '附件',
        mime: m['mime'] as String? ?? '',
        size: (m['size'] as int?) ?? 0,
        createdAt: (m['createdAt'] as int?) ?? 0,
      );

  Map<String, dynamic> toJson() => Map<String, dynamic>.from(toMap());
  factory Attachment.fromJson(Map<String, dynamic> j) => Attachment.fromMap(j);
}

class NoteVersion {
  final String id;
  final String noteId;
  final String title;
  final String content;
  final int savedAt;

  const NoteVersion({
    required this.id,
    required this.noteId,
    required this.title,
    required this.content,
    required this.savedAt,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'noteId': noteId,
        'title': title,
        'content': content,
        'savedAt': savedAt,
      };

  factory NoteVersion.fromMap(Map<String, Object?> m) => NoteVersion(
        id: m['id'] as String,
        noteId: m['noteId'] as String,
        title: m['title'] as String? ?? '',
        content: m['content'] as String? ?? '',
        savedAt: (m['savedAt'] as int?) ?? 0,
      );
}

/// 待办事项，parentId 为空表示顶级任务
class Todo {
  final String id;
  final String title;
  final String note;
  final int priority; // 0 低 1 中 2 高 3 紧急
  final int? dueAt;
  final int? reminderAt;
  final bool done;
  final int? completedAt;
  final String? parentId;
  final String repeatRule; // none/daily/weekly/monthly
  final int orderIndex;
  final int createdAt;
  final int updatedAt;

  const Todo({
    required this.id,
    required this.title,
    this.note = '',
    this.priority = 1,
    this.dueAt,
    this.reminderAt,
    this.done = false,
    this.completedAt,
    this.parentId,
    this.repeatRule = 'none',
    this.orderIndex = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'title': title,
        'note': note,
        'priority': priority,
        'dueAt': dueAt,
        'reminderAt': reminderAt,
        'done': done ? 1 : 0,
        'completedAt': completedAt,
        'parentId': parentId,
        'repeatRule': repeatRule,
        'orderIndex': orderIndex,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
      };

  factory Todo.fromMap(Map<String, Object?> m) => Todo(
        id: m['id'] as String,
        title: m['title'] as String? ?? '',
        note: m['note'] as String? ?? '',
        priority: (m['priority'] as int?) ?? 1,
        dueAt: m['dueAt'] as int?,
        reminderAt: m['reminderAt'] as int?,
        done: (m['done'] as int?) == 1,
        completedAt: m['completedAt'] as int?,
        parentId: m['parentId'] as String?,
        repeatRule: m['repeatRule'] as String? ?? 'none',
        orderIndex: (m['orderIndex'] as int?) ?? 0,
        createdAt: (m['createdAt'] as int?) ?? 0,
        updatedAt: (m['updatedAt'] as int?) ?? 0,
      );

  Todo copyWith({
    String? title,
    String? note,
    int? priority,
    int? dueAt,
    bool clearDue = false,
    int? reminderAt,
    bool clearReminder = false,
    bool? done,
    int? completedAt,
    String? parentId,
    String? repeatRule,
    int? orderIndex,
    int? updatedAt,
  }) =>
      Todo(
        id: id,
        title: title ?? this.title,
        note: note ?? this.note,
        priority: priority ?? this.priority,
        dueAt: clearDue ? null : (dueAt ?? this.dueAt),
        reminderAt: clearReminder ? null : (reminderAt ?? this.reminderAt),
        done: done ?? this.done,
        completedAt: completedAt ?? this.completedAt,
        parentId: parentId ?? this.parentId,
        repeatRule: repeatRule ?? this.repeatRule,
        orderIndex: orderIndex ?? this.orderIndex,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  Map<String, dynamic> toJson() => Map<String, dynamic>.from(toMap());
  factory Todo.fromJson(Map<String, dynamic> j) => Todo.fromMap(j);
}

class Folder {
  final String id;
  final String name;
  final String color;
  final int createdAt;

  const Folder({
    required this.id,
    required this.name,
    this.color = 'default',
    required this.createdAt,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'color': color,
        'createdAt': createdAt,
      };
  factory Folder.fromMap(Map<String, Object?> m) => Folder(
        id: m['id'] as String,
        name: m['name'] as String? ?? '未命名',
        color: m['color'] as String? ?? 'default',
        createdAt: (m['createdAt'] as int?) ?? 0,
      );
  Map<String, dynamic> toJson() => Map<String, dynamic>.from(toMap());
  factory Folder.fromJson(Map<String, dynamic> j) => Folder.fromMap(j);
}

class Tag {
  final String id;
  final String name;
  final String color;
  const Tag({required this.id, required this.name, this.color = 'default'});
  Map<String, Object?> toMap() => {'id': id, 'name': name, 'color': color};
  factory Tag.fromMap(Map<String, Object?> m) => Tag(
        id: m['id'] as String,
        name: m['name'] as String? ?? '',
        color: m['color'] as String? ?? 'default',
      );
  Map<String, dynamic> toJson() => Map<String, dynamic>.from(toMap());
  factory Tag.fromJson(Map<String, dynamic> j) => Tag.fromMap(j);
}

class StickyNote {
  final String id;
  final String content;
  final double x;
  final double y;
  final double width;
  final double height;
  final double opacity;
  final String color;
  final bool alwaysOnTop;

  const StickyNote({
    required this.id,
    required this.content,
    this.x = 60,
    this.y = 60,
    this.width = 240,
    this.height = 180,
    this.opacity = 0.92,
    this.color = 'yellow',
    this.alwaysOnTop = false,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'content': content,
        'x': x,
        'y': y,
        'width': width,
        'height': height,
        'opacity': opacity,
        'color': color,
        'alwaysOnTop': alwaysOnTop ? 1 : 0,
      };
  factory StickyNote.fromMap(Map<String, Object?> m) => StickyNote(
        id: m['id'] as String,
        content: m['content'] as String? ?? '',
        x: (m['x'] as num?)?.toDouble() ?? 60,
        y: (m['y'] as num?)?.toDouble() ?? 60,
        width: (m['width'] as num?)?.toDouble() ?? 240,
        height: (m['height'] as num?)?.toDouble() ?? 180,
        opacity: (m['opacity'] as num?)?.toDouble() ?? 0.92,
        color: m['color'] as String? ?? 'yellow',
        alwaysOnTop: (m['alwaysOnTop'] as int?) == 1,
      );
  StickyNote copyWith({
    String? content,
    double? x,
    double? y,
    double? width,
    double? height,
    double? opacity,
    String? color,
    bool? alwaysOnTop,
  }) =>
      StickyNote(
        id: id,
        content: content ?? this.content,
        x: x ?? this.x,
        y: y ?? this.y,
        width: width ?? this.width,
        height: height ?? this.height,
        opacity: opacity ?? this.opacity,
        color: color ?? this.color,
        alwaysOnTop: alwaysOnTop ?? this.alwaysOnTop,
      );
  Map<String, dynamic> toJson() => Map<String, dynamic>.from(toMap());
  factory StickyNote.fromJson(Map<String, dynamic> j) => StickyNote.fromMap(j);
}

class FocusSession {
  final String id;
  final int startedAt;
  final int durationSec;
  final bool completed;
  final String mode;
  final String label;
  const FocusSession({
    required this.id,
    required this.startedAt,
    required this.durationSec,
    required this.completed,
    required this.mode,
    required this.label,
  });
  Map<String, Object?> toMap() => {
        'id': id,
        'startedAt': startedAt,
        'durationSec': durationSec,
        'completed': completed ? 1 : 0,
        'mode': mode,
        'label': label,
      };
  factory FocusSession.fromMap(Map<String, Object?> m) => FocusSession(
        id: m['id'] as String,
        startedAt: (m['startedAt'] as int?) ?? 0,
        durationSec: (m['durationSec'] as int?) ?? 0,
        completed: (m['completed'] as int?) == 1,
        mode: m['mode'] as String? ?? 'focus',
        label: m['label'] as String? ?? '',
      );
  Map<String, dynamic> toJson() => Map<String, dynamic>.from(toMap());
  factory FocusSession.fromJson(Map<String, dynamic> j) => FocusSession.fromMap(j);
}

class CalendarEvent {
  final String id;
  final String title;
  final int startAt;
  final int endAt;
  final String? noteId;
  final String? todoId;
  final String color;
  final bool allDay;
  const CalendarEvent({
    required this.id,
    required this.title,
    required this.startAt,
    required this.endAt,
    this.noteId,
    this.todoId,
    this.color = 'primary',
    this.allDay = false,
  });
  Map<String, Object?> toMap() => {
        'id': id,
        'title': title,
        'startAt': startAt,
        'endAt': endAt,
        'noteId': noteId,
        'todoId': todoId,
        'color': color,
        'allDay': allDay ? 1 : 0,
      };
  factory CalendarEvent.fromMap(Map<String, Object?> m) => CalendarEvent(
        id: m['id'] as String,
        title: m['title'] as String? ?? '',
        startAt: (m['startAt'] as int?) ?? 0,
        endAt: (m['endAt'] as int?) ?? 0,
        noteId: m['noteId'] as String?,
        todoId: m['todoId'] as String?,
        color: m['color'] as String? ?? 'primary',
        allDay: (m['allDay'] as int?) == 1,
      );
  Map<String, dynamic> toJson() => Map<String, dynamic>.from(toMap());
  factory CalendarEvent.fromJson(Map<String, dynamic> j) => CalendarEvent.fromMap(j);
}

class AppSettings {
  final String themeMode; // system/light/dark
  final String locale; // zh/en
  final bool lockEnabled;
  final String lockPin;
  final String fontFamily;
  final double fontSize;
  final bool aiEnabled;
  final String aiBaseUrl;
  final String aiApiKey;
  final String aiModel;
  final bool syncEnabled;
  final String syncUrl;
  final String syncKey;
  final int lastSyncAt;
  final String whiteNoise;

  const AppSettings({
    this.themeMode = 'system',
    this.locale = 'zh',
    this.lockEnabled = false,
    this.lockPin = '',
    this.fontFamily = 'system',
    this.fontSize = 15,
    this.aiEnabled = false,
    this.aiBaseUrl = 'https://api.openai.com/v1',
    this.aiApiKey = '',
    this.aiModel = 'gpt-4o-mini',
    this.syncEnabled = false,
    this.syncUrl = '',
    this.syncKey = '',
    this.lastSyncAt = 0,
    this.whiteNoise = 'none',
  });

  Map<String, Object?> toMap() => {
        'themeMode': themeMode,
        'locale': locale,
        'lockEnabled': lockEnabled ? 1 : 0,
        'lockPin': lockPin,
        'fontFamily': fontFamily,
        'fontSize': fontSize,
        'aiEnabled': aiEnabled ? 1 : 0,
        'aiBaseUrl': aiBaseUrl,
        'aiApiKey': aiApiKey,
        'aiModel': aiModel,
        'syncEnabled': syncEnabled ? 1 : 0,
        'syncUrl': syncUrl,
        'syncKey': syncKey,
        'lastSyncAt': lastSyncAt,
        'whiteNoise': whiteNoise,
      };

  factory AppSettings.fromMap(Map<String, Object?> m) => AppSettings(
        themeMode: m['themeMode'] as String? ?? 'system',
        locale: m['locale'] as String? ?? 'zh',
        lockEnabled: (m['lockEnabled'] as int?) == 1,
        lockPin: m['lockPin'] as String? ?? '',
        fontFamily: m['fontFamily'] as String? ?? 'system',
        fontSize: (m['fontSize'] as num?)?.toDouble() ?? 15,
        aiEnabled: (m['aiEnabled'] as int?) == 1,
        aiBaseUrl: m['aiBaseUrl'] as String? ?? 'https://api.openai.com/v1',
        aiApiKey: m['aiApiKey'] as String? ?? '',
        aiModel: m['aiModel'] as String? ?? 'gpt-4o-mini',
        syncEnabled: (m['syncEnabled'] as int?) == 1,
        syncUrl: m['syncUrl'] as String? ?? '',
        syncKey: m['syncKey'] as String? ?? '',
        lastSyncAt: (m['lastSyncAt'] as int?) ?? 0,
        whiteNoise: m['whiteNoise'] as String? ?? 'none',
      );

  AppSettings copyWith({
    String? themeMode,
    String? locale,
    bool? lockEnabled,
    String? lockPin,
    String? fontFamily,
    double? fontSize,
    bool? aiEnabled,
    String? aiBaseUrl,
    String? aiApiKey,
    String? aiModel,
    bool? syncEnabled,
    String? syncUrl,
    String? syncKey,
    int? lastSyncAt,
    String? whiteNoise,
  }) =>
      AppSettings(
        themeMode: themeMode ?? this.themeMode,
        locale: locale ?? this.locale,
        lockEnabled: lockEnabled ?? this.lockEnabled,
        lockPin: lockPin ?? this.lockPin,
        fontFamily: fontFamily ?? this.fontFamily,
        fontSize: fontSize ?? this.fontSize,
        aiEnabled: aiEnabled ?? this.aiEnabled,
        aiBaseUrl: aiBaseUrl ?? this.aiBaseUrl,
        aiApiKey: aiApiKey ?? this.aiApiKey,
        aiModel: aiModel ?? this.aiModel,
        syncEnabled: syncEnabled ?? this.syncEnabled,
        syncUrl: syncUrl ?? this.syncUrl,
        syncKey: syncKey ?? this.syncKey,
        lastSyncAt: lastSyncAt ?? this.lastSyncAt,
        whiteNoise: whiteNoise ?? this.whiteNoise,
      );
}
