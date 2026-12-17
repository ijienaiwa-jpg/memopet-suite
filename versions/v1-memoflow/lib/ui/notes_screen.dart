import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../core/database.dart';
import '../core/l10n.dart';
import '../core/models.dart';
import '../core/providers.dart';
import '../core/services.dart';
import '../core/theme.dart';
import 'common.dart';
import 'markdown_view.dart';

class NotesScreen extends ConsumerStatefulWidget {
  const NotesScreen({super.key});

  @override
  ConsumerState<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends ConsumerState<NotesScreen> {
  bool get _isDesktop => Platform.isWindows || Platform.isMacOS || Platform.isLinux;
  String? _openId;

  Future<void> _createNote() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final note = Note(
      id: const Uuid().v4(),
      title: '',
      content: '',
      folderId: ref.read(selectedFolderProvider),
      color: 'default',
      createdAt: now,
      updatedAt: now,
    );
    await AppDatabase.instance.saveNote(note, version: false);
    if (mounted) {
      setState(() => _openId = note.id);
      ref.read(openNoteIdProvider.notifier).state = note.id;
      if (!_isDesktop) {
        Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => NoteEditorPage(noteId: note.id),
        ));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final notesAsync = ref.watch(filteredNotesProvider);
    final foldersAsync = ref.watch(foldersProvider);
    final tagsAsync = ref.watch(tagsProvider);
    final view = ref.watch(noteViewProvider);
    final folder = ref.watch(selectedFolderProvider);
    final l = L10n.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final body = Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_isDesktop)
          SizedBox(
            width: 184,
            child: Container(
              margin: const EdgeInsets.fromLTRB(12, 12, 0, 12),
              padding: const EdgeInsets.all(10),
              decoration: AppTheme.gradient(isDark, radius: AppTheme.radiusM),
              child: ListView(
                children: [
                  _filterTile(l.get('all'), Icons.notes_rounded, view == 'all' && folder == null,
                      () {
                    ref.read(noteViewProvider.notifier).state = 'all';
                    ref.read(selectedFolderProvider.notifier).state = null;
                  }),
                  _filterTile(l.get('favorites'), Icons.star_rounded,
                      view == 'favorites', () {
                    ref.read(noteViewProvider.notifier).state = 'favorites';
                    ref.read(selectedFolderProvider.notifier).state = null;
                  }),
                  _filterTile(l.get('archived'), Icons.archive_rounded,
                      view == 'archived', () {
                    ref.read(noteViewProvider.notifier).state = 'archived';
                    ref.read(selectedFolderProvider.notifier).state = null;
                  }),
                  _filterTile(l.get('trash'), Icons.delete_outline_rounded,
                      view == 'trash', () {
                    ref.read(noteViewProvider.notifier).state = 'trash';
                    ref.read(selectedFolderProvider.notifier).state = null;
                  }),
                  const Divider(height: 20),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    child: Row(
                      children: [
                        Text(l.get('folders'),
                            style: Theme.of(context).textTheme.labelSmall),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.add, size: 16),
                          tooltip: l.get('newFolder'),
                          onPressed: () => _editFolder(context, null),
                          constraints: const BoxConstraints(),
                          padding: EdgeInsets.zero,
                        ),
                      ],
                    ),
                  ),
                  ...foldersAsync.when(
                    data: (folders) => folders
                        .map((f) => _filterTile(
                              f.name,
                              Icons.folder_outlined,
                              folder == f.id,
                              () {
                                ref.read(noteViewProvider.notifier).state = 'all';
                                ref.read(selectedFolderProvider.notifier).state = f.id;
                              },
                              onLongPress: () => _editFolder(context, f),
                            ))
                        .toList(),
                    loading: () => [const SizedBox(height: 40, child: Center(child: CircularProgressIndicator(strokeWidth: 2)))],
                    error: (e, _) => [const SizedBox.shrink()],
                  ),
                  const Divider(height: 20),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    child: Row(
                      children: [
                        Text(l.get('tags'), style: Theme.of(context).textTheme.labelSmall),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.add, size: 16),
                          tooltip: l.get('newTag'),
                          onPressed: () => _editTag(context),
                          constraints: const BoxConstraints(),
                          padding: EdgeInsets.zero,
                        ),
                      ],
                    ),
                  ),
                  ...tagsAsync.when(
                    data: (tags) => tags
                        .map((t) => Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              child: Row(
                                children: [
                                  Icon(Icons.label_outline,
                                      size: 14,
                                      color: AppTheme.noteColors[t.color] ?? AppTheme.seed),
                                  const SizedBox(width: 8),
                                  Expanded(child: Text(t.name, style: const TextStyle(fontSize: 12))),
                                ],
                              ),
                            ))
                        .toList(),
                    loading: () => [const SizedBox.shrink()],
                    error: (e, _) => [const SizedBox.shrink()],
                  ),
                ],
              ),
            ),
          ),
        Expanded(
          flex: 3,
          child: Padding(
            padding: EdgeInsets.fromLTRB(_isDesktop ? 12 : 16, 12, 8, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        decoration: InputDecoration(
                          hintText: l.get('search'),
                          prefixIcon: const Icon(Icons.search_rounded, size: 20),
                        ),
                        onChanged: (v) => ref.read(searchQueryProvider.notifier).state = v,
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      onPressed: _createNote,
                      icon: const Icon(Icons.add, size: 18),
                      label: Text(l.get('newNote')),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: notesAsync.when(
                    loading: () => const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                    error: (e, _) => Center(child: Text('$e')),
                    data: (notes) {
                      if (notes.isEmpty) {
                        return EmptyState(
                          icon: Icons.sticky_note_2_outlined,
                          title: l.get('noNotes'),
                          action: FilledButton.icon(
                            onPressed: _createNote,
                            icon: const Icon(Icons.add),
                            label: Text(l.get('newNote')),
                          ),
                        );
                      }
                      return GridView.builder(
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: _isDesktop ? 2 : 1,
                          childAspectRatio: _isDesktop ? 2.2 : 3.4,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                        ),
                        itemCount: notes.length,
                        itemBuilder: (context, i) => _NoteCard(
                          note: notes[i],
                          view: view,
                          onOpen: () {
                            if (_isDesktop) {
                              setState(() => _openId = notes[i].id);
                            } else {
                              Navigator.of(context).push(MaterialPageRoute(
                                builder: (_) => NoteEditorPage(noteId: notes[i].id),
                              ));
                            }
                          },
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_isDesktop)
          Expanded(
            flex: 4,
            child: Container(
              margin: const EdgeInsets.fromLTRB(8, 12, 12, 12),
              child: _openId == null
                  ? EmptyState(
                      icon: Icons.edit_note_rounded,
                      title: '选择一篇笔记开始编辑',
                      subtitle: '或从左侧新建笔记',
                    )
                  : NoteEditorPage(noteId: _openId!, embedded: true),
            ),
          ),
      ],
    );

    if (_isDesktop) return body;

    return Scaffold(
      appBar: AppBar(
        title: Text(l.get('notes')),
        centerTitle: false,
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) {
              ref.read(noteViewProvider.notifier).state = v;
              ref.read(selectedFolderProvider.notifier).state = null;
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'all', child: Text(l.get('all'))),
              PopupMenuItem(value: 'favorites', child: Text(l.get('favorites'))),
              PopupMenuItem(value: 'archived', child: Text(l.get('archived'))),
              PopupMenuItem(value: 'trash', child: Text(l.get('trash'))),
            ],
            icon: const Icon(Icons.filter_list_rounded),
          ),
        ],
      ),
      body: body,
    );
  }

  Widget _filterTile(String label, IconData icon, bool selected, VoidCallback onTap,
      {VoidCallback? onLongPress}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      margin: const EdgeInsets.only(bottom: 3),
      decoration: BoxDecoration(
        color: selected ? AppTheme.seed.withOpacity(isDark ? 0.22 : 0.1) : null,
        borderRadius: BorderRadius.circular(10),
      ),
      child: ListTile(
        dense: true,
        leading: Icon(icon, size: 17,
            color: selected ? AppTheme.seed : (isDark ? Colors.white54 : Colors.black45)),
        title: Text(label,
            style: TextStyle(
                fontSize: 12.5,
                color: selected ? AppTheme.seed : (isDark ? Colors.white70 : Colors.black54),
                fontWeight: selected ? FontWeight.w600 : FontWeight.normal)),
        onTap: onTap,
        onLongPress: onLongPress,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Future<void> _editFolder(BuildContext context, Folder? folder) async {
    final controller = TextEditingController(text: folder?.name ?? '');
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(folder == null ? '新建文件夹' : '编辑文件夹'),
        content: TextField(controller: controller, autofocus: true,
            decoration: const InputDecoration(hintText: '文件夹名称')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('保存'),
          ),
        ],
      ),
    );
    if (result == true && controller.text.trim().isNotEmpty) {
      await AppDatabase.instance.saveFolder(Folder(
        id: folder?.id ?? const Uuid().v4(),
        name: controller.text.trim(),
        color: folder?.color ?? 'default',
        createdAt: folder?.createdAt ?? DateTime.now().millisecondsSinceEpoch,
      ));
    }
  }

  Future<void> _editTag(BuildContext context) async {
    final controller = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('新建标签'),
        content: TextField(controller: controller, autofocus: true,
            decoration: const InputDecoration(hintText: '标签名称')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('保存')),
        ],
      ),
    );
    if (result == true && controller.text.trim().isNotEmpty) {
      await AppDatabase.instance.saveTag(Tag(
        id: const Uuid().v4(),
        name: controller.text.trim(),
        color: ['default', 'coral', 'mint', 'sky', 'lavender'][
            DateTime.now().millisecond % 5],
      ));
    }
  }
}

