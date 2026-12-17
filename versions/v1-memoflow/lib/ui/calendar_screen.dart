import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../core/database.dart';
import '../core/l10n.dart';
import '../core/models.dart';
import '../core/providers.dart';
import '../core/theme.dart';
import 'common.dart';

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  bool _weekMode = false;
  DateTime _anchor = DateTime(DateTime.now().year, DateTime.now().month, 1);

  void _shift(int amount) {
    setState(() => _anchor = _weekMode
        ? _anchor.add(Duration(days: 7 * amount))
        : DateTime(_anchor.year, _anchor.month + amount, 1));
  }

  Future<void> _addEvent([DateTime? initial]) async {
    final titleCtrl = TextEditingController();
    var start = initial ?? DateTime.now();
    var end = start.add(const Duration(hours: 1));
    var allDay = false;
    final l = L10n.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(l.get('addEvent')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: titleCtrl, autofocus: true,
                  decoration: InputDecoration(hintText: l.get('title'))),
              const SizedBox(height: 10),
              SwitchListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                value: allDay,
                title: Text(l.get('allDay'), style: const TextStyle(fontSize: 12)),
                onChanged: (v) => setS(() => allDay = v),
              ),
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.play_arrow_rounded, size: 18),
                title: Text('${l.get('start')}: ${formatDateTime(start.millisecondsSinceEpoch)}',
                    style: const TextStyle(fontSize: 12)),
                onTap: () async {
                  final d = await showDatePicker(
                      context: ctx,
                      initialDate: start,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2040));
                  if (d == null) return;
                  final t = await showTimePicker(
                      context: ctx, initialTime: TimeOfDay.fromDateTime(start));
                  setS(() => start = DateTime(d.year, d.month, d.day,
                      t?.hour ?? start.hour, t?.minute ?? start.minute));
                },
              ),
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.stop_rounded, size: 18),
                title: Text('${l.get('end')}: ${formatDateTime(end.millisecondsSinceEpoch)}',
                    style: const TextStyle(fontSize: 12)),
                onTap: () async {
                  final d = await showDatePicker(
                      context: ctx,
                      initialDate: end,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2040));
                  if (d == null) return;
                  final t = await showTimePicker(
                      context: ctx, initialTime: TimeOfDay.fromDateTime(end));
                  setS(() => end = DateTime(d.year, d.month, d.day,
                      t?.hour ?? end.hour, t?.minute ?? end.minute));
                },
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l.get('cancel'))),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l.get('save'))),
          ],
        ),
      ),
    );
    if (ok == true && titleCtrl.text.trim().isNotEmpty) {
      await AppDatabase.instance.saveEvent(CalendarEvent(
        id: const Uuid().v4(),
        title: titleCtrl.text.trim(),
        startAt: start.millisecondsSinceEpoch,
        endAt: end.millisecondsSinceEpoch,
        allDay: allDay,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final eventsAsync = ref.watch(eventsProvider);
    final todosAsync = ref.watch(todosProvider);
    final l = L10n.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final events = eventsAsync.value ?? [];
    final todos = todosAsync.value ?? [];

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: Row(
            children: [
              IconButton(
                  onPressed: () => _shift(-1), icon: const Icon(Icons.chevron_left_rounded)),
              Text(
                _weekMode
                    ? '${formatDate(_anchor.millisecondsSinceEpoch)} - ${formatDate(_anchor.add(const Duration(days: 6)).millisecondsSinceEpoch)}'
                    : '${_anchor.year} 年 ${_anchor.month} 月',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              IconButton(
                  onPressed: () => _shift(1), icon: const Icon(Icons.chevron_right_rounded)),
              TextButton(onPressed: () => setState(() {
                _anchor = DateTime(DateTime.now().year, DateTime.now().month, 1);
              }), child: Text(l.get('today'))),
              const Spacer(),
              SegmentedButton<bool>(
                segments: [
                  ButtonSegment(value: false, label: Text(l.get('month'))),
                  ButtonSegment(value: true, label: Text(l.get('week'))),
                ],
                selected: {_weekMode},
                onSelectionChanged: (v) => setState(() => _weekMode = v.first),
                showSelectedIcon: false,
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: () => _addEvent(),
                icon: const Icon(Icons.add, size: 18),
                label: Text(l.get('addEvent')),
              ),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Icon(Icons.event_rounded, size: 12, color: AppTheme.seed),
              SizedBox(width: 4),
              Text('日程', style: TextStyle(fontSize: 10)),
              SizedBox(width: 12),
              Icon(Icons.checklist_rounded, size: 12, color: Color(0xFFFF8A65)),
              SizedBox(width: 4),
              Text('待办截止', style: TextStyle(fontSize: 10)),
            ],
          ),
        ),
        Expanded(
          child: _weekMode
              ? _WeekView(anchor: _anchor, events: events, todos: todos,
                  onAdd: _addEvent,
                  onDelete: (id) => AppDatabase.instance.deleteEvent(id))
              : _MonthView(anchor: _anchor, events: events, todos: todos,
                  onAdd: _addEvent,
                  onDelete: (id) => AppDatabase.instance.deleteEvent(id)),
        ),
      ],
    );
    return Scaffold(
      appBar: AppBar(title: Text(l.get('calendar'))),
      body: content,
    );
  }
}

typedef _OnAdd = void Function(DateTime);
typedef _OnDelete = void Function(String);

