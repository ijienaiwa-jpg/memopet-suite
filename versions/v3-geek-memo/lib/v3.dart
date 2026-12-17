import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';
import 'package:window_manager/legacy.dart';

import 'core.dart';
import 'dora_image_pet.dart';

/// 7 套炫酷主题：一键切换，全部持久化
class GeekTheme {
  final String name;
  final String subtitle;
  final Color bgTop;
  final Color bgBottom;
  final Color surface;
  final Color surfaceAlt;
  final Color border;
  final Color primary;
  final Color accent;
  final Color text;
  final Color muted;

  const GeekTheme({
    required this.name,
    required this.subtitle,
    required this.bgTop,
    required this.bgBottom,
    required this.surface,
    required this.surfaceAlt,
    required this.border,
    required this.primary,
    required this.accent,
    required this.text,
    required this.muted,
  });
}

const geekThemes = <GeekTheme>[
  GeekTheme(
      name: '极夜霓虹',
      subtitle: 'CYBER NIGHT',
      bgTop: Color(0xFF0B1020),
      bgBottom: Color(0xFF101B33),
      surface: Color(0xFF151D31),
      surfaceAlt: Color(0xFF1C2740),
      border: Color(0x2EFFFFFF),
      primary: Color(0xFF38E1D0),
      accent: Color(0xFF9B6CFF),
      text: Color(0xFFF2F6FF),
      muted: Color(0xFF8FA0BD)),
  GeekTheme(
      name: '赛博薄荷',
      subtitle: 'NEON MINT',
      bgTop: Color(0xFF081411),
      bgBottom: Color(0xFF0C1D1A),
      surface: Color(0xFF102521),
      surfaceAlt: Color(0xFF16322C),
      border: Color(0x2A8CFFD6),
      primary: Color(0xFF3DDC97),
      accent: Color(0xFF00C2FF),
      text: Color(0xFFEAFFF6),
      muted: Color(0xFF88A99E)),
  GeekTheme(
      name: '熔岩核心',
      subtitle: 'LAVA CORE',
      bgTop: Color(0xFF170C0A),
      bgBottom: Color(0xFF24110D),
      surface: Color(0xFF2A1712),
      surfaceAlt: Color(0xFF382019),
      border: Color(0x33FF9F43),
      primary: Color(0xFFFF9F43),
      accent: Color(0xFFFF4D6D),
      text: Color(0xFFFFF3EA),
      muted: Color(0xFFB79A8C)),
  GeekTheme(
      name: '深空蓝移',
      subtitle: 'DEEP BLUE',
      bgTop: Color(0xFF060F1F),
      bgBottom: Color(0xFF0A1A32),
      surface: Color(0xFF10243E),
      surfaceAlt: Color(0xFF16304F),
      border: Color(0x2F4DA6FF),
      primary: Color(0xFF4DA6FF),
      accent: Color(0xFF7D7CFF),
      text: Color(0xFFF0F6FF),
      muted: Color(0xFF8CA6C4)),
  GeekTheme(
      name: '暗夜紫电',
      subtitle: 'VIOLET VOLT',
      bgTop: Color(0xFF10091A),
      bgBottom: Color(0xFF1A0F2B),
      surface: Color(0xFF231536),
      surfaceAlt: Color(0xFF2E1C46),
      border: Color(0x33C77DFF),
      primary: Color(0xFFC77DFF),
      accent: Color(0xFFFF5FA2),
      text: Color(0xFFFBF2FF),
      muted: Color(0xFFA996BC)),
  GeekTheme(
      name: '银翼战术',
      subtitle: 'STEEL ARC',
      bgTop: Color(0xFFE8EDF4),
      bgBottom: Color(0xFFF5F7FA),
      surface: Color(0xFFFFFFFF),
      surfaceAlt: Color(0xFFEDF2F8),
      border: Color(0x331B365C),
      primary: Color(0xFF2D6CDF),
      accent: Color(0xFF00A8A8),
      text: Color(0xFF16233A),
      muted: Color(0xFF6B7C93)),
  GeekTheme(
      name: '破晓赤焰',
      subtitle: 'CRIMSON DAWN',
      bgTop: Color(0xFF170810),
      bgBottom: Color(0xFF25101A),
      surface: Color(0xFF2B1420),
      surfaceAlt: Color(0xFF3A1B2B),
      border: Color(0x33FF5C7A),
      primary: Color(0xFFFF5C7A),
      accent: Color(0xFFFFC93C),
      text: Color(0xFFFFF1F5),
      muted: Color(0xFFB99AA6)),
];

class GeekMemoApp extends StatefulWidget {
  const GeekMemoApp({super.key});

  @override
  State<GeekMemoApp> createState() => _GeekMemoAppState();
}