class _NoteCard extends ConsumerWidget {
  final Note note;
  final String view;
  final VoidCallback onOpen;
  const _NoteCard({required this.note, required this.view, required this.onOpen});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = AppTheme.noteColors[note.color] ?? AppTheme.noteColors['default']!;
    final color = Color.lerp(bg, isDark ? Colors.black : Colors.white, isDark ? 0.72 : 0.28)!;
    final preview = note.content.replaceAll(RegExp(r'[#*`>\-\[\]()]'), '').trim();

    return GlassCard(
      color: color,
      onTap: onOpen,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (note.pinned)
                const Icon(Icons.push_pin_rounded, size: 14, color: AppTheme.seed),
              if (navigatePad(note.favorite)) ...[
                const Icon(Icons.star_rounded, size: 15, color: Colors.amber),
                const SizedBox(width: 4),
              ],
              Expanded(
                child: Text(
                  note.title.isEmpty ? '无标题笔记' : note.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              Theme(
                data: Theme.of(context).copyWith(
                  popupMenuTheme: const PopupMenuThemeData(
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.all(Radius.circular(12)))),
                ),
                child: PopupMenuButton<String>(
                  padding: EdgeInsets.zero,
                  icon: const Icon(Icons.more_horiz_rounded, size: 18),
                  onSelected: (v) async {
                    switch (v) {
                      case 'pin':
                        await AppDatabase.instance
                            .saveNote(note.copyWith(pinned: !note.pinned), version: false);
                        break;
                      case 'fav':
                        await AppDatabase.instance
                            .saveNote(note.copyWith(favorite: !note.favorite), version: false);
                        break;
                      case 'copy':
                        final now = DateTime.now().millisecondsSinceEpoch;
                        await AppDatabase.instance.saveNote(Note(
                          id: const Uuid().v4(),
                          title: '${note.title} 副本',
                          content: note.content,
                          folderId: note.folderId,
                          tagIds: note.tagIds,
                          color: note.color,
                          createdAt: now,
                          updatedAt: now,
                        ), version: false);
                        break;
                      case 'archive':
                        await AppDatabase.instance
                            .saveNote(note.copyWith(archived: !note.archived), version: false);
                        break;
                      case 'restore':
                        await AppDatabase.instance.restoreNote(note.id);
                        break;
                      case 'delete':
                        final ok = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => ConfirmDialog(
                            title: '删除笔记',
                            message: '确定要删除「${note.title.isEmpty ? '无标题笔记' : note.title}」吗？可在回收站恢复。',
                            confirmLabel: '删除',
                            danger: true,
                          ),
                        );
                        if (ok == true) {
                          await AppDatabase.instance.deleteNote(note.id);
                        }
                        break;
                      case 'perm':
                        final ok = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => const ConfirmDialog(
                            title: '彻底删除',
                            message: '此操作不可撤销，确定继续吗？',
                            confirmLabel: '彻底删除',
                            danger: true,
                          ),
                        );
                        if (ok == true) {
                          await AppDatabase.instance.deleteNote(note.id, permanent: true);
                        }
                        break;
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(value: 'pin',
                        child: Text(note.pinned ? '取消置顶' : '置顶')),
                    PopupMenuItem(value: 'fav',
                        child: Text(note.favorite ? '取消收藏' : '收藏')),
                    const PopupMenuItem(value: 'copy', child: Text('复制')),
                    if (view == 'trash')
                      const PopupMenuItem(value: 'restore', child: Text('恢复'))
                    else
                      PopupMenuItem(value: 'archive',
                          child: Text(note.archived ? '取消归档' : '归档')),
                    if (view == 'trash')
                      const PopupMenuItem(value: 'perm', child: Text('彻底删除'))
                    else
                      const PopupMenuItem(value: 'delete', child: Text('删除')),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Text(
              preview.isEmpty ? '（空笔记）' : preview,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                height: 1.5,
                color: isDark ? Colors.white70 : Colors.black54,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(Icons.schedule_rounded,
                  size: 12, color: isDark ? Colors.white38 : Colors.black38),
              const SizedBox(width: 4),
              Text(formatDateTime(note.updatedAt),
                  style: TextStyle(
                      fontSize: 10, color: isDark ? Colors.white54 : Colors.black45)),
              const Spacer(),
              Text('${note.wordCount} 字',
                  style: TextStyle(
                      fontSize: 10, color: isDark ? Colors.white54 : Colors.black45)),
            ],
          ),
        ],
      ),
    );
  }
}

