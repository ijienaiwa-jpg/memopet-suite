import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:window_manager/legacy.dart';

import 'core/l10n.dart';
import 'core/models.dart';
import 'core/providers.dart';
import 'core/theme.dart';
import 'ui/calendar_screen.dart';
import 'ui/focus_screen.dart';
import 'ui/home_screen.dart';
import 'ui/lock_screen.dart';
import 'ui/notes_screen.dart';
import 'ui/settings_screen.dart';
import 'ui/sticky_screen.dart';
import 'ui/todos_screen.dart';

final navIndexProvider = StateProvider<int>((ref) => 0);

class MemoFlowApp extends ConsumerWidget {
  const MemoFlowApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsAsync = ref.watch(settingsProvider);
    final settings = settingsAsync.value ?? const AppSettings();
    final isDark = settings.themeMode == 'dark' ||
        (settings.themeMode == 'system' &&
            MediaQuery.of(context).platformBrightness == Brightness.dark);

    return L10nScope(
      l10n: L10n(settings.locale),
      child: MaterialApp(
        title: 'MemoFlow',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(fontFamily: settings.fontFamily, fontSize: settings.fontSize),
        darkTheme: AppTheme.dark(fontFamily: settings.fontFamily, fontSize: settings.fontSize),
        themeMode: settings.themeMode == 'system'
            ? ThemeMode.system
            : (settings.themeMode == 'dark' ? ThemeMode.dark : ThemeMode.light),
        home: settings.lockEnabled
            ? LockScreen(onUnlocked: () => const AppShell())
            : const AppShell(),
        builder: (context, child) {
          final media = MediaQuery.of(context);
          return MediaQuery(
            data: media.copyWith(
              textScaler: media.textScaler.clamp(minScaleFactor: 0.85, maxScaleFactor: 1.4),
            ),
            child: Theme(
              data: Theme.of(context).copyWith(
                colorScheme: Theme.of(context).colorScheme.copyWith(
                      surfaceTint: isDark ? null : Colors.transparent,
                    ),
              ),
              child: child ?? const SizedBox.shrink(),
            ),
          );
        },
      ),
    );
  }
}

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> with WindowListener {
  static const _navItems = ['home', 'notes', 'todos', 'calendar', 'focus', 'sticky', 'settings'];
  static const _icons = [
    Icons.dashboard_rounded,
    Icons.sticky_note_2_rounded,
    Icons.checklist_rounded,
    Icons.calendar_month_rounded,
    Icons.timer_rounded,
    Icons.push_pin_rounded,
    Icons.settings_rounded,
  ];

  bool get _isDesktop => Platform.isWindows || Platform.isMacOS || Platform.isLinux;

  @override
  void initState() {
    super.initState();
    if (_isDesktop) windowManager.addListener(this);
  }

  @override
  void dispose() {
    if (_isDesktop) windowManager.removeListener(this);
    super.dispose();
  }

  @override
  void onWindowClose() async {
    // 桌面端点击关闭时最小化到托盘，便签可在后台继续使用
    final isPrevent = await windowManager.isPreventClose();
    if (!isPrevent) {
      await windowManager.setPreventClose(true);
      await windowManager.hide();
    }
  }

  Widget _page(int index) {
    switch (_navItems[index]) {
      case 'home':
        return const HomeScreen();
      case 'notes':
        return const NotesScreen();
      case 'todos':
        return const TodosScreen();
      case 'calendar':
        return const CalendarScreen();
      case 'focus':
        return const FocusScreen();
      case 'sticky':
        return const StickyScreen();
      case 'settings':
        return const SettingsScreen();
      default:
        return const HomeScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    final index = ref.watch(navIndexProvider);
    final l = L10n.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_isDesktop) {
      return Scaffold(
        body: Row(
          children: [
            Container(
              width: 228,
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF171A27) : Colors.white,
                border: Border(
                  right: BorderSide(
                    color: isDark ? Colors.white10 : Colors.black.withOpacity(0.06),
                  ),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(height: 34, child: DragToMoveArea(child: Container())),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 16, 18),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [AppTheme.seed, Color(0xFF8E7CFF)],
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.auto_stories_rounded,
                              color: Colors.white, size: 21),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('MemoFlow',
                                  style: Theme.of(context).textTheme.titleMedium),
                              Text(l.get('tagline'),
                                  style: TextStyle(
                                      fontSize: 10,
                                      color: isDark ? Colors.white38 : Colors.black38)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      itemCount: _navItems.length,
                      itemBuilder: (context, i) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          decoration: BoxDecoration(
                            color: i == index
                                ? AppTheme.seed.withOpacity(isDark ? 0.22 : 0.10)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: ListTile(
                            leading: Icon(_icons[i],
                                color: i == index
                                    ? AppTheme.seed
                                    : (isDark ? Colors.white54 : Colors.black45)),
                            title: Text(
                              l.get(_navItems[i] == 'home' ? 'home' : _navItems[i]),
                              style: TextStyle(
                                color: i == index
                                    ? AppTheme.seed
                                    : (isDark ? Colors.white70 : Colors.black54),
                                fontWeight:
                                    i == index ? FontWeight.w600 : FontWeight.normal,
                              ),
                            ),
                            onTap: () => ref.read(navIndexProvider.notifier).state = i,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: AppTheme.gradient(isDark, radius: 14),
                      child: Row(
                        children: [
                          Icon(Icons.offline_bolt_rounded,
                              size: 16, color: AppTheme.seed),
                          const SizedBox(width: 6),
                          Text('本地优先 · 离线可用',
                              style: TextStyle(
                                  fontSize: 11,
                                  color: isDark ? Colors.white60 : Colors.black54)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Column(
                children: [
                  SizedBox(
                    height: 38,
                    child: DragToMoveArea(
                      child: Stack(
                        alignment: Alignment.centerLeft,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(left: 20),
                            child: Text(
                              'MemoFlow  ·  ${l.get(_navItems[index] == 'home' ? 'home' : _navItems[index])}',
                              style: TextStyle(
                                  fontSize: 11,
                                  color: isDark ? Colors.white38 : Colors.black38),
                            ),
                          ),
                          Positioned(
                            right: 0,
                            child: WindowButtons(isDark: isDark),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 260),
                      switchInCurve: Curves.easeOutCubic,
                      child: KeyedSubtree(key: ValueKey(index), child: _page(index)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    // 移动端：底部导航
    final mobileItems = [0, 1, 2, 3, 4, 6]; // 便签板在首页入口
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 240),
          switchInCurve: Curves.easeOutCubic,
          child: KeyedSubtree(key: ValueKey(index), child: _page(index)),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: mobileItems.indexOf(index) < 0 ? 0 : mobileItems.indexOf(index),
        onDestinationSelected: (i) => ref.read(navIndexProvider.notifier).state = mobileItems[i],
        destinations: [
          NavigationDestination(icon: const Icon(Icons.dashboard_outlined),
              selectedIcon: const Icon(Icons.dashboard_rounded), label: l.get('home')),
          NavigationDestination(icon: const Icon(Icons.sticky_note_2_outlined),
              selectedIcon: const Icon(Icons.sticky_note_2_rounded), label: l.get('notes')),
          NavigationDestination(icon: const Icon(Icons.checklist_outlined),
              selectedIcon: const Icon(Icons.checklist_rounded), label: l.get('todos')),
          NavigationDestination(icon: const Icon(Icons.calendar_month_outlined),
              selectedIcon: const Icon(Icons.calendar_month_rounded), label: l.get('calendar')),
          NavigationDestination(icon: const Icon(Icons.timer_outlined),
              selectedIcon: const Icon(Icons.timer_rounded), label: l.get('focus')),
          NavigationDestination(icon: const Icon(Icons.settings_outlined),
              selectedIcon: const Icon(Icons.settings_rounded), label: l.get('settings')),
        ],
      ),
    );
  }
}

class WindowButtons extends StatelessWidget {
  final bool isDark;
  const WindowButtons({super.key, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _btn(Icons.remove, () => windowManager.minimize()),
        _btn(Icons.crop_square, () async {
          await windowManager.isMaximized()
              ? windowManager.unmaximize()
              : windowManager.maximize();
        }),
        _btn(Icons.close, () => windowManager.hide(), danger: true),
      ],
    );
  }

  Widget _btn(IconData icon, VoidCallback onTap, {bool danger = false}) => SizedBox(
        width: 42,
        height: 38,
        child: InkWell(
          onTap: onTap,
          child: Icon(icon,
              size: 15,
              color: danger
                  ? (isDark ? Colors.white60 : Colors.black54)
                  : (isDark ? Colors.white54 : Colors.black45)),
        ),
      );
}

/// 供桌面端从任意页面创建便签
void openStickyBoard(WidgetRef ref) {
  ref.read(navIndexProvider.notifier).state = 5;
}