class _GeekMemoAppState extends State<GeekMemoApp> {
  int _themeIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    final raw = await NoteStore.instance.getSetting('themeIndex');
    final i = int.tryParse(raw ?? '') ?? 0;
    if (mounted) setState(() => _themeIndex = i % geekThemes.length);
  }

  Future<void> _setTheme(int i) async {
    setState(() => _themeIndex = i);
    await NoteStore.instance.setSetting('themeIndex', '$i');
  }

  @override
  Widget build(BuildContext context) {
    final t = geekThemes[_themeIndex];
    final scheme = ColorScheme.fromSeed(
      seedColor: t.primary,
      brightness: ThemeData.estimateBrightnessForColor(t.surface),
      surface: t.surface,
      onSurface: t.text,
      primary: t.primary,
    );
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: '极客手记 · MemoPet V3',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: scheme,
        scaffoldBackgroundColor: t.bgTop,
        fontFamily: 'PingFang SC',
        splashFactory: InkSparkle.splashFactory,
        cardTheme: CardThemeData(
          elevation: 0,
          color: t.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        ),
        iconTheme: IconThemeData(color: t.muted, size: 20),
        textTheme: TextTheme(
          bodyMedium: TextStyle(color: t.text),
          bodySmall: TextStyle(color: t.muted),
        ),
        inputDecorationTheme: const InputDecorationTheme(
          border: InputBorder.none,
          focusedBorder: InputBorder.none,
          enabledBorder: InputBorder.none,
        ),
      ),
      home: GeekHomePage(
        theme: t,
        themeIndex: _themeIndex,
        onThemeChanged: _setTheme,
      ),
    );
  }
}

class GeekHomePage extends StatefulWidget {
  final GeekTheme theme;
  final int themeIndex;
  final ValueChanged<int> onThemeChanged;
  const GeekHomePage({
    super.key,
    required this.theme,
    required this.themeIndex,
    required this.onThemeChanged,
  });

  @override
  State<GeekHomePage> createState() => _GeekHomePageState();
}

class _GeekHomePageState extends State<GeekHomePage> {
  final _store = NoteStore.instance;
  final _uuid = const Uuid();
  final _search = TextEditingController();
  final _titleCtl = TextEditingController();
  final _bodyCtl = TextEditingController();
  final _todoCtl = TextEditingController();

  List<Note> _notes = [];
  List<Todo> _todos = [];
  Note? _current;
  Mood _mood = Mood.idle;
  String _view = 'all';
  String _sort = 'updated';
  bool _editorOpen = false;
  bool _saving = false;
  bool _petMode = false;
  bool _bubble = false;
  int _tab = 0;
  bool _editGuard = true;
  DateTime? _lastSave;
  Timer? _moodTimer;
  Note? _undoNote;

  bool get _isDesktop => Platform.isWindows || Platform.isMacOS || Platform.isLinux;

  @override
  void initState() {
    super.initState();
    _load();
    _search.addListener(() => setState(() {}));
    _titleCtl.addListener(_onEdit);
    _bodyCtl.addListener(_onEdit);
  }

  @override
  void dispose() {
    _moodTimer?.cancel();
    _search.dispose();
    _titleCtl.dispose();
    _bodyCtl.dispose();
    _todoCtl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final notes = await _store.allNotes();
    final todos = await _store.allTodos();
    if (mounted) setState(() {
      _notes = notes;
      _todos = todos;
    });
  }