bool navigatePad(bool value) => value;

/// 笔记编辑器：支持 Markdown、图片/附件、历史版本、AI 助手、自动保存。
class NoteEditorPage extends ConsumerStatefulWidget {
  final String noteId;
  final bool embedded;
  const NoteEditorPage({super.key, required this.noteId, this.embedded = false});

  @override
  ConsumerState<NoteEditorPage> createState() => _NoteEditorPageState();
}

class _NoteEditorPageState extends ConsumerState<NoteEditorPage> {
  late final TextEditingController _title;
  late final TextEditingController _body;
  String? _lastContent;
  String? _lastTitle;
  bool _preview = false;
  bool _saved = true;
  Timer? _saveTimer;
  String _aiResult = '';
  bool _aiLoading = false;

  bool _dirty = false;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController();
    _body = TextEditingController();
    AppDatabase.instance.getNote(widget.noteId).then((note) {
      if (!_dirty && note != null && mounted) {
        _title.text = note.title;
        _body.text = note.content;
        _lastTitle = note.title;
        _lastContent = note.content;
      }
    });
    _title.addListener(_onChanged);
    _body.addListener(_onChanged);
  }

  void _onChanged() {
    _dirty = true;
    if (!mounted) return;
    setState(() => _saved = false);
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 800), _save);
  }

  Future<void> _save() async {
    final note = await AppDatabase.instance.getNote(widget.noteId);
    if (note == null) return;
    final updated = note.copyWith(
      title: _title.text,
      content: _body.text,
      updatedAt: DateTime.now().millisecondsSinceEpoch,
    );
    await AppDatabase.instance.saveNote(updated);
    _lastContent = _body.text;
    _lastTitle = _title.text;
    if (mounted) setState(() => _saved = true);
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    if (!_saved) _save();
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _insert(String text) async {
    final sel = _body.selection;
    final newText = _body.text.replaceRange(sel.start, sel.end, text);
    _body.text = newText;
    _body.selection = TextSelection.collapsed(offset: sel.start + text.length);
  }

  Future<void> _pick({required bool image}) async {
    final result = await FilePicker.pickFiles(
      type: image ? FileType.image : FileType.any,
    );
    if (result.isEmpty) return;
    final dir = await getApplicationDocumentsDirectory();
    final target = Directory(p.join(dir.path, 'MemoFlow', 'attachments'))
      ..createSync(recursive: true);
    for (final file in result) {
      if (file.path == null) continue;
      final ext = p.extension(file.path!);
      final name = '${const Uuid().v4()}$ext';
      final dest = p.join(target.path, name);
      await File(file.path!).copy(dest);
      await AppDatabase.instance.addAttachment(Attachment(
        id: const Uuid().v4(),
        noteId: widget.noteId,
        path: dest,
        name: file.name,
        mime: ext.replaceFirst('.', ''),
        size: file.path == null ? 0 : File(file.path!).lengthSync(),
        createdAt: DateTime.now().millisecondsSinceEpoch,
      ));
      if (image && ['png', 'jpg', 'jpeg', 'gif', 'webp'].contains(ext.replaceFirst('.', '').toLowerCase())) {
        await _insert('\n![${
            file.name}](${
            dest})\n');
      } else {
        await _insert('\n[${file.name}]($dest)\n');
      }
    }
  }

  Future<void> _showHistory() async {
    final versions = await AppDatabase.instance.getVersions(widget.noteId);
    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        builder: (_, controller) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text('历史版本', style: Theme.of(ctx).textTheme.titleMedium),
            ),
            Expanded(
              child: versions.isEmpty
                  ? const Center(child: Text('暂无历史版本'))
                  : ListView.builder(
                      controller: controller,
                      itemCount: versions.length,
                      itemBuilder: (_, i) {
                        final v = versions[i];
                        return ListTile(
                          title: Text(v.title.isEmpty ? '无标题' : v.title),
                          subtitle: Text(formatDateTime(v.savedAt)),
                          onTap: () async {
                            final ok = await showDialog<bool>(
                              context: ctx,
                              builder: (c) => const ConfirmDialog(
                                title: '恢复版本',
                                message: '当前内容将被保存为新版本，确定恢复吗？',
                                confirmLabel: '恢复',
                              ),
                            );
                            if (ok == true) {
                              await _save();
                              _title.text = v.title;
                              _body.text = v.content;
                              await _save();
                              if (ctx.mounted) Navigator.pop(ctx);
                            }
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _runAI(String action) async {
    final settings = await AppDatabase.instance.getSettings();
    if (!settings.aiEnabled || settings.aiApiKey.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('请先到设置中配置 AI API Key')));
      }
      return;
    }
    setState(() => _aiLoading = true);
    try {
      final text = _body.text;
      final result = switch (action) {
        'summary' => await AIService.instance.summarize(settings, text),
        'polish' => await AIService.instance.polish(settings, text),
        'todos' => await AIService.instance.extractTodos(settings, text),
        _ => await AIService.instance.translate(settings, text),
      };
      setState(() => _aiResult = result);
      if (action == 'polish') {
        _body.text = result;
        _onChanged();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('AI 调用失败：$e')));
      }
    } finally {
      if (mounted) setState(() => _aiLoading = false);
    }
  }

  Future<void> _exportNote() async {
    final note = await AppDatabase.instance.getNote(widget.noteId);
    if (note == null) return;
    final dir = await getApplicationDocumentsDirectory();
    final out = Directory(p.join(dir.path, 'MemoFlow', 'exports'))
      ..createSync(recursive: true);
    final base = (note.title.isEmpty ? '未命名笔记' : note.title)
        .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
    final file = File(p.join(out.path, '$base.md'));
    await file.writeAsString('# ${note.title}\n\n${note.content}');
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('已导出：${file.path}')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final noteAsync = ref.watch(allNotesProvider);
    final note = noteAsync.value == null
        ? null
        : (() {
            for (final n in noteAsync.value!) {
              if (n.id == widget.noteId) return n;
            }
            return null;
          })();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final editor = Scaffold(
      backgroundColor: Colors.transparent,
      appBar: widget.embedded
          ? null
          : AppBar(
              title: Text(note?.title.isEmpty ?? true ? l.get('untitled') : note!.title),
              actions: [
                IconButton(
                    tooltip: '导出 Markdown',
                    icon: const Icon(Icons.ios_share_rounded),
                    onPressed: _exportNote),
                IconButton(
                    tooltip: l.get('history'),
                    icon: const Icon(Icons.history_rounded),
                    onPressed: _showHistory),
              ],
            ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Wrap(
              spacing: 4,
              children: [
                IconButton(
                    tooltip: l.get('addImage'),
                    icon: const Icon(Icons.image_outlined, size: 20),
                    onPressed: () => _pick(image: true)),
                IconButton(
                    tooltip: l.get('addFile'),
                    icon: const Icon(Icons.attach_file_rounded, size: 20),
                    onPressed: () => _pick(image: false)),
                IconButton(
                    tooltip: '粗体',
                    icon: const Icon(Icons.format_bold_rounded, size: 20),
                    onPressed: () => _insert('**粗体**')),
                IconButton(
                    tooltip: '斜体',
                    icon: const Icon(Icons.format_italic_rounded, size: 20),
                    onPressed: () => _insert('*斜体*')),
                IconButton(
                    tooltip: '标题',
                    icon: const Icon(Icons.title_rounded, size: 20),
                    onPressed: () => _insert('\n## 小标题\n')),
                IconButton(
                    tooltip: '列表',
                    icon: const Icon(Icons.format_list_bulleted_rounded, size: 20),
                    onPressed: () => _insert('\n- 列表项\n')),
                IconButton(
                    tooltip: '代码块',
                    icon: const Icon(Icons.code_rounded, size: 20),
                    onPressed: () => _insert('\n```\n代码\n```\n')),
                const VerticalDivider(width: 12),
                IconButton(
                    tooltip: l.get('preview'),
                    icon: Icon(_preview ? Icons.edit_rounded : Icons.visibility_rounded,
                        size: 20),
                    onPressed: () => setState(() => _preview = !_preview)),
                const Spacer(),
                PopupMenuButton<String>(
                  tooltip: l.get('aiAssistant'),
                  icon: const Icon(Icons.auto_awesome_rounded, size: 20),
                  onSelected: _runAI,
                  itemBuilder: (_) => [
                    PopupMenuItem(value: 'summary', child: Text(l.get('summarize'))),
                    PopupMenuItem(value: 'polish', child: Text(l.get('polish'))),
                    PopupMenuItem(value: 'todos', child: Text(l.get('extractTodos'))),
                    PopupMenuItem(value: 'translate', child: Text(l.get('translate'))),
                  ],
                ),
              ],
            ),
          ),
          if (_aiLoading) const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _title,
                    decoration: InputDecoration(
                      hintText: l.get('title'),
                      border: InputBorder.none,
                      filled: false,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                    ),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const Divider(height: 20),
                  if (_preview)
                    MarkdownView(_body.text)
                  else
                    TextField(
                      controller: _body,
                      maxLines: null,
                      minLines: 12,
                      decoration: InputDecoration(
                        hintText: '开始记录…（支持 Markdown）',
                        border: InputBorder.none,
                        filled: false,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                      ),
                      style: TextStyle(height: 1.6),
                    ),
                  if (_aiResult.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.seed.withOpacity(isDark ? 0.12 : 0.06),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: SelectableText(_aiResult),
                    ),
                  ],
                  if (note != null && note.attachments.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Text(l.get('attachment'), style: Theme.of(context).textTheme.titleSmall),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: note.attachments.map((a) => Chip(
                        avatar: const Icon(Icons.attachment_rounded, size: 15),
                        label: Text(a.name, overflow: TextOverflow.ellipsis),
                        onDeleted: () async {
                          await AppDatabase.instance.deleteAttachment(a.id);
                          final f = File(a.path);
                          if (await f.exists()) await f.delete();
                        },
                      )).toList(),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            decoration: BoxDecoration(
              border: Border(
                  top: BorderSide(color: isDark ? Colors.white10 : Colors.black.withOpacity(0.06))),
            ),
            child: Row(
              children: [
                Icon(Icons.check_circle_rounded,
                    size: 14, color: _saved ? Colors.green : Colors.orange),
                const SizedBox(width: 6),
                Text(_saved ? l.get('autoSaved') : '保存中…',
                    style: TextStyle(fontSize: 11, color: isDark ? Colors.white54 : Colors.black45)),
                const Spacer(),
                Text('${l.get('wordCount')} ${_body.text.replaceAll(RegExp(r'\s'), '').length}',
                    style: TextStyle(fontSize: 11, color: isDark ? Colors.white54 : Colors.black45)),
              ],
            ),
          ),
        ],
      ),
    );
    return widget.embedded
        ? ClipRRect(borderRadius: BorderRadius.circular(AppTheme.radiusM), child: editor)
        : editor;
  }
}