class _MonthView extends StatelessWidget {
  final DateTime anchor;
  final List<CalendarEvent> events;
  final List<Todo> todos;
  final _OnAdd onAdd;
  final _OnDelete onDelete;
  const _MonthView({required this.anchor, required this.events, required this.todos,
    required this.onAdd, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final first = DateTime(anchor.year, anchor.month, 1);
    final leading = first.weekday - 1;
    final days = DateTime(anchor.year, anchor.month + 1, 0).day;
    final cells = List<DateTime?>.filled(leading, null) +
        List.generate(days, (i) => DateTime(anchor.year, anchor.month, i + 1));
    while (cells.length % 7 != 0) {
      cells.add(null);
    }
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final today = DateTime.now();
    final weekdays = L10n.of(context).weekdays;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        children: [
          Row(
            children: weekdays
                .map((d) => Expanded(child: Center(
                    child: Text(d, style: TextStyle(
                        fontSize: 11,
                        color: isDark ? Colors.white54 : Colors.black45)))))
                .toList(),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: GridView.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7, childAspectRatio: 0.82),
              itemCount: cells.length,
              itemBuilder: (context, i) {
                final day = cells[i];
                if (day == null) return const SizedBox.shrink();
                final isToday = day.year == today.year &&
                    day.month == today.month && day.day == today.day;
                final dayEvents = events.where((e) =>
                    e.startAt >= day.millisecondsSinceEpoch &&
                    e.startAt < day.add(const Duration(days: 1)).millisecondsSinceEpoch).toList();
                final dayTodos = todos.where((t) =>
                    t.dueAt != null &&
                    t.dueAt! >= day.millisecondsSinceEpoch &&
                    t.dueAt! < day.add(const Duration(days: 1)).millisecondsSinceEpoch).toList();
                return InkWell(
                  onTap: () => onAdd(day.add(const Duration(hours: 9))),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    margin: const EdgeInsets.all(2),
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: isToday
                          ? AppTheme.seed.withOpacity(isDark ? 0.2 : 0.09)
                          : (isDark ? Colors.white.withOpacity(0.03) : Colors.black.withOpacity(0.02)),
                      borderRadius: BorderRadius.circular(10),
                      border: isToday
                          ? Border.all(color: AppTheme.seed.withOpacity(0.5))
                          : null,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${day.day}',
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
                                color: isToday ? AppTheme.seed : null)),
                        const SizedBox(height: 3),
                        ...dayEvents.take(2).map((e) => Container(
                          margin: const EdgeInsets.only(bottom: 2),
                          padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
                          decoration: BoxDecoration(
                              color: AppTheme.seed.withOpacity(0.16),
                              borderRadius: BorderRadius.circular(3)),
                          child: Text(e.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 8, color: AppTheme.seed)),
                        )),
                        if (dayTodos.isNotEmpty)
                          Text('${dayTodos.length} 待办',
                              style: const TextStyle(
                                  fontSize: 8, color: Color(0xFFFF8A65))),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _WeekView extends StatelessWidget {
  final DateTime anchor;
  final List<CalendarEvent> events;
  final List<Todo> todos;
  final _OnAdd onAdd;
  final _OnDelete onDelete;
  const _WeekView({required this.anchor, required this.events, required this.todos,
    required this.onAdd, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final monday = anchor.subtract(Duration(days: anchor.weekday - 1));
    final days = List.generate(7, (i) => DateTime(monday.year, monday.month, monday.day + i));
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      itemCount: 7,
      itemBuilder: (context, i) {
        final day = days[i];
        final dayEvents = events.where((e) =>
            e.startAt >= day.millisecondsSinceEpoch &&
            e.startAt < day.add(const Duration(days: 1)).millisecondsSinceEpoch).toList();
        final dayTodos = todos.where((t) =>
            t.dueAt != null &&
            t.dueAt! >= day.millisecondsSinceEpoch &&
            t.dueAt! < day.add(const Duration(days: 1)).millisecondsSinceEpoch).toList();
        return GlassCard(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text('${day.month}/${day.day} 周${['一','二','三','四','五','六','日'][i]}',
                      style: Theme.of(context).textTheme.titleSmall),
                  const Spacer(),
                  IconButton(
                      icon: const Icon(Icons.add, size: 18),
                      onPressed: () => onAdd(day.add(const Duration(hours: 9)))),
                ],
              ),
              ...dayEvents.map((e) => ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Container(
                    width: 4, height: 24,
                    decoration: BoxDecoration(
                        color: AppTheme.seed,
                        borderRadius: BorderRadius.circular(2))),
                title: Text(e.title, style: const TextStyle(fontSize: 12)),
                subtitle: Text(formatTime(e.startAt), style: const TextStyle(fontSize: 10)),
                trailing: IconButton(
                    icon: Icon(Icons.delete_outline,
                        size: 16, color: isDark ? Colors.white38 : Colors.black38),
                    onPressed: () => onDelete(e.id)),
              )),
              ...dayTodos.map((t) => ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.check_circle_outline,
                    size: 16, color: t.done ? Colors.green : const Color(0xFFFF8A65)),
                title: Text(t.title,
                    style: TextStyle(
                        fontSize: 12,
                        decoration: t.done ? TextDecoration.lineThrough : null)),
                subtitle: t.dueAt == null
                    ? null
                    : Text(formatTime(t.dueAt!), style: const TextStyle(fontSize: 10)),
              )),
            ],
          ),
        );
      },
    );
  }
}
