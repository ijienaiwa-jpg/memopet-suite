import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';
import 'package:window_manager/legacy.dart';

import 'core.dart';
import 'pet.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NoteStore.instance.init();
  final desktop = Platform.isWindows || Platform.isMacOS || Platform.isLinux;
  if (desktop) {
    try {
      await windowManager.ensureInitialized();
      const opts = WindowOptions(
        size: Size(1280, 820),
        minimumSize: Size(940, 620),
        center: true,
        titleBarStyle: TitleBarStyle.hidden,
      );
      await windowManager.waitUntilReadyToShow(opts, () async {
        await windowManager.show();
        await windowManager.focus();
      });
    } catch (_) {}
  }
  runApp(const MemoPetApp());
}

class MemoPetApp extends StatelessWidget {
  const MemoPetApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: '绵绵手记',
      theme: _buildTheme(),
      home: const HomePage(),
    );
  }

  ThemeData _buildTheme() {
    const primary = Color(0xFF7286F6);
    final scheme = ColorScheme.fromSeed(
      seedColor: primary,
      primary: primary,
      surface: const Color(0xFFFFFFFF),
      background: const Color(0xFFF7F9FC),
      onSurface: const Color(0xFF2B3350),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: 'PingFang SC',
      scaffoldBackgroundColor: const Color(0xFFF7F9FC),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: InputBorder.none,
        focusedBorder: InputBorder.none,
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _store = NoteStore.instance;
  final _uuid = const Uuid();
  final _search = TextEditingController();
  final _titleCtl = TextEditingController();
  final _bodyCtl = TextEditingController();

  List<Note> _notes = [];
  Note? _current;
  Mood _mood = Mood.idle;
  String _view = 'all'; // all / favorites / 分类id
  String _layout = 'grid';
  String _sort = 'updated';
  bool _editorOpen = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
    _search.addListener(() => setState(() {}));
    _titleCtl.addListener(_onEdit);
    _bodyCtl.addListener(_onEdit);
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  bool _onKey(KeyEvent e) {
    if (e is KeyDownEvent &&
        (e.logicalKey == LogicalKeyboardKey.slash) &&
        !_editorOpen &&
        FocusManager.instance.primaryFocus?.runtimeType.toString() != 'EditableText') {
      // 简化：斜杠聚焦搜索由 UI 按钮承担
    }
    return false;
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    _search.dispose();
    _titleCtl.dispose();
    _bodyCtl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final list = await _store.all();
    setState(() => _notes = list);
  }

  void _setMood(Mood m, {Duration delay = const Duration(seconds: 4)}) {
    setState(() => _mood = m);
    Future.delayed(delay, () {
      if (mounted && _mood == m) setState(() => _mood = Mood.idle);
    });
  }

  bool _editGuard = true;
  void _onEdit() {
    if (!_editGuard || _current == null) return;
    setState(() => _saving = true);
    _setMood(Mood.thinking, delay: const Duration(milliseconds: 900));
    _saveDebounced();
  }

  DateTime? _lastSave;
  void _saveDebounced() {
    final now = DateTime.now();
    if (_lastSave != null && now.difference(_lastSave!).inMilliseconds < 1200) return;
    _lastSave = now;
    Future.delayed(const Duration(milliseconds: 1300), () async {
      if (_current == null || !mounted) return;
      final updated = _current!.copyWith(
        title: _titleCtl.text.trim().isEmpty ? '无标题手记' : _titleCtl.text.trim(),
        content: _bodyCtl.text,
        updatedAt: DateTime.now().millisecondsSinceEpoch,
      );
      await _store.upsert(updated);
      if (mounted) setState(() {
        _current = updated;
        _saving = false;
        final i = _notes.indexWhere((n) => n.id == updated.id);
        if (i >= 0) _notes[i] = updated;
      });
      _setMood(Mood.happy, delay: const Duration(seconds: 2));
    });
  }

  Future<void> _create() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final note = Note(
      id: _uuid.v4(),
      title: '',
      content: '',
      category: _view.startsWith('cat:') ? _view.substring(4) : 'life',
      createdAt: now,
      updatedAt: now,
    );
    await _store.upsert(note);
    setState(() {
      _notes.insert(0, note);
      _openEditor(note, reset: true);
      _view = 'all';
    });
    _setMood(Mood.happy);
  }

  void _openEditor(Note n, {bool reset = false}) {
    _editGuard = false;
    _current = n;
    _titleCtl.text = reset ? '' : (n.title == '无标题手记' ? '' : n.title);
    _bodyCtl.text = n.content;
    _editGuard = true;
    setState(() => _editorOpen = true);
    if (reset) _setMood(Mood.happy, delay: const Duration(seconds: 3));
  }

  void _closeEditor() => setState(() => _editorOpen = false);

  Future<void> _delete(Note n) async {
    await _store.delete(n.id);
    setState(() {
      _notes.removeWhere((x) => x.id == n.id);
      if (_current?.id == n.id) {
        _current = null;
        _editorOpen = false;
      }
    });
    _setMood(Mood.sad);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('手记已删除'),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  Future<void> _toggleFavorite(Note n) async {
    final u = n.copyWith(favorite: !n.favorite, updatedAt: DateTime.now().millisecondsSinceEpoch);
    await _store.upsert(u);
    setState(() {
      final i = _notes.indexWhere((x) => x.id == n.id);
      if (i >= 0) _notes[i] = u;
      if (_current?.id == n.id) _current = u;
    });
    _setMood(u.favorite ? Mood.love : Mood.idle, delay: const Duration(seconds: 2));
  }

  Future<void> _togglePin(Note n) async {
    final u = n.copyWith(pinned: !n.pinned, updatedAt: DateTime.now().millisecondsSinceEpoch);
    await _store.upsert(u);
    setState(() {
      final i = _notes.indexWhere((x) => x.id == n.id);
      if (i >= 0) _notes[i] = u;
      if (_current?.id == n.id) _current = u;
    });
  }

  Future<void> _setColor(Note n, int c) async {
    final u = n.copyWith(colorIndex: c, updatedAt: DateTime.now().millisecondsSinceEpoch);
    await _store.upsert(u);
    setState(() {
      final i = _notes.indexWhere((x) => x.id == n.id);
      if (i >= 0) _notes[i] = u;
      _current = u;
    });
  }

  Future<void> _setCategory(Note n, String cat) async {
    final u = n.copyWith(category: cat, updatedAt: DateTime.now().millisecondsSinceEpoch);
    await _store.upsert(u);
    setState(() {
      final i = _notes.indexWhere((x) => x.id == n.id);
      if (i >= 0) _notes[i] = u;
      _current = u;
    });
  }

  List<Note> get _filtered {
    var list = List<Note>.from(_notes);
    if (_view == 'favorites') {
      list = list.where((n) => n.favorite).toList();
    } else if (_view.startsWith('cat:')) {
      final cat = _view.substring(4);
      list = list.where((n) => n.category == cat).toList();
    }
    final q = _search.text.trim().toLowerCase();
    if (q.isNotEmpty) {
      list = list.where((n) =>
          n.title.toLowerCase().contains(q) || n.content.toLowerCase().contains(q)).toList();
    }
    list.sort((a, b) {
      if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
      switch (_sort) {
        case 'created':
          return b.createdAt.compareTo(a.createdAt);
        case 'title':
          return a.title.compareTo(b.title);
        default:
          return b.updatedAt.compareTo(a.updatedAt);
      }
    });
    return list;
  }

  int _catCount(String id) => _notes.where((n) => n.category == id).length;

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 720;
    return Scaffold(
      body: Stack(
        children: [
          _background(),
          isMobile ? _mobileLayout() : _desktopLayout(),
        ],
      ),
    );
  }

  Widget _background() => Positioned.fill(
        child: Stack(
          children: const [
            _Blob(color: Color(0xFFDDE5FF), top: -160, left: -120, size: 520),
            _Blob(color: Color(0xFFFFE1EC), bottom: -140, leftPct: .3, size: 420),
            _Blob(color: Color(0xFFDDF5EC), topPct: .1, right: -140, size: 460),
          ],
        ),
      );

  Widget _desktopLayout() => Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(width: 296, child: _sidebar()),
          Expanded(child: _mainArea()),
          AnimatedContainer(
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOutCubic,
            width: 420,
            child: _editorPanel(),
          ),
        ],
      );

  Widget _mobileLayout() => Column(
        children: [
          Expanded(child: _mainArea(mobile: true)),
          _mobileNav(),
        ],
      );

  // ---------- 侧边栏 ----------
  Widget _sidebar() => Container(
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(.72),
          border: Border(right: BorderSide(color: const Color(0xFFECEFF7))),
        ),
        padding: const EdgeInsets.fromLTRB(20, 26, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _brand(),
            const SizedBox(height: 20),
            _petCard(),
            const SizedBox(height: 22),
            _navItem(Icons.notes_rounded, '全部手记', 'all', _notes.length),
            _navItem(Icons.favorite_rounded, '我的收藏', 'favorites',
                _notes.where((n) => n.favorite).length),
            const Padding(
              padding: EdgeInsets.fromLTRB(12, 24, 12, 10),
              child: Text('分类标签',
                  style: TextStyle(fontSize: 11, letterSpacing: 1.6,
                      color: Color(0xFF98A0BC), fontWeight: FontWeight.bold)),
            ),
            ...categories.map((c) => _catItem(c)),
            const Spacer(),
            _stats(),
          ],
        ),
      );

  Widget _brand() => Row(
        children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: const LinearGradient(colors: [Color(0xFFEEF1FF), Color(0xFFFCEFF4)]),
            ),
            child: Center(
              child: Container(
                width: 26, height: 24,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(9),
                  gradient: const LinearGradient(colors: [Color(0xFF8FA2FF), Color(0xFF6E86F6)]),
                ),
                child: const Icon(Icons.menu_rounded, color: Colors.white, size: 16),
              ),
            ),
          ),
          const SizedBox(width: 11),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('绵绵手记', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              Text('MELLOW NOTES', style: TextStyle(fontSize: 10, color: Color(0xFF98A0BC), letterSpacing: 1.4)),
            ],
          ),
        ],
      );

  Widget _petCard() => GestureDetector(
        onTap: () => _setMood(Mood.happy, delay: const Duration(seconds: 2)),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(
              begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [Color(0xFFFFF6F0), Color(0xFFF3EDFF)],
            ),
            boxShadow: [BoxShadow(color: const Color(0x1A5D6AA8), blurRadius: 22, offset: const Offset(0, 10))],
          ),
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: Container(
                  key: ValueKey(_mood),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: const [BoxShadow(color: Color(0x0D5D6AA8), blurRadius: 10)],
                  ),
                  child: Text(
                    _mood.bubble,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12.5, color: Color(0xFF59617E)),
                  ),
                ),
              ),
              MascotPet(mood: _mood, size: 150),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(width: 7, height: 7,
                      decoration: const BoxDecoration(color: Color(0xFF57C7A3), shape: BoxShape.circle)),
                  const SizedBox(width: 6),
                  const Text('团团', style: TextStyle(fontSize: 12, color: Color(0xFF59617E))),
                  const SizedBox(width: 6),
                  Text(_mood.label,
                      style: const TextStyle(fontSize: 11.5, color: Color(0xFF98A0BC))),
                ],
              ),
            ],
          ),
        ),
      );

  Widget _navItem(IconData icon, String label, String id, int count) {
    final active = _view == id;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: active ? const Color(0xFFECEEFF) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: ListTile(
          dense: true,
          leading: Icon(icon,
              color: active ? const Color(0xFF5B71EC) : const Color(0xFF59617E), size: 20),
          title: Text(label,
              style: TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w600,
                  color: active ? const Color(0xFF5B71EC) : const Color(0xFF59617E))),
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: active ? Colors.white : const Color(0xFFF7F8FC),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text('$count',
                style: const TextStyle(fontSize: 11, color: Color(0xFF98A0BC))),
          ),
          onTap: () => setState(() => _view = id),
        ),
      ),
    );
  }

  Widget _catItem(CategoryDef c) {
    final id = 'cat:${c.id}';
    final active = _view == id;
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => setState(() => _view = id),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
          decoration: BoxDecoration(
            color: active ? Colors.white.withOpacity(.9) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Container(width: 10, height: 10,
                  decoration: BoxDecoration(color: Color(c.color), borderRadius: BorderRadius.circular(4))),
              const SizedBox(width: 10),
              Text(c.emoji, style: const TextStyle(fontSize: 13)),
              const SizedBox(width: 6),
              Expanded(child: Text(c.name,
                  style: TextStyle(fontSize: 13.5,
                      fontWeight: active ? FontWeight.bold : FontWeight.normal,
                      color: const Color(0xFF59617E)))),
              Text('${_catCount(c.id)}',
                  style: const TextStyle(fontSize: 11, color: Color(0xFF98A0BC))),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stats() => Container(
        padding: const EdgeInsets.only(top: 22),
        decoration: const BoxDecoration(border: Border(top: BorderSide(color: Color(0xFFECEFF7)))),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _stat('${_notes.length}', '篇手记'),
            _stat('${_notes.fold(0, (s, n) => s + n.wordCount)}', '个字'),
            _stat('${_notes.isEmpty ? 0 : _notes.map((n) => n.createdAt).reduce((a, b) => a < b ? a : b) == 0 ? 0 : 1}', '天记录'),
          ],
        ),
      );
  Widget _stat(String v, String l) => Column(
        children: [
          Text(v, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
          Text(l, style: const TextStyle(fontSize: 10.5, color: Color(0xFF98A0BC))),
        ],
      );

  // ---------- 主区域 ----------
  Widget _mainArea({bool mobile = false}) => Padding(
        padding: EdgeInsets.fromLTRB(mobile ? 16 : 34, mobile ? 14 : 30, mobile ? 16 : 34, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!mobile) _desktopHeader() else _mobileHeader(),
            const SizedBox(height: 20),
            _filterBar(),
            Expanded(child: _notesArea()),
          ],
        ),
      );

  Widget _desktopHeader() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _greeting(),
          const SizedBox(height: 18),
          Row(
            children: [
              _searchBox(),
              const SizedBox(width: 10),
              _viewSwitch(),
              const SizedBox(width: 10),
              _newButton(),
            ],
          ),
        ],
      );

  Widget _mobileHeader() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => _setMood(Mood.happy, delay: const Duration(seconds: 2)),
                child: Container(
                  width: 38, height: 38,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    gradient: const LinearGradient(colors: [Color(0xFFFFF0E6), Color(0xFFF1E9FF)]),
                  ),
                  child: const Center(child: Text('🐱', style: TextStyle(fontSize: 20))),
                ),
              ),
              const SizedBox(width: 10),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('绵绵手记', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                  Text('Hi，团团陪你记录', style: TextStyle(fontSize: 10.5, color: Color(0xFF98A0BC))),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(children: [_searchBox(), const SizedBox(width: 9), _newButton(compact: true)]),
        ],
      );

  Widget _greeting() {
    final h = DateTime.now().hour;
    final emoji = h < 11 ? '☀️' : (h < 18 ? '🌤️' : '🌙');
    final text = h < 11 ? '早上好呀' : (h < 18 ? '下午好呀' : '晚上好呀');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$text $emoji',
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
        const Padding(
          padding: EdgeInsets.only(top: 4),
          child: Text('把今天的小确幸记下来吧',
              style: TextStyle(fontSize: 13.5, color: Color(0xFF98A0BC))),
        ),
      ],
    );
  }

  Widget _searchBox() => Expanded(
        child: Container(
          height: 44,
          constraints: const BoxConstraints(maxWidth: 360),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFECEFF7), width: 1.5),
          ),
          child: Row(
            children: [
              const Icon(Icons.search, size: 18, color: Color(0xFF98A0BC)),
              const SizedBox(width: 9),
              Expanded(child: TextField(
                controller: _search,
                decoration: const InputDecoration(
                  hintText: '搜索手记…',
                  hintStyle: TextStyle(fontSize: 13.5, color: Color(0xFF98A0BC)),
                ),
                style: const TextStyle(fontSize: 13.5),
              )),
            ],
          ),
        ),
      );

  Widget _viewSwitch() => Container(
        height: 44,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFECEFF7), width: 1.5),
        ),
        child: Row(
          children: [
            _vsBtn(Icons.grid_view_rounded, 'grid'),
            _vsBtn(Icons.format_list_bulleted_rounded, 'list'),
          ],
        ),
      );
  Widget _vsBtn(IconData icon, String id) => InkWell(
        onTap: () => setState(() => _layout = id),
        child: Container(
          width: 36, height: 36,
          decoration: BoxDecoration(
            color: _layout == id ? const Color(0xFFECEEFF) : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icon, size: 17,
              color: _layout == id ? const Color(0xFF5B71EC) : const Color(0xFF98A0BC)),
        ),
      );

  Widget _newButton({bool compact = false}) => Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: const LinearGradient(colors: [Color(0xFF8B9CF8), Color(0xFF6E84F2)]),
          boxShadow: [BoxShadow(color: const Color(0x596E84F2), blurRadius: 18, offset: const Offset(0, 8))],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: _create,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: compact ? 14 : 22, vertical: 0),
              child: SizedBox(
                height: 46,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.add_rounded, color: Colors.white, size: 20),
                    if (!compact) const SizedBox(width: 8),
                    if (!compact) const Text('新建手记',
                        style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

  Widget _filterBar() => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 34,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    _chip('全部', 'all'),
                    _chip('❤️ 收藏', 'favorites'),
                    ...categories.map((c) => _chip('${c.emoji} ${c.name}', 'cat:${c.id}')),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
  Widget _chip(String label, String id) {
    final active = _view == id;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () => setState(() => _view = id),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 15),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? const Color(0xFF7286F6) : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
                color: active ? Colors.transparent : const Color(0xFFECEFF7), width: 1.5),
          ),
          child: Text(label,
              style: TextStyle(
                  fontSize: 12.5, fontWeight: FontWeight.w600,
                  color: active ? Colors.white : const Color(0xFF59617E))),
        ),
      ),
    );
  }

  Widget _notesArea() {
    final list = _filtered;
    if (list.isEmpty) return _empty();
    return GridView.builder(
      gridDelegate: _layout == 'grid'
          ? const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 260, mainAxisSpacing: 16, crossAxisSpacing: 16, childAspectRatio: 1.45)
          : const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 1, mainAxisSpacing: 11, childAspectRatio: 5.2),
      itemCount: list.length,
      itemBuilder: (context, i) => _noteCard(list[i], i),
    );
  }

  Widget _empty() => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🌱', style: TextStyle(fontSize: 56)),
            const SizedBox(height: 14),
            Text(_search.text.isNotEmpty ? '没有找到相关手记' : '还没有手记哦',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text(_search.text.isNotEmpty ? '换个关键词试试吧~' : '写下第一篇，团团会陪着你~',
                style: const TextStyle(fontSize: 13, color: Color(0xFF98A0BC))),
            if (_search.text.isEmpty) ...[
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: _create,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFECEEFF),
                  foregroundColor: const Color(0xFF5B71EC),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                  elevation: 0,
                ),
                child: const Text('写下第一篇', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ],
        ),
      );

  Widget _noteCard(Note n, int i) {
    final bg = Color(noteColors[n.colorIndex % noteColors.length][0]);
    final accent = Color(noteColors[n.colorIndex % noteColors.length][1]);
    final cat = categories.firstWhere((c) => c.id == n.category, orElse: () => categories[0]);
    final selected = _current?.id == n.id && _editorOpen;
    final isList = _layout == 'list';
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 380 + (i % 8) * 30),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, (1 - t) * 14), child: child),
      ),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(18),
          border: selected ? Border.all(color: const Color(0xFF7286F6), width: 2.5) : null,
          boxShadow: [BoxShadow(color: const Color(0x125D6AA8), blurRadius: 12, offset: const Offset(0, 5))],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Positioned(left: 0, top: 0, bottom: 0,
                child: Container(width: 4, color: accent.withOpacity(.8))),
            InkWell(
              onTap: () => _openEditor(n),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 14, 14),
                child: isList
                    ? _noteCardList(n, cat)
                    : _noteCardGrid(n, cat),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _noteCardGrid(Note n, CategoryDef cat) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(.7),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text('${cat.emoji} ${cat.name}',
                    style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700,
                        color: Color(0xFF59617E))),
              ),
              const Spacer(),
              if (n.pinned) const Icon(Icons.push_pin, size: 14, color: Color(0xFF5B71EC)),
              if (n.favorite) const Icon(Icons.favorite, size: 14, color: Color(0xFFFF90AC)),
            ],
          ),
          const SizedBox(height: 10),
          Text(n.title.isEmpty ? '无标题手记' : n.title,
              maxLines: 2, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, height: 1.4)),
          const SizedBox(height: 6),
          Text(n.content.isEmpty ? '点开写点什么吧…' : n.content,
              maxLines: isGridClamp(n) ? 3 : 2, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12.5, color: Color(0xFF59617E), height: 1.6)),
          const Spacer(),
          Row(
            children: [
              Icon(Icons.edit_note_rounded, size: 13, color: const Color(0xFF98A0BC)),
              const SizedBox(width: 4),
              Text('${n.wordCount} 字',
                  style: const TextStyle(fontSize: 11, color: Color(0xFF98A0BC))),
              const Spacer(),
              Text(_timeAgo(n.updatedAt),
                  style: const TextStyle(fontSize: 11, color: Color(0xFF98A0BC))),
            ],
          ),
        ],
      );
  bool isGridClamp(Note n) => n.content.length > 40;

  Widget _noteCardList(Note n, CategoryDef cat) => Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(n.title.isEmpty ? '无标题手记' : n.title,
                maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(width: 16),
          Expanded(
            flex: 4,
            child: Text(n.content.isEmpty ? '点开写点什么吧…' : n.content,
                maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12.5, color: Color(0xFF59617E))),
          ),
          const SizedBox(width: 16),
          Row(
            children: [
              if (n.favorite) const Icon(Icons.favorite, size: 14, color: Color(0xFFFF90AC)),
              if (n.pinned) const Padding(
                padding: EdgeInsets.only(left: 6),
                child: Icon(Icons.push_pin, size: 14, color: Color(0xFF5B71EC)),
              ),
              const SizedBox(width: 8),
              Text('${n.wordCount} 字 · ${_timeAgo(n.updatedAt)}',
                  style: const TextStyle(fontSize: 11, color: Color(0xFF98A0BC))),
            ],
          ),
        ],
      );

  String _timeAgo(int ms) {
    if (ms == 0) return '刚刚';
    final diff = DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(ms));
    if (diff.inMinutes < 1) return '刚刚';
    if (diff.inMinutes < 60) return '${diff.inMinutes}分钟前';
    if (diff.inHours < 24) return '${diff.inHours}小时前';
    if (diff.inDays < 7) return '${diff.inDays}天前';
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    return '${d.month}/${d.day}';
  }

  // ---------- 编辑区 ----------
  Widget _editorPanel() {
    final cur = _current;
    if (cur == null) {
      return Container(
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(.78),
          border: const Border(left: BorderSide(color: Color(0xFFECEFF7))),
        ),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(30),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 92, height: 92,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(26),
                    gradient: const LinearGradient(colors: [Color(0xFFEEF1FF), Color(0xFFFCEFF4)]),
                  ),
                  child: const Center(child: Text('✏️', style: TextStyle(fontSize: 40))),
                ),
                const SizedBox(height: 20),
                const Text('选一篇手记开始编辑',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                const Text('或点击「新建手记」记录灵感',
                    style: TextStyle(fontSize: 12.5, color: Color(0xFF98A0BC))),
                const SizedBox(height: 22),
                ElevatedButton(
                  onPressed: _create,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFECEEFF),
                    foregroundColor: const Color(0xFF5B71EC),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                    elevation: 0,
                  ),
                  child: const Text('＋ 新建手记', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(.82),
        border: const Border(left: BorderSide(color: Color(0xFFECEFF7))),
      ),
      child: _editorContent(cur),
    );
  }

  Widget _editorContent(Note n) {
    final cat = categories.firstWhere((c) => c.id == n.category, orElse: () => categories[0]);
    final created = n.createdAt == 0
        ? '刚刚创建'
        : '创建于 ${DateTime.fromMillisecondsSinceEpoch(n.createdAt).month}月${DateTime.fromMillisecondsSinceEpoch(n.createdAt).day}日';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(26, 22, 22, 0),
          child: Row(
            children: [
              _saving
                  ? const Row(children: [
                      SizedBox(width: 7, height: 7,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFF4B740))),
                      SizedBox(width: 6),
                      Text('保存中…', style: TextStyle(fontSize: 12, color: Color(0xFFF4B740), fontWeight: FontWeight.w600)),
                    ])
                  : const Row(children: [
                      Icon(Icons.check_circle, size: 14, color: Color(0xFF57C7A3)),
                      SizedBox(width: 5),
                      Text('已保存', style: TextStyle(fontSize: 12, color: Color(0xFF57C7A3), fontWeight: FontWeight.w600)),
                    ]),
              const Spacer(),
              IconButton(
                tooltip: '收藏',
                icon: Icon(Icons.favorite,
                    size: 19,
                    color: n.favorite ? const Color(0xFFFF90AC) : const Color(0xFF98A0BC)),
                onPressed: () => _toggleFavorite(n),
              ),
              IconButton(
                tooltip: '置顶',
                icon: Icon(Icons.push_pin,
                    size: 19,
                    color: n.pinned ? const Color(0xFF5B71EC) : const Color(0xFF98A0BC)),
                onPressed: () => _togglePin(n),
              ),
              IconButton(
                tooltip: '删除',
                icon: const Icon(Icons.delete_outline, size: 19, color: Color(0xFF98A0BC)),
                onPressed: () => _delete(n),
              ),
              if (MediaQuery.of(context).size.width < 980)
                IconButton(
                  tooltip: '关闭',
                  icon: const Icon(Icons.close, size: 19, color: Color(0xFF98A0BC)),
                  onPressed: _closeEditor,
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(26, 16, 26, 0),
          child: TextField(
            controller: _titleCtl,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            decoration: const InputDecoration(
              hintText: '给手记起个标题…',
              hintStyle: TextStyle(color: Color(0xFFC4CBDE), fontSize: 22, fontWeight: FontWeight.w800),
            ),
            maxLines: 2,
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(26, 8, 26, 18),
          child: Text('$created · ${cat.emoji} ${cat.name}',
              style: const TextStyle(fontSize: 11.5, color: Color(0xFF98A0BC))),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 26),
            child: TextField(
              controller: _bodyCtl,
              maxLines: null,
              expands: true,
              textAlignVertical: TextAlignVertical.top,
              style: const TextStyle(fontSize: 14, height: 1.85, color: Color(0xFF59617E)),
              decoration: const InputDecoration(
                hintText: '在这里写下你的想法…\n\n团团会静静陪着你 ✨',
                hintStyle: TextStyle(color: Color(0xFFBFC6DA), fontSize: 14, height: 1.85),
              ),
            ),
          ),
        ),
        _editorToolbar(n),
      ],
    );
  }

  Widget _editorToolbar(Note n) => Container(
        padding: const EdgeInsets.fromLTRB(26, 14, 26, 20),
        decoration: const BoxDecoration(border: Border(top: BorderSide(color: Color(0xFFECEFF7)))),
        child: Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 26,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: noteColors.length,
                  itemBuilder: (context, i) {
                    final selected = i == n.colorIndex % noteColors.length;
                    return GestureDetector(
                      onTap: () => _setColor(n, i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.only(right: 9),
                        width: 22, height: 22,
                        decoration: BoxDecoration(
                          color: Color(noteColors[i][0]),
                          shape: BoxShape.circle,
                          border: Border.all(color: Color(noteColors[i][1]), width: 2),
                          boxShadow: selected
                              ? [BoxShadow(color: const Color(0xFF7286F6), blurRadius: 0, spreadRadius: 2)]
                              : null,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(width: 10),
            PopupMenuButton<String>(
              onSelected: (v) => _setCategory(n, v),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              itemBuilder: (_) => categories
                  .map((c) => PopupMenuItem(value: c.id, child: Text('${c.emoji}  ${c.name}')))
                  .toList(),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFF7F8FC),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(categories.firstWhere((c) => c.id == n.category,
                        orElse: () => categories[0]).name,
                        style: const TextStyle(fontSize: 11.5, color: Color(0xFF59617E))),
                    const Icon(Icons.arrow_drop_down, size: 16, color: Color(0xFF98A0BC)),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text('${_bodyCtl.text.replaceAll(RegExp(r'\s'), '').length} 字',
                style: const TextStyle(fontSize: 11.5, color: Color(0xFF98A0BC))),
          ],
        ),
      );

  // ---------- 移动端底部导航 ----------
  Widget _mobileNav() => Container(
        height: 68 + MediaQuery.of(context).padding.bottom,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(.92),
          border: const Border(top: BorderSide(color: Color(0xFFECEFF7))),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _navBtn(Icons.notes_rounded, '手记', 'all'),
            _navBtn(Icons.favorite_border_rounded, '收藏', 'favorites'),
            GestureDetector(
              onTap: _create,
              child: Container(
                width: 52, height: 52,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: const LinearGradient(colors: [Color(0xFF8B9CF8), Color(0xFF6E84F2)]),
                  boxShadow: [BoxShadow(color: const Color(0x596E84F2), blurRadius: 16, offset: const Offset(0, 6))],
                ),
                child: const Icon(Icons.add_rounded, color: Colors.white, size: 26),
              ),
            ),
            _navBtn(Icons.grid_view_rounded, '分类', 'cat:life'),
            GestureDetector(
              onTap: () => _setMood(Mood.happy, delay: const Duration(seconds: 2)),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('🐱', style: TextStyle(fontSize: 21)),
                  Text('团团', style: TextStyle(
                      fontSize: 10,
                      color: _mood == Mood.idle ? const Color(0xFF98A0BC) : const Color(0xFF5B71EC))),
                ],
              ),
            ),
          ],
        ),
      );
  Widget _navBtn(IconData icon, String label, String id) {
    final active = _view == id;
    return GestureDetector(
      onTap: () => setState(() => _view = id),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 21,
              color: active ? const Color(0xFF5B71EC) : const Color(0xFF98A0BC)),
          const SizedBox(height: 3),
          Text(label, style: TextStyle(
              fontSize: 10,
              color: active ? const Color(0xFF5B71EC) : const Color(0xFF98A0BC))),
        ],
      ),
    );
  }
}

class _Blob extends StatelessWidget {
  final Color color;
  final double? top, bottom, left, right, size, leftPct, topPct;
  const _Blob({
    required this.color, this.top, this.bottom, this.left, this.right,
    this.size = 400, this.leftPct, this.topPct,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: top,
      bottom: bottom,
      left: left ?? (leftPct != null ? MediaQuery.of(context).size.width * leftPct! : null),
      right: right,
      child: Container(
        width: size, height: size,
        decoration: BoxDecoration(color: color.withOpacity(.35), shape: BoxShape.circle),
      ),
    );
  }
}
