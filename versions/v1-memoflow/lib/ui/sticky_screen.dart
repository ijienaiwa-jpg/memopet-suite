import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:window_manager/legacy.dart';

import '../core/database.dart';
import '../core/l10n.dart';
import '../core/models.dart';
import '../core/providers.dart';
import '../core/theme.dart';
import 'common.dart';

class StickyScreen extends ConsumerStatefulWidget {
  const StickyScreen({super.key});

  @override
  ConsumerState<StickyScreen> createState() => _StickyScreenState();
}

class _StickyScreenState extends ConsumerState<StickyScreen> {
  bool get _desktop => Platform.isWindows || Platform.isMacOS || Platform.isLinux;

  Future<void> _add() async {
    final count = (ref.read(stickiesProvider).value ?? []).length;
    await AppDatabase.instance.saveSticky(StickyNote(
      id: const Uuid().v4(),
      content: '',
      x: 30 + (count % 4) * 40.0,
      y: 30 + (count % 4) * 36.0,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final stickiesAsync = ref.watch(stickiesProvider);
    final l = L10n.of(context);
    final stickies = stickiesAsync.value ?? [];

    return Scaffold(
      appBar: AppBar(
        title: Text(l.get('stickyBoard')),
        actions: [
          if (_desktop)
            IconButton(
              tooltip: '窗口置顶',
              icon: const Icon(Icons.flip_to_front_rounded),
              onPressed: () async {
                final value = await windowManager.isAlwaysOnTop();
                await windowManager.setAlwaysOnTop(!value);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(!value ? '主窗口已置顶' : '已取消置顶'),
                  ));
                }
              },
            ),
          FilledButton.icon(
            onPressed: _add,
            icon: const Icon(Icons.add, size: 18),
            label: Text(l.get('addSticky')),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: stickies.isEmpty
          ? EmptyState(
              icon: Icons.sticky_note_2_outlined,
              title: '还没有便签',
              subtitle: '点击右上角添加一张便签',
              action: FilledButton.icon(
                onPressed: _add,
                icon: const Icon(Icons.add),
                label: Text(l.get('addSticky')),
              ),
            )
          : LayoutBuilder(
              builder: (context, constraints) {
                return Stack(
                  children: [
                    for (final s in stickies)
                      _StickyCard(
                        sticky: s,
                        maxWidth: constraints.maxWidth,
                        maxHeight: constraints.maxHeight,
                      ),
                  ],
                );
              },
            ),
    );
  }
}

class _StickyCard extends StatefulWidget {
  final StickyNote sticky;
  final double maxWidth;
  final double maxHeight;
  const _StickyCard({
    required this.sticky,
    required this.maxWidth,
    required this.maxHeight,
  });

  @override
  State<_StickyCard> createState() => _StickyCardState();
}

class _StickyCardState extends State<_StickyCard> {
  late TextEditingController _controller;
  bool _editing = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.sticky.content);
    _controller.addListener(_persistText);
  }

  void _persistText() =>
      AppDatabase.instance.saveSticky(widget.sticky.copyWith(content: _controller.text));

  @override
  void didUpdateWidget(covariant _StickyCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sticky.id != widget.sticky.id) {
      _controller.text = widget.sticky.content;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _showMenu() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('便签设置', style: Theme.of(ctx).textTheme.titleMedium),
            const SizedBox(height: 16),
            Text('颜色', style: Theme.of(ctx).textTheme.labelMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: AppTheme.stickyColors.entries.map((e) => GestureDetector(
                onTap: () {
                  AppDatabase.instance
                      .saveSticky(widget.sticky.copyWith(color: e.key));
                  Navigator.pop(ctx);
                },
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: e.value,
                    shape: BoxShape.circle,
                    border: widget.sticky.color == e.key
                        ? Border.all(color: Colors.blue, width: 2)
                        : null,
                  ),
                ),
              )).toList(),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Icon(Icons.opacity_rounded, size: 18),
                const SizedBox(width: 8),
                const Text('透明度'),
                Expanded(
                  child: Slider(
                    value: widget.sticky.opacity,
                    min: 0.35,
                    max: 1,
                    onChanged: (v) => AppDatabase.instance
                        .saveSticky(widget.sticky.copyWith(opacity: v)),
                  ),
                ),
                Text('${(widget.sticky.opacity * 100).round()}%',
                    style: const TextStyle(fontSize: 11)),
              ],
            ),
            const SizedBox(height: 12),
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded),
              title: const Text('删除便签'),
              onTap: () {
                AppDatabase.instance.deleteSticky(widget.sticky.id);
                Navigator.pop(ctx);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.sticky;
    final bg = AppTheme.stickyColors[s.color] ?? AppTheme.stickyColors['yellow']!;
    final x = s.x.clamp(0.0, (widget.maxWidth - 80).clamp(0.0, double.maxFinite));
    final y = s.y.clamp(0.0, (widget.maxHeight - 80).clamp(0.0, double.maxFinite));
    final width = s.width.clamp(160.0, widget.maxWidth - 16);
    final height = s.height.clamp(120.0, widget.maxHeight - 16);

    return AnimatedPositioned(
      duration: _editing ? Duration.zero : const Duration(milliseconds: 80),
      left: x,
      top: y,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        width: width,
        height: height,
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onPanUpdate: (d) {
            if (_editing) return;
            AppDatabase.instance.saveSticky(s.copyWith(
              x: (s.x + d.delta.dx).clamp(0.0, widget.maxWidth - 60),
              y: (s.y + d.delta.dy).clamp(0.0, widget.maxHeight - 60),
            ));
          },
          child: Container(
            decoration: BoxDecoration(
              color: bg.withOpacity(s.opacity),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.18),
                  blurRadius: 16,
                  offset: const Offset(2, 6),
                ),
              ],
              border: Border.all(color: Colors.white.withOpacity(0.4)),
            ),
            child: Column(
              children: [
                GestureDetector(
                  onPanUpdate: (d) {
                    if (_editing) return;
                    AppDatabase.instance.saveSticky(s.copyWith(
                      x: (s.x + d.delta.dx).clamp(0.0, widget.maxWidth - 60),
                      y: (s.y + d.delta.dy).clamp(0.0, widget.maxHeight - 60),
                    ));
                  },
                  child: Container(
                    height: 34,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Row(
                      children: [
                        const Icon(Icons.drag_indicator_rounded,
                            size: 16, color: Colors.black38),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.more_horiz_rounded, size: 17),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          onPressed: _showMenu,
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded, size: 17),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          onPressed: () =>
                              AppDatabase.instance.deleteSticky(s.id),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    maxLines: null,
                    expands: true,
                    textAlignVertical: TextAlignVertical.top,
                    style: const TextStyle(fontSize: 13, color: Color(0xFF2A2A2A)),
                    decoration: const InputDecoration(
                      hintText: '写点什么…',
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                      contentPadding: EdgeInsets.fromLTRB(14, 0, 14, 12),
                    ),
                    onTap: () => setState(() => _editing = true),
                    onEditingComplete: () => setState(() => _editing = false),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onPanUpdate: (d) => AppDatabase.instance.saveSticky(s.copyWith(
                    width: (s.width + d.delta.dx).clamp(160.0, widget.maxWidth - x - 8),
                    height: (s.height + d.delta.dy).clamp(120.0, widget.maxHeight - y - 8),
                  )),
                  child: SizedBox(
                    height: 18,
                    child: Align(
                      alignment: Alignment.bottomRight,
                      child: Padding(
                        padding: const EdgeInsets.all(3),
                        child: Icon(Icons.unfold_more,
                            size: 12, color: Colors.black.withOpacity(0.25)),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
