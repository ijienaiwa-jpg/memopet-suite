import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../app.dart' show navIndexProvider;
import '../core/database.dart';
import '../core/l10n.dart';
import '../core/models.dart';
import '../core/providers.dart';
import '../core/theme.dart';
import 'common.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final todosAsync = ref.watch(todayTodosProvider);
    final notesAsync = ref.watch(notesProvider);
    final focusAsync = ref.watch(todayFocusProvider);
    final eventsAsync = ref.watch(eventsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hour = DateTime.now().hour;
    final greeting = hour < 6
        ? '夜深了'
        : hour < 12
            ? '早上好'
            : hour < 18
                ? '下午好'
                : '晚上好';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 顶部欢迎卡
              Container(
                padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppTheme.radiusL),
                  gradient: LinearGradient(
                    colors: isDark
                        ? [const Color(0xFF2A3160), const Color(0xFF1B1E35)]
                        : [const Color(0xFF5B6CFF), const Color(0xFF8E7CFF)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: (isDark ? Colors.black : AppTheme.seed).withOpacity(0.22),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('$greeting 👋',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700)),
                          const SizedBox(height: 6),
                          Text(l.get('tagline'),
                              style: TextStyle(
                                  color: Colors.white.withOpacity(0.82), fontSize: 13)),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.16),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.cloud_off_rounded,
                              size: 14, color: Colors.white),
                          const SizedBox(width: 5),
                          Text('本地优先',
                              style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 11)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              // 快捷创建
              SectionHeader(title: l.get('quickCreate'), icon: Icons.bolt_rounded),
              Row(
                children: [
                  Expanded(
                    child: _QuickAction(
                      icon: Icons.sticky_note_2_rounded,
                      label: l.get('newNote'),
                      color: AppTheme.seed,
                      onTap: () async {
                        final now = DateTime.now().millisecondsSinceEpoch;
                        await AppDatabase.instance.saveNote(Note(
                          id: const Uuid().v4(), title: '', content: '',
                          createdAt: now, updatedAt: now,
                        ), version: false);
                        if (context.mounted) {
                          ref.read(navIndexProvider.notifier).state = 1;
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _QuickAction(
                      icon: Icons.checklist_rounded,
                      label: l.get('newTodo'),
                      color: const Color(0xFFFF8A65),
                      onTap: () => ref.read(navIndexProvider.notifier).state = 2,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _QuickAction(
                      icon: Icons.push_pin_rounded,
                      label: l.get('sticky'),
                      color: const Color(0xFF38B79B),
                      onTap: () => ref.read(navIndexProvider.notifier).state = 5,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _QuickAction(
                      icon: Icons.timer_rounded,
                      label: l.get('focus'),
                      color: const Color(0xFF9B7BFF),
                      onTap: () => ref.read(navIndexProvider.notifier).state = 4,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              LayoutBuilder(
                builder: (context, constraints) {
                  final twoCol = constraints.maxWidth > 760;
                  final widgets = <Widget>[
                    _TodayTodosCard(
                      todosAsync: todosAsync,
                      l: l,
                      onToggle: (id) => AppDatabase.instance.toggleTodo(id),
                      onMore: () => ref.read(navIndexProvider.notifier).state = 2,
                    ),
                    _RecentNotesCard(
                      notesAsync: notesAsync,
                      l: l,
                      onOpen: (id) {
                        ref.read(openNoteIdProvider.notifier).state = id;
                        ref.read(navIndexProvider.notifier).state = 1;
                      },
                    ),
                    _StatsCard(focusAsync: focusAsync, l: l),
                    _RemindersCard(eventsAsync: eventsAsync, l: l),
                  ];
                  if (!twoCol) {
                    return Column(
                      children: widgets
                          .map((w) => Padding(
                              padding: const EdgeInsets.only(bottom: 12), child: w))
                          .toList(),
                    );
                  }
                  return Column(
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: widgets[0]),
                          const SizedBox(width: 12),
                          Expanded(child: widgets[1]),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: widgets[2]),
                          const SizedBox(width: 12),
                          Expanded(child: widgets[3]),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      child: Column(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withOpacity(isDark ? 0.22 : 0.12),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: color, size: 21),
          ),
          const SizedBox(height: 8),
          Text(label,
              style: const TextStyle(fontSize: 11.5), textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _TodayTodosCard extends StatelessWidget {
  final AsyncValue<List<Todo>> todosAsync;
  final L10n l;
  final Future<void> Function(String) onToggle;
  final VoidCallback onMore;
  const _TodayTodosCard({
    required this.todosAsync,
    required this.l,
    required this.onToggle,
    required this.onMore,
  });

  @override
  Widget build(BuildContext context) => GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(
              title: l.get('todayTodos'),
              icon: Icons.check_circle_outline_rounded,
              action: TextButton(onPressed: onMore, child: Text(l.get('all'))),
            ),
            const SizedBox(height: 4),
            ...todosAsync.when(
              data: (todos) {
                if (todos.isEmpty) {
                  return [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 26),
                      child: Center(
                        child: Text(l.get('noTodos'),
                            style: TextStyle(
                                fontSize: 12,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurface
                                    .withOpacity(0.5))),
                      ),
                    )
                  ];
                }
                return todos.take(5).map((t) => _TodoRow(todo: t, onToggle: onToggle)).toList();
              },
              loading: () => [
                const Padding(
                  padding: EdgeInsets.all(20),
                  child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                )
              ],
              error: (e, _) => [Text('$e')],
            ),
          ],
        ),
      );
}

class _TodoRow extends StatelessWidget {
  final Todo todo;
  final Future<void> Function(String) onToggle;
  const _TodoRow({required this.todo, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final priorityColors = [
      Colors.grey,
      const Color(0xFF4CAF50),
      Colors.orange,
      Colors.redAccent
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: InkWell(
        onTap: () => onToggle(todo.id),
        borderRadius: BorderRadius.circular(8),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: todo.done ? Colors.green : Colors.transparent,
                border: Border.all(
                    color: todo.done
                        ? Colors.green
                        : priorityColors[todo.priority].withOpacity(0.7),
                    width: 2),
              ),
              child: todo.done
                  ? const Icon(Icons.check, size: 13, color: Colors.white)
                  : null,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                todo.title,
                style: TextStyle(
                  fontSize: 13,
                  decoration: todo.done ? TextDecoration.lineThrough : null,
                  color: todo.done
                      ? (isDark ? Colors.white38 : Colors.black38)
                      : (isDark ? Colors.white70 : Colors.black87),
                ),
              ),
            ),
            if (todo.dueAt != null)
              Text(formatDate(todo.dueAt!),
                  style: TextStyle(
                      fontSize: 10, color: isDark ? Colors.white54 : Colors.black45)),
          ],
        ),
      ),
    );
  }
}

class _RecentNotesCard extends StatelessWidget {
  final AsyncValue<List<Note>> notesAsync;
  final L10n l;
  final void Function(String) onOpen;
  const _RecentNotesCard({
    required this.notesAsync,
    required this.l,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) => GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(title: l.get('recentNotes'), icon: Icons.history_rounded),
            const SizedBox(height: 4),
            ...notesAsync.when(
              data: (notes) {
                if (notes.isEmpty) {
                  return [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 26),
                      child: Center(child: Text(l.get('noNotes'),
                          style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withOpacity(0.5)))),
                    )
                  ];
                }
                return notes.take(5).map((n) {
                  final color = AppTheme.noteColors[n.color] ?? AppTheme.noteColors['default']!;
                  return ListTile(
                    dense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    leading: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                    ),
                    title: Text(n.title.isEmpty ? l.get('untitled') : n.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5)),
                    subtitle: Text(
                      n.content.replaceAll(RegExp(r'\s'), ' ').trim(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 10.5),
                    ),
                    trailing: Text(formatDate(n.updatedAt),
                        style: const TextStyle(fontSize: 10)),
                    onTap: () => onOpen(n.id),
                  );
                }).toList();
              },
              loading: () => [
                const Padding(
                  padding: EdgeInsets.all(20),
                  child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                )
              ],
              error: (e, _) => [Text('$e')],
            ),
          ],
        ),
      );
}

