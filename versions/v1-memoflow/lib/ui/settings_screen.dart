import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../core/database.dart';
import '../core/l10n.dart';
import '../core/models.dart';
import '../core/providers.dart';
import '../core/services.dart';
import '../core/theme.dart';
import 'common.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _syncing = false;

  Future<void> _update(AppSettings s) => AppDatabase.instance.saveSettings(s);

  Future<void> _setPin(BuildContext context, AppSettings s) async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.lockEnabled ? '修改应用锁密码' : '设置应用锁密码'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          maxLength: 4,
          obscureText: true,
          autofocus: true,
          decoration: const InputDecoration(hintText: '4 位数字'),
        ),
        actions: [
          if (s.lockEnabled)
            TextButton(
              onPressed: () async {
                await _update(s.copyWith(lockEnabled: false, lockPin: ''));
                if (ctx.mounted) Navigator.pop(ctx, false);
              },
              child: const Text('关闭应用锁'),
            ),
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          FilledButton(
            onPressed: () {
              if (ctrl.text.length == 4) Navigator.pop(ctx, true);
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await _update(s.copyWith(lockEnabled: true, lockPin: ctrl.text));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('应用锁已启用')));
      }
    }
  }

  Future<void> _configureAI(BuildContext context, AppSettings s) async {
    final urlCtrl = TextEditingController(text: s.aiBaseUrl);
    final keyCtrl = TextEditingController(text: s.aiApiKey);
    final modelCtrl = TextEditingController(text: s.aiModel);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('AI 接口配置'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: urlCtrl,
                  decoration: const InputDecoration(labelText: '接口地址 (OpenAI 兼容)')),
              const SizedBox(height: 8),
              TextField(controller: keyCtrl,
                  decoration: const InputDecoration(labelText: 'API Key'),
                  obscureText: true),
              const SizedBox(height: 8),
              TextField(controller: modelCtrl,
                  decoration: const InputDecoration(labelText: '模型名称')),
              const SizedBox(height: 12),
              const Text('密钥仅保存在本机 SQLite 数据库中，不会上传。',
                  style: TextStyle(fontSize: 11, color: Colors.grey)),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('保存'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await _update(s.copyWith(
        aiEnabled: keyCtrl.text.trim().isNotEmpty,
        aiBaseUrl: urlCtrl.text.trim(),
        aiApiKey: keyCtrl.text.trim(),
        aiModel: modelCtrl.text.trim(),
      ));
    }
  }

  Future<void> _configureSync(BuildContext context, AppSettings s) async {
    final urlCtrl = TextEditingController(text: s.syncUrl);
    final keyCtrl = TextEditingController(text: s.syncKey);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('云端同步配置'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: urlCtrl,
                decoration: const InputDecoration(labelText: 'Supabase 项目 URL')),
            const SizedBox(height: 8),
            TextField(controller: keyCtrl,
                decoration: const InputDecoration(labelText: 'anon / service key'),
                obscureText: true),
            const SizedBox(height: 12),
            const Text('需先在 Supabase 执行 README 中的建表 SQL。',
                style: TextStyle(fontSize: 11, color: Colors.grey)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true), child: const Text('保存')),
        ],
      ),
    );
    if (ok == true) {
      await _update(s.copyWith(
        syncEnabled: urlCtrl.text.trim().isNotEmpty && keyCtrl.text.trim().isNotEmpty,
        syncUrl: urlCtrl.text.trim(),
        syncKey: keyCtrl.text.trim(),
      ));
    }
  }

  Future<void> _doSync(AppSettings s) async {
    if (!s.syncEnabled) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('请先配置云端同步')));
      }
      return;
    }
    setState(() => _syncing = true);
    try {
      final local = await AppDatabase.instance.exportAll();
      final useRemote = await SyncService.instance.sync(s, local);
      if (useRemote) {
        final remote = await SyncService.instance.pull(s);
        if (remote != null) {
          final ok = await showDialog<bool>(
            context: context,
            builder: (ctx) => const ConfirmDialog(
              title: '发现更新的云端数据',
              message: '云端数据比本机更新，是否用云端数据覆盖本机？',
              confirmLabel: '覆盖本地',
            ),
          );
          if (ok == true) await AppDatabase.instance.importAll(remote);
        }
      }
      await _update(s.copyWith(
          lastSyncAt: DateTime.now().millisecondsSinceEpoch));
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('同步完成')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('同步失败：$e')));
      }
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  Future<void> _exportJson() async {
    final data = await AppDatabase.instance.exportAll();
    final dir = await getApplicationDocumentsDirectory();
    final out = Directory(p.join(dir.path, 'MemoFlow', 'exports'))
      ..createSync(recursive: true);
    final file = File(p.join(
        out.path, 'memoflow-backup-${DateTime.now().millisecondsSinceEpoch}.json'));
    await file.writeAsString(jsonEncode(data));
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('已导出：${file.path}')));
    }
  }

  Future<void> _exportNotes(String format) async {
    final notes = await AppDatabase.instance.getNotes(includeArchived: true);
    final dir = await getApplicationDocumentsDirectory();
    final out = Directory(p.join(dir.path, 'MemoFlow', 'exports'))
      ..createSync(recursive: true);
    final file = File(p.join(out.path,
        'memoflow-notes-${DateTime.now().millisecondsSinceEpoch}.$format'));
    final buffer = StringBuffer();
    for (final n in notes) {
      if (format == 'md') {
        buffer.writeln('# ${n.title.isEmpty ? '无标题' : n.title}\n');
        buffer.writeln(n.content);
        buffer.writeln('\n---\n');
      } else {
        buffer.writeln(n.title);
        buffer.writeln(n.content);
        buffer.writeln('\n');
      }
    }
    await file.writeAsString(buffer.toString());
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('已导出：${file.path}')));
    }
  }

  Future<void> _importJson() async {
    final result = await FilePicker.pickFiles(type: FileType.custom,
        allowedExtensions: ['json']);
    if (result.isEmpty || result.first.path == null) return;
    try {
      final data = jsonDecode(await File(result.first.path!).readAsString())
          as Map<String, dynamic>;
      await AppDatabase.instance.importAll(data);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('导入成功')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('导入失败：$e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(settingsProvider);
    final s = settingsAsync.value ?? const AppSettings();
    final l = L10n.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: Text(l.get('settings'))),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              children: [
                _group(context, l.get('theme'), Icons.palette_rounded, [
                  _segment<String>(
                    label: l.get('theme'),
                    value: s.themeMode,
                    values: [
                      ['system', l.get('system')],
                      ['light', l.get('light')],
                      ['dark', l.get('dark')],
                    ],
                    onChanged: (v) => _update(s.copyWith(themeMode: v)),
                  ),
                  _segment<String>(
                    label: l.get('language'),
                    value: s.locale,
                    values: [
                      ['zh', '简体中文'],
                      ['en', 'English'],
                    ],
                    onChanged: (v) => _update(s.copyWith(locale: v)),
                  ),
                  ListTile(
                    dense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    leading: const Icon(Icons.text_fields_rounded, size: 19),
                    title: Text(l.get('fontSize'),
                        style: const TextStyle(fontSize: 13)),
                    subtitle: Slider(
                      value: s.fontSize,
                      min: 12,
                      max: 22,
                      divisions: 10,
                      label: '${s.fontSize.round()}',
                      onChanged: (v) => _update(s.copyWith(fontSize: v)),
                    ),
                  ),
                  _segment<String>(
                    label: l.get('fontFamily'),
                    value: s.fontFamily,
                    values: [
                      ['system', '系统'],
                      ['Roboto', 'Roboto'],
                      ['serif', 'Serif'],
                    ],
                    onChanged: (v) => _update(s.copyWith(fontFamily: v)),
                  ),
                ]),
                const SizedBox(height: 12),
                _group(context, l.get('appLock'), Icons.lock_rounded, [
                  ListTile(
                    dense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    leading: const Icon(Icons.password_rounded, size: 19),
                    title: Text(s.lockEnabled ? '应用锁已启用' : l.get('setPin'),
                        style: const TextStyle(fontSize: 13)),
                    trailing: const Icon(Icons.chevron_right_rounded, size: 18),
                    onTap: () => _setPin(context, s),
                  ),
                ]),
                const SizedBox(height: 12),
                _group(context, l.get('aiAssistant'), Icons.auto_awesome_rounded, [
                  SwitchListTile(
                    dense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    value: s.aiEnabled,
                    title: Text(l.get('aiAssistant'),
                        style: const TextStyle(fontSize: 13)),
                    subtitle: Text('可选功能，未配置不影响基础功能',
                        style: TextStyle(
                            fontSize: 10, color: isDark ? Colors.white54 : Colors.black45)),
                    onChanged: (v) async {
                      if (v && s.aiApiKey.isEmpty) {
                        _configureAI(context, s);
                      } else {
                        _update(s.copyWith(aiEnabled: v));
                      }
                    },
                  ),
                  ListTile(
                    dense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    leading: const Icon(Icons.api_rounded, size: 19),
                    title: Text(l.get('aiConfig'),
                        style: const TextStyle(fontSize: 13)),
                    subtitle: Text(
                        s.aiEnabled ? '${s.aiModel} · 已配置' : '未配置',
                        style: const TextStyle(fontSize: 10)),
                    trailing: const Icon(Icons.chevron_right_rounded, size: 18),
                    onTap: () => _configureAI(context, s),
                  ),
                ]),
                const SizedBox(height: 12),
                _group(context, l.get('cloudSync'), Icons.cloud_sync_rounded, [
                  SwitchListTile(
                    dense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    value: s.syncEnabled,
                    title: Text(l.get('cloudSync'),
                        style: const TextStyle(fontSize: 13)),
                    onChanged: (_) => _configureSync(context, s),
                  ),
                  ListTile(
                    dense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    leading: const Icon(Icons.settings_ethernet_rounded, size: 19),
                    title: Text(l.get('aiConfig').replaceAll('AI', '').trim() +
                        (l.locale == 'en' ? ' server' : ' 服务配置')),
                    subtitle: Text(s.syncUrl.isEmpty ? '未配置' : s.syncUrl,
                        style: const TextStyle(fontSize: 10),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    trailing: const Icon(Icons.chevron_right_rounded, size: 18),
                    onTap: () => _configureSync(context, s),
                  ),
                  ListTile(
                    dense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    leading: _syncing
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.sync_rounded, size: 19),
                    title: Text(l.get('syncNow'),
                        style: const TextStyle(fontSize: 13)),
                    subtitle: s.lastSyncAt == 0
                        ? null
                        : Text('${l.get('lastSync')}: ${formatDateTime(s.lastSyncAt)}',
                            style: const TextStyle(fontSize: 10)),
                    onTap: _syncing ? null : () => _doSync(s),
                  ),
                ]),
                const SizedBox(height: 12),
                _group(context, l.get('backup'), Icons.backup_rounded, [
                  ListTile(
                    dense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    leading: const Icon(Icons.file_download_outlined, size: 19),
                    title: Text(l.get('exportJson'),
                        style: const TextStyle(fontSize: 13)),
                    onTap: _exportJson,
                  ),
                  ListTile(
                    dense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    leading: const Icon(Icons.description_outlined, size: 19),
                    title: Text(l.get('exportMarkdown'),
                        style: const TextStyle(fontSize: 13)),
                    onTap: () => _exportNotes('md'),
                  ),
                  ListTile(
                    dense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    leading: const Icon(Icons.text_snippet_outlined, size: 19),
                    title: Text(l.get('exportTxt'),
                        style: const TextStyle(fontSize: 13)),
                    onTap: () => _exportNotes('txt'),
                  ),
                  ListTile(
                    dense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    leading: const Icon(Icons.file_upload_outlined, size: 19),
                    title: Text(l.get('importJson'),
                        style: const TextStyle(fontSize: 13)),
                    onTap: _importJson,
                  ),
                  ListTile(
                    dense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    leading: const Icon(Icons.delete_forever_outlined,
                        size: 19, color: Colors.redAccent),
                    title: Text(l.get('clearData'),
                        style: const TextStyle(
                            fontSize: 13, color: Colors.redAccent)),
                    onTap: () async {
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => const ConfirmDialog(
                          title: '清空全部数据',
                          message: '所有笔记、待办、便签和设置将被删除，且不可恢复。建议先导出备份。',
                          confirmLabel: '清空',
                          danger: true,
                        ),
                      );
                      if (ok == true) {
                        await AppDatabase.instance.clearAll();
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('数据已清空')));
                        }
                      }
                    },
                  ),
                ]),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text('MemoFlow v1.0.0 · 本地优先架构 · Flutter ${Platform.operatingSystem}',
                      style: TextStyle(
                          fontSize: 10, color: isDark ? Colors.white38 : Colors.black38)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _group(BuildContext context, String title, IconData icon, List<Widget> children) =>
      GlassCard(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 6, 4, 2),
              child: Row(
                children: [
                  Icon(icon, size: 16, color: AppTheme.seed),
                  const SizedBox(width: 8),
                  Text(title, style: Theme.of(context).textTheme.titleSmall),
                ],
              ),
            ),
            ...children,
          ],
        ),
      );

  Widget _segment<T>({
    required String label,
    required T value,
    required List<List<dynamic>> values,
    required ValueChanged<T> onChanged,
  }) =>
      ListTile(
        dense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 4),
        title: Text(label, style: const TextStyle(fontSize: 13)),
        subtitle: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SegmentedButton<T>(
            segments: values
                .map((e) => ButtonSegment<T>(
                    value: e[0] as T, label: Text(e[1] as String)))
                .toList(),
            selected: {value},
            onSelectionChanged: (v) => onChanged(v.first),
            showSelectedIcon: false,
          ),
        ),
      );
}