  int get todayStart {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day).millisecondsSinceEpoch;
  }

  int get todayLeft => _todos.where((t) => t.date == todayStart && !t.done).length;

  void _setMood(Mood m, {Duration delay = const Duration(seconds: 4)}) {
    _moodTimer?.cancel();
    if (!mounted) return;
    setState(() => _mood = m);
    _moodTimer = Timer(delay, () {
      if (mounted) setState(() => _mood = Mood.idle);
    });
  }

  void _onEdit() {
    if (!_editGuard || _current == null) return;
    setState(() => _saving = true);
    _setMood(Mood.thinking, delay: const Duration(milliseconds: 900));
    _saveDebounced();
  }

  void _saveDebounced() {
    final now = DateTime.now();
    if (_lastSave != null && now.difference(_lastSave!).inMilliseconds < 900) return;
    _lastSave = now;
    Future.delayed(const Duration(milliseconds: 1000), () async {
      if (_current == null || !mounted) return;
      final updated = _current!.copyWith(
        title: _titleCtl.text.trim().isEmpty ? '无标题手记' : _titleCtl.text.trim(),
        content: _bodyCtl.text,
        updatedAt: DateTime.now().millisecondsSinceEpoch,
      );
      await _store.upsertNote(updated);
      if (!mounted) return;
      setState(() {
        _current = updated;
        _saving = false;
        final i = _notes.indexWhere((n) => n.id == updated.id);
        if (i >= 0) _notes[i] = updated;
      });
      _setMood(Mood.happy, delay: const Duration(seconds: 2));
    });
  }

  Future<void> _flushSave() async {
    if (_current == null) return;
    final updated = _current!.copyWith(
      title: _titleCtl.text.trim().isEmpty ? '无标题手记' : _titleCtl.text.trim(),
      content: _bodyCtl.text,
      updatedAt: DateTime.now().millisecondsSinceEpoch,
    );
    await _store.upsertNote(updated);
    _current = updated;
    final i = _notes.indexWhere((n) => n.id == updated.id);
    if (i >= 0) _notes[i] = updated;
  }

  Future<void> _create() async {
    await _flushSave();
    final now = DateTime.now().millisecondsSinceEpoch;
    final note = Note(
      id: _uuid.v4(),
      title: '',
      content: '',
      category: _view == 'favorites' || _view == 'all' || _view.startsWith('cat:')
          ? (_view.startsWith('cat:') ? _view.substring(4) : 'life')
          : 'life',
      colorIndex: _notes.length % noteColors.length,
      createdAt: now,
      updatedAt: now,
    );
    await _store.upsertNote(note);
    setState(() {
      _notes.insert(0, note);
      _openEditor(note, reset: true);
      _tab = 0;
    });
    _setMood(Mood.happy, delay: const Duration(seconds: 3));
  }

  void _openEditor(Note n, {bool reset = false}) {
    _editGuard = false;
    _current = n;
    _titleCtl.text = reset ? '' : (n.title == '无标题手记' ? '' : n.title);
    _bodyCtl.text = n.content;
    _editGuard = true;
    setState(() => _editorOpen = true);
  }

  void _closeEditor() {
    _flushSave();
    setState(() => _editorOpen = false);
  }

  Future<void> _delete(Note n) async {
    await _store.deleteNote(n.id);
    _undoNote = n;
    setState(() {
      _notes.removeWhere((x) => x.id == n.id);
      if (_current?.id == n.id) {
        _current = null;
        _editorOpen = false;
      }
    });
    _setMood(Mood.sad);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('已删除「${n.title.isEmpty ? "无标题手记" : n.title}」'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: widget.theme.surfaceAlt,
        duration: const Duration(seconds: 4),
        action: SnackBarAction(
          label: '撤销',
          textColor: widget.theme.primary,
          onPressed: () async {
            if (_undoNote == null) return;
            await _store.upsertNote(_undoNote!);
            setState(() => _notes.insert(0, _undoNote!));
            _undoNote = null;
          },
        ),
      ));
    }
  }

  Future<void> _updateNote(Note n) async {
    await _store.upsertNote(n);
    setState(() {
      final i = _notes.indexWhere((x) => x.id == n.id);
      if (i >= 0) _notes[i] = n;
      if (_current?.id == n.id) _current = n;
    });
  }

  Future<void> _toggleFavorite(Note n) async {
    await _updateNote(n.copyWith(favorite: !n.favorite));
    _setMood(n.favorite ? Mood.idle : Mood.love, delay: const Duration(seconds: 2));
  }

  Future<void> _togglePin(Note n) async {
    await _updateNote(n.copyWith(pinned: !n.pinned));
    _setMood(Mood.happy, delay: const Duration(seconds: 2));
  }

  Future<void> _addTodo() async {
    final text = _todoCtl.text.trim();
    if (text.isEmpty) return;
    final t = Todo(
      id: _uuid.v4(), title: text, date: todayStart,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );
    await _store.upsertTodo(t);
    _todoCtl.clear();
    setState(() => _todos.add(t));
    _setMood(Mood.happy, delay: const Duration(seconds: 2));
  }

  Future<void> _toggleTodo(Todo t) async {
    await _store.upsertTodo(t.copyWith(done: !t.done));
    setState(() {
      final i = _todos.indexWhere((x) => x.id == t.id);
      if (i >= 0) _todos[i] = t.copyWith(done: !t.done);
    });
    _setMood(Mood.happy, delay: const Duration(seconds: 2));
  }

  Future<void> _deleteTodo(Todo t) async {
    await _store.deleteTodo(t.id);
    setState(() => _todos.removeWhere((x) => x.id == t.id));
  }

  Future<void> _enterPetMode() async {
    if (!_isDesktop) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('桌面悬浮桌宠仅在 Windows / macOS / Linux 可用')),
      );
      return;
    }
    await _flushSave();
    try {
      await windowManager.setMinimumSize(const Size(190, 230));
      await windowManager.setMaximumSize(const Size(190, 230));
      await windowManager.setSize(const Size(190, 230));
      await windowManager.setAlignment(Alignment.bottomRight, animate: true);
      await windowManager.setAlwaysOnTop(true);
      await windowManager.setBackgroundColor(Colors.transparent);
    } catch (_) {}
    setState(() => _petMode = true);
  }

  Future<void> _exitPetMode() async {
    try {
      await windowManager.setAlwaysOnTop(false);
      await windowManager.setBackgroundColor(widget.theme.bgTop);
      await windowManager.setMaximumSize(const Size(4096, 4096));
      await windowManager.setMinimumSize(const Size(940, 620));
      await windowManager.setSize(const Size(1280, 820));
      await windowManager.setAlignment(Alignment.center, animate: true);
      await windowManager.focus();
    } catch (_) {}
    setState(() {
      _petMode = false;
      _bubble = false;
    });
  }

  List<Note> get _visibleNotes {
    final q = _search.text.trim().toLowerCase();
    var list = _notes.where((n) {
      if (_view == 'favorites') return n.favorite;
      if (_view.startsWith('cat:')) return n.category == _view.substring(4);
      return true;
    }).where((n) {
      if (q.isEmpty) return true;
      return n.title.toLowerCase().contains(q) || n.content.toLowerCase().contains(q);
    }).toList();
    list.sort((a, b) {
      if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
      if (_sort == 'created') return b.createdAt.compareTo(a.createdAt);
      if (_sort == 'title') return a.title.compareTo(b.title);
      return b.updatedAt.compareTo(a.updatedAt);
    });
    return list;
  }

  @override
  Widget build(BuildContext context) {
    if (_petMode) return _buildPetWindow();
    final wide = MediaQuery.of(context).size.width >= 1080;
    final t = widget.theme;
    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [t.bgTop, t.bgBottom],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              top: -180,
              left: -120,
              child: _Glow(color: t.accent.withValues(alpha: .18), size: 480),
            ),
            Positioned(
              bottom: -220,
              right: -140,
              child: _Glow(color: t.primary.withValues(alpha: .16), size: 520),
            ),
            SafeArea(
              child: wide ? _buildDesktop() : _buildMobile(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPetWindow() {
    final left = todayLeft;
    return Material(
      color: Colors.transparent,
      child: Container(
        color: Colors.transparent,
        alignment: Alignment.center,
        child: DoraPet(
            mood: _mood,
            size: 176,
            bubble: _bubble
                ? (left > 0 ? '今天还剩 $left 条待办' : '今日待办已清空，冲！')
                : '',
            onTap: () => setState(() => _bubble = !_bubble),
            onDoubleTap: _exitPetMode,
        ),
      ),
    );
  }

  Widget _buildDesktop() {
    final list = _visibleNotes;
    return Row(
      children: [
        _buildSidebar(),
        Expanded(
          child: Column(
            children: [
              _buildTopBar(),
              Expanded(
                child: Row(
                  children: [
                    SizedBox(
                      width: 400,
                      child: _tab == 0 ? _buildNoteList(list) : _buildTodoPanel(),
                    ),
                    Expanded(
                      child: _editorOpen
                          ? _buildEditor(compact: false)
                          : _buildWelcome(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMobile() {
    final list = _visibleNotes;
    if (_editorOpen) {
      return Column(children: [
        _buildEditorHeader(),
        Expanded(child: _buildEditor(compact: true)),
      ]);
    }
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          _buildTopBar(mobile: true),
          Expanded(child: _tab == 0 ? _buildNoteList(list) : _buildTodoPanel()),
        ],
      ),
      bottomNavigationBar: _buildBottomNav(),
      floatingActionButton: FloatingActionButton(
        onPressed: _create,
        backgroundColor: widget.theme.primary,
        foregroundColor: widget.theme.bgTop,
        child: const Icon(Icons.add_rounded, size: 28),
      ),
    );
  }

  Widget _buildBottomNav() {
    final t = widget.theme;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: t.surface.withValues(alpha: .96),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: t.border),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .25), blurRadius: 24)],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _navItem(Icons.sticky_note_2_rounded, '手记', 0),
          _navItem(Icons.checklist_rounded, '待办', 1),
          _navItem(Icons.palette_rounded, '主题', 2),
        ],
      ),
    );
  }

  Widget _navItem(IconData icon, String label, int index) {
    final t = widget.theme;
    final active = _tab == index;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        if (index == 2) {
          _showThemePicker();
        } else {
          setState(() => _tab = index);
        }
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: active ? t.primary : t.muted, size: 21),
            const SizedBox(height: 3),
            Text(label, style: TextStyle(fontSize: 10.5, color: active ? t.primary : t.muted)),
          ],
        ),
      ),
    );
  }

  Widget _buildSidebar() {
    final t = widget.theme;
    return Container(
      width: 236,
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
      decoration: BoxDecoration(
        color: t.surface.withValues(alpha: .72),
        border: Border(right: BorderSide(color: t.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [t.primary, t.accent]),
                  borderRadius: BorderRadius.circular(13),
                  boxShadow: [BoxShadow(color: t.primary.withValues(alpha: .45), blurRadius: 18)],
                ),
                child: const Icon(Icons.bolt_rounded, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('极客手记', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: t.text)),
                  Text('MEMO PET · V3', style: TextStyle(fontSize: 9, letterSpacing: 1.5, color: t.muted)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 26),
          _sideButton(Icons.sticky_note_2_rounded, '全部手记', 'all'),
          _sideButton(Icons.favorite_rounded, '我的收藏', 'favorites'),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(height: 1),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 10, bottom: 8),
            child: Text('分类', style: TextStyle(fontSize: 10.5, color: t.muted, letterSpacing: 1.4)),
          ),
          ...categories.skip(1).map((c) => _sideButton(_catIcon(c.icon), c.name, 'cat:${c.id}')),
          const Spacer(),
          _buildSidebarPet(),
          const SizedBox(height: 12),
          _sideAction(Icons.palette_rounded, '主题外观', _showThemePicker),
          if (_isDesktop)
            _sideAction(Icons.desktop_windows_rounded, '桌面桌宠', _enterPetMode),
          const SizedBox(height: 10),
          Text(
            '本地优先 · 数据只属于你',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 10, color: t.muted),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebarPet() {
    final t = widget.theme;
    return GestureDetector(
      onTap: () => _setMood(Mood.love, delay: const Duration(seconds: 2)),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [t.primary.withValues(alpha: .16), t.accent.withValues(alpha: .12)],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: t.border),
        ),
        child: Row(
          children: [
            SizedBox(width: 62, height: 70, child: DoraPet(mood: _mood, size: 62)),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('小哆', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: t.text)),
                  const SizedBox(height: 4),
                  Text(
                    todayLeft > 0 ? '今天还有 $todayLeft 条待办' : '今天待办已清空',
                    style: TextStyle(fontSize: 10.5, color: t.muted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sideButton(IconData icon, String label, String view) {
    final t = widget.theme;
    final active = _view == view;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => setState(() {
          _view = view;
          _tab = 0;
        }),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: active ? t.primary.withValues(alpha: .15) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: active ? Border.all(color: t.primary.withValues(alpha: .4)) : null,
          ),
          child: Row(
            children: [
              Icon(icon, size: 17, color: active ? t.primary : t.muted),
              const SizedBox(width: 11),
              Text(label, style: TextStyle(fontSize: 12.5, color: active ? t.text : t.muted)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sideAction(IconData icon, String label, VoidCallback onTap) {
    final t = widget.theme;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        child: Row(
          children: [
            Icon(icon, size: 17, color: t.muted),
            const SizedBox(width: 11),
            Text(label, style: TextStyle(fontSize: 12.5, color: t.muted)),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar({bool mobile = false}) {
    final t = widget.theme;
    return Padding(
      padding: EdgeInsets.fromLTRB(mobile ? 16 : 28, mobile ? 12 : 22, mobile ? 16 : 28, 14),
      child: Row(
        children: [
          if (mobile) ...[
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [t.primary, t.accent]),
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(Icons.bolt_rounded, color: Colors.white, size: 18),
            ),
            const SizedBox(width: 9),
            Text('极客手记', style: TextStyle(color: t.text, fontSize: 16, fontWeight: FontWeight.w800)),
            const Spacer(),
          ] else ...[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _view == 'favorites' ? '我的收藏' :
                    _view.startsWith('cat:') ? categories.firstWhere(
                        (c) => c.id == _view.substring(4), orElse: () => categories.first).name : '全部手记',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: t.text),
                  ),
                  const SizedBox(height: 3),
                  Text('${_visibleNotes.length} 条手记 · ${todayLeft} 条今日待办',
                      style: TextStyle(fontSize: 11.5, color: t.muted)),
                ],
              ),
            ),
          ],
          if (!mobile)
            SizedBox(
              width: 260,
              child: _searchField(),
            ),
          if (!mobile) const SizedBox(width: 14),
          _roundAction(Icons.palette_rounded, '切换主题', _showThemePicker),
          if (_isDesktop && !mobile) ...[
            const SizedBox(width: 8),
            _roundAction(Icons.desktop_windows_rounded, '桌面桌宠', _enterPetMode),
          ],
          const SizedBox(width: 8),
          _gradientButton(mobile ? const Icon(Icons.add_rounded, size: 18) : null,
              mobile ? null : const Text('新建手记', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
              _create),
        ],
      ),
    );
  }

  Widget _searchField() {
    final t = widget.theme;
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: t.surface.withValues(alpha: .8),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: t.border),
      ),
      child: Row(
        children: [
          Icon(Icons.search_rounded, size: 17, color: t.muted),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _search,
              style: TextStyle(color: t.text, fontSize: 12.5),
              cursorColor: t.primary,
              decoration: InputDecoration(
                hintText: '搜索手记内容…  /',
                hintStyle: TextStyle(color: t.muted, fontSize: 12.5),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _roundAction(IconData icon, String tip, VoidCallback onTap) {
    final t = widget.theme;
    return Tooltip(
      message: tip,
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: t.surface,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: t.border),
          ),
          child: Icon(icon, size: 18, color: t.muted),
        ),
      ),
    );
  }

  Widget _gradientButton(Widget? icon, Widget? label, VoidCallback onTap) {
    final t = widget.theme;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [t.primary, t.accent]),
          borderRadius: BorderRadius.circular(14),
          boxShadow: [BoxShadow(color: t.primary.withValues(alpha: .35), blurRadius: 18, offset: const Offset(0, 6))],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) icon,
            if (icon != null && label != null) const SizedBox(width: 8),
            if (label != null) label,
          ],
        ),
      ),
    );
  }

  Widget _buildNoteList(List<Note> notes) {
    final t = widget.theme;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
          child: Row(
            children: [
              Text('手记列表', style: TextStyle(fontSize: 12, color: t.muted, fontWeight: FontWeight.w600)),
              const Spacer(),
              DropdownButton<String>(
                value: _sort,
                dropdownColor: t.surface,
                underline: const SizedBox(),
                icon: Icon(Icons.expand_more, size: 15, color: t.muted),
                items: const [
                  DropdownMenuItem(value: 'updated', child: Text('最近编辑', style: TextStyle(fontSize: 11))),
                  DropdownMenuItem(value: 'created', child: Text('最近创建', style: TextStyle(fontSize: 11))),
                  DropdownMenuItem(value: 'title', child: Text('标题排序', style: TextStyle(fontSize: 11))),
                ],
                onChanged: (v) => setState(() => _sort = v ?? 'updated'),
              ),
            ],
          ),
        ),
        Expanded(
          child: notes.isEmpty
              ? _emptyState()
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
                  itemCount: notes.length,
                  itemBuilder: (context, i) => _noteCard(notes[i]),
                ),
        ),
      ],
    );
  }

  Widget _emptyState() {
    final t = widget.theme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(width: 130, height: 145, child: DoraPet(mood: Mood.thinking, size: 130)),
          const SizedBox(height: 10),
          Text('这里还空着', style: TextStyle(color: t.text, fontSize: 14, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text('点一下「新建手记」，让小哆陪你记录',
              style: TextStyle(color: t.muted, fontSize: 11.5)),
        ],
      ),
    );
  }

  Widget _noteCard(Note n) {
    final t = widget.theme;
    final pair = noteColors[n.colorIndex % noteColors.length];
    final selected = _current?.id == n.id && _editorOpen;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Color(pair[0]),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: selected ? t.primary : t.border,
          width: selected ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: selected ? t.primary.withValues(alpha: .30) : Colors.black.withValues(alpha: .16),
            blurRadius: selected ? 22 : 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          _openEditor(n);
          _setMood(Mood.thinking, delay: const Duration(milliseconds: 800));
        },
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Color(pair[1]).withValues(alpha: .20),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(categories.firstWhere(
                        (c) => c.id == n.category, orElse: () => categories.first).name,
                        style: TextStyle(fontSize: 9.5, color: Color(pair[1]), fontWeight: FontWeight.w700)),
                  ),
                  const Spacer(),
                  if (n.pinned) Icon(Icons.push_pin_rounded, size: 13, color: t.primary),
                  if (n.favorite) Icon(Icons.favorite_rounded, size: 13, color: Color(pair[1])),
                ],
              ),
              const SizedBox(height: 9),
              Text(n.title.isEmpty ? '无标题手记' : n.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: const Color(0xFFF6F9FF), fontSize: 15, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(n.content.isEmpty ? '开始记录你的想法…' : n.content,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: t.muted, fontSize: 11.5, height: 1.5)),
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(Icons.edit_note_rounded, size: 12, color: t.muted),
                  const SizedBox(width: 4),
                  Text(_timeLabel(n.updatedAt), style: TextStyle(fontSize: 9.5, color: t.muted)),
                  const Spacer(),
                  Text('${n.wordCount} 字', style: TextStyle(fontSize: 9.5, color: t.muted)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWelcome() {
    final t = widget.theme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(width: 190, height: 210, child: DoraPet(mood: _mood, size: 190)),
          const SizedBox(height: 16),
          Text('小哆随时待命', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: t.text)),
          const SizedBox(height: 8),
          Text('选择一条手记开始编辑，或点击左上角新建',
              style: TextStyle(fontSize: 12, color: t.muted)),
          const SizedBox(height: 22),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _chip(Icons.checklist_rounded, '今日待办 $todayLeft', t.primary),
              const SizedBox(width: 10),
              _chip(Icons.palette_rounded, widget.theme.name, t.accent),
            ],
          ),
        ],
      ),
    );
  }

  Widget _chip(IconData icon, String label, Color color) {
    final t = widget.theme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: .35)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 7),
          Text(label, style: TextStyle(fontSize: 11, color: t.text)),
        ],
      ),
    );
  }

  Widget _buildEditorHeader() {
    final t = widget.theme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 16, 6),
      child: Row(
        children: [
          IconButton(
            icon: Icon(Icons.arrow_back_ios_new_rounded, color: t.text, size: 18),
            onPressed: _closeEditor,
          ),
          Text('编辑手记', style: TextStyle(color: t.text, fontSize: 15, fontWeight: FontWeight.w700)),
          const Spacer(),
          _saving
              ? Row(children: [
                  SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2, color: t.accent)),
                  const SizedBox(width: 6),
                  Text('保存中', style: TextStyle(color: t.muted, fontSize: 11)),
                ])
              : Icon(Icons.cloud_done_rounded, size: 17, color: t.primary),
        ],
      ),
    );
  }

  Widget _buildEditor({required bool compact}) {
    final t = widget.theme;
    final n = _current;
    if (n == null) return const SizedBox();
    return Container(
      decoration: BoxDecoration(
        color: t.surface.withValues(alpha: .70),
        border: compact ? null : Border(left: BorderSide(color: t.border)),
      ),
      child: Column(
        children: [
          if (!compact)
            Padding(
              padding: const EdgeInsets.fromLTRB(26, 22, 26, 8),
              child: Row(
                children: [
                  Icon(Icons.edit_note_rounded, size: 17, color: t.primary),
                  const SizedBox(width: 8),
                  Text('正在编辑', style: TextStyle(fontSize: 11.5, color: t.muted)),
                  const Spacer(),
                  _saving
                      ? Row(children: [
                          SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2, color: t.accent)),
                          const SizedBox(width: 6),
                          Text('保存中…', style: TextStyle(fontSize: 11, color: t.accent)),
                        ])
                      : Row(children: [
                          Icon(Icons.check_circle_rounded, size: 14, color: t.primary),
                          const SizedBox(width: 5),
                          Text('已保存', style: TextStyle(fontSize: 11, color: t.primary)),
                        ]),
                  const SizedBox(width: 12),
                  IconButton(
                    icon: Icon(Icons.close_rounded, size: 18, color: t.muted),
                    onPressed: _closeEditor,
                  ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
            child: Row(
              children: [
                _circleAction(Icons.favorite_rounded, n.favorite ? const Color(0xFFFF5C7A) : t.muted,
                    () => _toggleFavorite(n)),
                const SizedBox(width: 6),
                _circleAction(Icons.push_pin_rounded, n.pinned ? t.primary : t.muted,
                    () => _togglePin(n)),
                const SizedBox(width: 6),
                _circleAction(Icons.delete_outline_rounded, const Color(0xFFFF5C7A), () => _delete(n)),
                const Spacer(),
                _circleAction(Icons.select_all_rounded, t.muted, () {
                  _bodyCtl.text = '';
                  _setMood(Mood.thinking);
                }),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 10, 24, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _titleCtl,
                    cursorColor: t.primary,
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: t.text, height: 1.3),
                    decoration: InputDecoration(
                      hintText: '给这条手记起个名字',
                      hintStyle: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: t.muted.withValues(alpha: .5)),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: categories.skip(1).map((c) {
                      final active = n.category == c.id;
                      return ChoiceChip(
                        label: Text(c.name, style: TextStyle(fontSize: 10.5, color: active ? t.bgTop : t.muted)),
                        selected: active,
                        selectedColor: t.primary,
                        backgroundColor: t.surfaceAlt,
                        side: BorderSide(color: active ? t.primary : t.border),
                        onSelected: (_) async {
                          final updated = n.copyWith(category: c.id);
                          await _updateNote(updated);
                          _setMood(Mood.happy, delay: const Duration(seconds: 2));
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: TextField(
                      controller: _bodyCtl,
                      cursorColor: t.primary,
                      maxLines: null,
                      expands: true,
                      textAlignVertical: TextAlignVertical.top,
                      style: TextStyle(fontSize: 14, height: 1.8, color: t.text.withValues(alpha: .9)),
                      decoration: InputDecoration(
                        hintText: '写点什么吧，小哆在看着你…',
                        hintStyle: TextStyle(fontSize: 14, color: t.muted.withValues(alpha: .6)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: t.border)),
              color: t.surfaceAlt.withValues(alpha: .5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('便签配色', style: TextStyle(fontSize: 10.5, color: t.muted)),
                    const Spacer(),
                    Text('${_bodyCtl.text.replaceAll(RegExp(r'\s'), '').length} 字',
                        style: TextStyle(fontSize: 10.5, color: t.muted)),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: List.generate(noteColors.length, (i) {
                    final selected = i == n.colorIndex % noteColors.length;
                    return GestureDetector(
                      onTap: () => _updateNote(n.copyWith(colorIndex: i)),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        margin: const EdgeInsets.only(right: 10),
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: Color(noteColors[i][0]),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: selected ? t.primary : Color(noteColors[i][1]),
                            width: selected ? 3 : 1.5,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _circleAction(IconData icon, Color color, VoidCallback onTap) {
    final t = widget.theme;
    return InkWell(
      borderRadius: BorderRadius.circular(11),
      onTap: onTap,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: t.surfaceAlt,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: t.border),
        ),
        child: Icon(icon, size: 16, color: color),
      ),
    );
  }

  Widget _buildTodoPanel() {
    final t = widget.theme;
    final list = _todos.where((x) => x.date == todayStart).toList()
      ..sort((a, b) => a.done == b.done ? a.createdAt.compareTo(b.createdAt) : (a.done ? 1 : -1));
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
          child: Row(
            children: [
              Icon(Icons.checklist_rounded, size: 16, color: t.primary),
              const SizedBox(width: 8),
              Text('今日待办', style: TextStyle(fontSize: 12, color: t.text, fontWeight: FontWeight.w700)),
              const Spacer(),
              Text('剩余 $todayLeft', style: TextStyle(fontSize: 11, color: t.primary)),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
          child: Container(
            height: 42,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: t.surface,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: t.border),
            ),
            child: Row(
              children: [
                Icon(Icons.add_circle_outline, size: 17, color: t.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _todoCtl,
                    style: TextStyle(color: t.text, fontSize: 12),
                    cursorColor: t.primary,
                    onSubmitted: (_) => _addTodo(),
                    decoration: InputDecoration(
                      hintText: '添加一条今天要完成的事',
                      hintStyle: TextStyle(color: t.muted, fontSize: 12),
                    ),
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.arrow_upward_rounded, size: 16, color: t.primary),
                  onPressed: _addTodo,
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: list.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(width: 120, height: 130, child: DoraPet(mood: Mood.sleep, size: 120)),
                      const SizedBox(height: 8),
                      Text('今天还没有待办', style: TextStyle(fontSize: 12, color: t.muted)),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
                  itemCount: list.length,
                  itemBuilder: (context, i) {
                    final item = list[i];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: t.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: item.done ? t.border : t.primary.withValues(alpha: .28)),
                      ),
                      child: ListTile(
                        dense: true,
                        leading: Transform.scale(
                          scale: .85,
                          child: Checkbox(
                            value: item.done,
                            activeColor: t.primary,
                            side: BorderSide(color: t.muted),
                            onChanged: (_) => _toggleTodo(item),
                          ),
                        ),
                        title: Text(
                          item.title,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: item.done ? t.muted : t.text,
                            decoration: item.done ? TextDecoration.lineThrough : null,
                          ),
                        ),
                        trailing: IconButton(
                          icon: Icon(Icons.close_rounded, size: 15, color: t.muted),
                          onPressed: () => _deleteTodo(item),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  void _showThemePicker() {
    final t = widget.theme;
    showModalBottomSheet(
      context: context,
      backgroundColor: t.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.palette_rounded, size: 19, color: t.primary),
                const SizedBox(width: 9),
                Text('选择主题', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: t.text)),
                const Spacer(),
                Text('一键切换 · 自动保存', style: TextStyle(fontSize: 10.5, color: t.muted)),
              ],
            ),
            const SizedBox(height: 18),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 2.15,
              ),
              itemCount: geekThemes.length,
              itemBuilder: (context, i) {
                final item = geekThemes[i];
                final active = i == widget.themeIndex;
                return GestureDetector(
                  onTap: () {
                    widget.onThemeChanged(i);
                    Navigator.pop(context);
                    _setMood(Mood.love, delay: const Duration(seconds: 2));
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [item.bgTop, item.bgBottom]),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: active ? item.primary : item.border, width: active ? 2 : 1),
                      boxShadow: active
                          ? [BoxShadow(color: item.primary.withValues(alpha: .3), blurRadius: 16)]
                          : null,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: item.primary,
                                shape: BoxShape.circle,
                                boxShadow: [BoxShadow(color: item.primary, blurRadius: 8)],
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(item.subtitle,
                                style: TextStyle(fontSize: 8, color: item.muted, letterSpacing: 1.1)),
                            const Spacer(),
                            if (active) Icon(Icons.check_rounded, size: 15, color: item.primary),
                          ],
                        ),
                        Text(item.name,
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: item.text)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  String _timeLabel(int ms) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    final now = DateTime.now();
    if (d.year == now.year && d.month == now.month && d.day == now.day) {
      return '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    }
    return '${d.month}/${d.day}';
  }
}

IconData _catIcon(IconDataLike icon) {
  switch (icon) {
    case IconDataLike.all:
      return Icons.grid_view_rounded;
    case IconDataLike.star:
      return Icons.auto_awesome_rounded;
    case IconDataLike.work:
      return Icons.work_outline_rounded;
    case IconDataLike.bulb:
      return Icons.tips_and_updates_outlined;
    case IconDataLike.book:
      return Icons.menu_book_rounded;
    case IconDataLike.check:
      return Icons.checklist_rounded;
  }
}

class _Glow extends StatelessWidget {
  final Color color;
  final double size;
  const _Glow({required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [color, Colors.transparent]),
      ),
    );
  }
}