class _StatsCard extends StatelessWidget {
  final AsyncValue<Map<String, int>> focusAsync;
  final L10n l;
  const _StatsCard({required this.focusAsync, required this.l});

  @override
  Widget build(BuildContext context) => GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(title: l.get('focusStats'), icon: Icons.insights_rounded),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _StatNumber(
                    value: '${focusAsync.value?['minutes'] ?? 0}',
                    label: l.get('minutes'),
                    color: AppTheme.seed,
                  ),
                ),
                Expanded(
                  child: _StatNumber(
                    value: '${focusAsync.value?['count'] ?? 0}',
                    label: l.get('sessions'),
                    color: const Color(0xFFFF8A65),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
}

class _StatNumber extends StatelessWidget {
  final String value;
  final String label;
  final Color color;
  const _StatNumber(
      {required this.value, required this.label, required this.color});

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Text(value,
              style: TextStyle(
                  fontSize: 30, fontWeight: FontWeight.w700, color: color)),
          Text(label,
              style: TextStyle(
                  fontSize: 11,
                  color: Theme.of(context).colorScheme.onSurface.withOpacity(0.55))),
        ],
      );
}

class _RemindersCard extends StatelessWidget {
  final AsyncValue<List<CalendarEvent>> eventsAsync;
  final L10n l;
  const _RemindersCard({required this.eventsAsync, required this.l});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final upcoming = eventsAsync.value
            ?.where((e) => e.startAt >= now)
            .take(4)
            .toList() ??
        [];
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(title: l.get('important'), icon: Icons.notifications_active_rounded),
          if (upcoming.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 26),
              child: Center(
                  child: Text('暂无即将到来的日程',
                      style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withOpacity(0.5)))),
            )
          else
            ...upcoming.map((e) => ListTile(
                  dense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  leading: Container(
                    width: 4,
                    height: 28,
                    decoration: BoxDecoration(
                        color: AppTheme.seed,
                        borderRadius: BorderRadius.circular(2)),
                  ),
                  title: Text(e.title,
                      style: const TextStyle(fontSize: 12.5),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  subtitle: Text(formatDateTime(e.startAt),
                      style: const TextStyle(fontSize: 10.5)),
                )),
        ],
      ),
    );
  }
}
