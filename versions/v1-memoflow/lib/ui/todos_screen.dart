import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../core/database.dart';
import '../core/l10n.dart';
import '../core/models.dart';
import '../core/providers.dart';
import '../core/services.dart';
import '../core/theme.dart';
import 'common.dart';

class TodosScreen extends ConsumerStatefulWidget {
  const TodosScreen({super.key});

  @override
  ConsumerState<TodosScreen> createState() => _TodosScreenState();
}

class _TodosScreenState extends ConsumerState<TodosScreen> {
  String _filter = 'all'; // all/today/upcoming/completed

  Future<void> _newTodo({String? parentId}) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final todo = Todo(
      id: const Uuid().v4(),
      title: '',
      parentId: parentId,
      orderIndex: now,
      createdAt: now,
      updatedAt: now,
    );
    await AppDatabase.instance.saveTodo(todo);
    if (mounted && parentId == null) _editTodo(todo);
  }

  Future<void> _editTodo(Todo todo) async {
    final titleCtrl = TextEditingController(text: todo.title);
    final noteCtrl = TextEditingController(text: todo.note);
    int priority = todo.priority;
    DateTime? due = todo.dueAt == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(todo.dueAt!);
    DateTime? reminder = todo.reminderAt == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(todo.reminderAt!);
    String repeat = todo.repeatRule;
    final l = L10n.of(context);

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(todo.title.isEmpty ? l.get('newTodo') : l.get('edit')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  autofocus: true,
                  decoration: InputDecoration(hintText: l.get('title')),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: noteCtrl,
                  decoration: InputDecoration(hintText: '备注'),
                  maxLines: 2,
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Text('${l.get('priority')}：',
                        style: const TextStyle(fontSize: 12)),
                    const Spacer(),
                    ...List.generate(4, (i) => Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: ChoiceChip(
                        label: Text(l.get(['low', 'medium', 'high', 'urgent'][i])),
                        selected: priority == i,
                        onSelected: (_) => setS(() => priority = i),
                        visualDensity: VisualDensity.compact,
                      ),
                    )),
                  ],
                ),
                const SizedBox(height: 10),
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.event_rounded, size: 18),
                  title: Text(due == null
                      ? l.get('dueDate')
                      : formatDateTime(due!.millisecondsSinceEpoch),
                      style: const TextStyle(fontSize: 12)),
                  trailing: due == null
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.close, size: 16),
                          onPressed: () => setS(() => due = null)),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: due ??
                          DateTime.now().add(const Duration(days: 1)),
                      firstDate: DateTime.now().subtract(const Duration(days: 365)),
                      lastDate: DateTime.now().add(const Duration(days: 730)),
                    );
                    if (picked != null) {
                      final time = await showTimePicker(
                        context: ctx,
                        initialTime: TimeOfDay(hour: 9, minute: 0),
                      );
                      setS(() => due = DateTime(
                          picked.year,
                          picked.month,
                          picked.day,
                          time?.hour ?? 9,
                          time?.minute ?? 0));
                    }
                  },
                ),
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.alarm_rounded, size: 18),
                  title: Text(reminder == null
                      ? l.get('reminder')
                      : formatDateTime(reminder!.millisecondsSinceEpoch),
                      style: const TextStyle(fontSize: 12)),
                  trailing: reminder == null
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.close, size: 16),
                          onPressed: () => setS(() => reminder = null)),
                  onTap: () async {
                    final picked = await showDateTimePicker(ctx, reminder);
                    if (picked != null) setS(() => reminder = picked);
                  },
                ),
                Row(
                  children: [
                    Text('${l.get('repeat')}：',
                        style: const TextStyle(fontSize: 12)),
                    const Spacer(),
                    DropdownButton<String>(
                      value: repeat,
                      items: [
                        ['none', 'repeatNone'],
                        ['daily', 'repeatDaily'],
                        ['weekly', 'repeatWeekly'],
                        ['monthly', 'repeatMonthly'],
                      ]
                          .map((e) => DropdownMenuItem(
                              value: e[0], child: Text(l.get(e[1]),
                                  style: const TextStyle(fontSize: 12))))
                          .toList(),
                      onChanged: (v) => setS(() => repeat = v ?? 'none'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            if (todo.title.isNotEmpty)
              TextButton(
                onPressed: () async {
                  await AppDatabase.instance.deleteTodo(todo.id);
                  if (ctx.mounted) Navigator.pop(ctx, false);
                },
                child: Text(l.get('delete'),
                    style: const TextStyle(color: Colors.redAccent)),
              ),
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(l.get('cancel'))),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l.get('save')),
            ),
          ],
        ),
      ),
    );
    if (ok == true && titleCtrl.text.trim().isNotEmpty) {
      final next = todo.copyWith(
        title: titleCtrl.text.trim(),
        note: noteCtrl.text,
        priority: priority,
        dueAt: due?.millisecondsSinceEpoch,
        clearDue: due == null,
        reminderAt: reminder?.millisecondsSinceEpoch,
        clearReminder: reminder == null,
        repeatRule: repeat,
        updatedAt: DateTime.now().millisecondsSinceEpoch,
      );
      await AppDatabase.instance.saveTodo(next);
      await _syncReminder(next);
    }
  }

  Future<void> _syncReminder(Todo todo) async {
    final id = todo.id.hashCode.abs() % 100000000;
    try {
      if (todo.reminderAt != null && !todo.done) {
        await NotificationService.instance.schedule(
          id: id,
          title: 'MemoFlow 提醒',
          body: todo.title,
          at: DateTime.fromMillisecondsSinceEpoch(todo.reminderAt!),
        );
      } else {
        await NotificationService.instance.cancel(id);
      }
    } catch (_) {
      // 提醒调度失败不应影响待办保存（如无通知权限/时区数据缺失）。
    }
  }

  Future<DateTime?> showDateTimePicker(BuildContext context, DateTime? initial) async {
    final now = initial ?? DateTime.now().add(const Duration(hours: 1));
    final date = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 730)),
    );
    if (date == null) return null;
    final time = await showTimePicker(
        context: context, initialTime: TimeOfDay.fromDateTime(now));
    return DateTime(date.year, date.month, date.day,
        time?.hour ?? now.hour, time?.minute ?? now.minute);
  }

  @override
  Widget build(BuildContext context) {
    final todosAsync = ref.watch(todosProvider);
    final l = L10n.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: Row(
            children: [
              Expanded(
                child: SegmentedButton<String>(
                  segments: [
                    ButtonSegment(value: 'all', label: Text(l.get('all'))),
                    ButtonSegment(value: 'today', label: Text(l.get('today'))),
                    ButtonSegment(value: 'upcoming', label: Text(l.get('tomorrow'))),
                    ButtonSegment(value: 'completed', label: Text(l.get('completed'))),
                  ],
                  selected: {_filter},
                  onSelectionChanged: (v) => setState(() => _filter = v.first),
                  showSelectedIcon: false,
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: () => _newTodo(),
                icon: const Icon(Icons.add, size: 18),
                label: Text(l.get('newTodo')),
              ),
            ],
          ),
        ),
        Expanded(
          child: todosAsync.when(
            loading: () => const Center(child: CircularProgressIndicator(strokeWidth: 2)),
            error: (e, _) => Center(child: Text('$e')),
            data: (todos) {
              final now = DateTime.now();
              final todayEnd = DateTime(now.year, now.month, now.day + 1).millisecondsSinceEpoch;
              var roots = todos.where((t) => t.parentId == null).toList();
              switch (_filter) {
                case 'today':
                  roots = roots.where((t) => !t.done &&
                      (t.dueAt == null || t.dueAt! <= todayEnd)).toList();
                  break;
                case 'upcoming':
                  roots = roots.where((t) => !t.done &&
                      t.dueAt != null && t.dueAt! > todayEnd).toList();
                  break;
                case 'completed':
                  roots = roots.where((t) => t.done).toList();
                  break;
              }
              roots.sort((a, b) {
                if (a.done != b.done) return a.done ? 1 : -1;
                if (a.priority != b.priority) return b.priority.compareTo(a.priority);
                final ad = a.dueAt ?? 1 << 62;
                final bd = b.dueAt ?? 1 << 62;
                return ad.compareTo(bd);
              });
              if (roots.isEmpty) {
                return EmptyState(
                  icon: Icons.checklist_rounded,
                  title: l.get('noTodos'),
                  action: FilledButton.icon(
                    onPressed: () => _newTodo(),
                    icon: const Icon(Icons.add),
                    label: Text(l.get('newTodo')),
                  ),
                );
              }
              final doneCount = roots.where((t) => t.done).length;
              final progress = roots.isEmpty ? 0.0 : doneCount / roots.length;
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text('${l.get('progress')}  $doneCount/${roots.length}',
                                style: const TextStyle(fontSize: 11)),
                            const Spacer(),
                            Text('${(progress * 100).round()}%',
                                style: TextStyle(
                                    fontSize: 11, color: AppTheme.seed)),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 6,
                            backgroundColor:
                                isDark ? Colors.white12 : Colors.black.withOpacity(0.06),
                            color: AppTheme.seed,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                      itemCount: roots.length,
                      itemBuilder: (context, i) => _TodoCard(
                        todo: roots[i],
                        all: todos,
                        onToggle: () async {
                          await AppDatabase.instance.toggleTodo(roots[i].id);
                          await _syncReminder(roots[i].copyWith(done: !roots[i].done));
                        },
                        onEdit: () => _editTodo(roots[i]),
                        onAddSub: () => _newTodo(parentId: roots[i].id),
                        onToggleSub: (id) => AppDatabase.instance.toggleTodo(id),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );

    return Scaffold(
      appBar: AppBar(title: Text(l.get('todos'))),
      body: content,
    );
  }
}

class _TodoCard extends StatelessWidget {
  final Todo todo;
  final List<Todo> all;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onAddSub;
  final Future<void> Function(String) onToggleSub;
  const _TodoCard({
    required this.todo,
    required this.all,
    required this.onToggle,
    required this.onEdit,
    required this.onAddSub,
    required this.onToggleSub,
  });

  @override
  Widget build(BuildContext context) {
    final subs = all.where((t) => t.parentId == todo.id).toList();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final priorityColors = [Colors.grey, const Color(0xFF4CAF50), Colors.orange, Colors.redAccent];
    final overdue = todo.dueAt != null &&
        todo.dueAt! < DateTime.now().millisecondsSinceEpoch &&
        !todo.done;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 260),
      margin: const EdgeInsets.only(bottom: 10),
      decoration: AppTheme.gradient(isDark),
      child: ExpansionTile(
        initiallyExpanded: false,
        tilePadding: const EdgeInsets.fromLTRB(14, 8, 10, 8),
        childrenPadding: const EdgeInsets.fromLTRB(18, 0, 14, 10),
        leading: GestureDetector(
          onTap: onToggle,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: todo.done ? Colors.green : Colors.transparent,
              border: Border.all(
                  color: todo.done
                      ? Colors.green
                      : priorityColors[todo.priority].withOpacity(0.8),
                  width: 2),
            ),
            child: todo.done
                ? const Icon(Icons.check, size: 14, color: Colors.white)
                : null,
          ),
        ),
        title: GestureDetector(
          onTap: onEdit,
          child: Text(
            todo.title.isEmpty ? '新建待办' : todo.title,
            style: TextStyle(
              fontSize: 14,
              decoration: todo.done ? TextDecoration.lineThrough : null,
              color: todo.done
                  ? (isDark ? Colors.white38 : Colors.black38)
                  : (isDark ? Colors.white70 : Colors.black87),
            ),
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              if (todo.note.isNotEmpty)
                Text(todo.note,
                    style: TextStyle(
                        fontSize: 11, color: isDark ? Colors.white54 : Colors.black45)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: priorityColors[todo.priority].withOpacity(0.14),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(['低', '中', '高', '紧急'][todo.priority],
                    style: TextStyle(
                        fontSize: 10, color: priorityColors[todo.priority])),
              ),
              if (todo.dueAt != null)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.event_rounded,
                        size: 12, color: overdue ? Colors.redAccent : AppTheme.seed),
                    const SizedBox(width: 3),
                    Text(formatDateTime(todo.dueAt!),
                        style: TextStyle(
                            fontSize: 10,
                            color: overdue ? Colors.redAccent : AppTheme.seed)),
                  ],
                ),
              if (todo.repeatRule != 'none')
                Icon(Icons.repeat_rounded,
                    size: 12, color: isDark ? Colors.white54 : Colors.black45),
              if (subs.isNotEmpty)
                Text('${subs.where((s) => s.done).length}/${subs.length} 子任务',
                    style: const TextStyle(fontSize: 10)),
            ],
          ),
        ),
        children: [
          ...subs.map((s) => CheckboxListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                value: s.done,
                onChanged: (_) => onToggleSub(s.id),
                title: Text(s.title,
                    style: TextStyle(
                        fontSize: 12,
                        decoration: s.done ? TextDecoration.lineThrough : null)),
              )),
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.add, size: 16, color: AppTheme.seed),
            title: Text('添加子任务',
                style: TextStyle(fontSize: 12, color: AppTheme.seed)),
            onTap: onAddSub,
          ),
        ],
      ),
    );
  }
}
