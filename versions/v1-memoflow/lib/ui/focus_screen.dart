import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../core/database.dart';
import '../core/l10n.dart';
import '../core/models.dart';
import '../core/providers.dart';
import '../core/theme.dart';
import 'common.dart';

enum TimerState { idle, running, paused }

class FocusScreen extends ConsumerStatefulWidget {
  const FocusScreen({super.key});

  @override
  ConsumerState<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends ConsumerState<FocusScreen> {
  TimerState _state = TimerState.idle;
  String _mode = 'focus'; // focus/short/long/custom
  int _total = 25 * 60;
  int _remaining = 25 * 60;
  int? _startedAt;
  Timer? _timer;
  final AudioPlayer _player = AudioPlayer();
  String _noise = 'none';

  @override
  void initState() {
    super.initState();
    AppDatabase.instance.getSettings().then((s) {
      if (mounted) setState(() => _noise = s.whiteNoise);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _player.dispose();
    super.dispose();
  }

  void _setMode(String mode) {
    if (_state != TimerState.idle) return;
    final seconds = switch (mode) {
      'short' => 5 * 60,
      'long' => 15 * 60,
      'custom' => 45 * 60,
      _ => 25 * 60,
    };
    setState(() {
      _mode = mode;
      _total = seconds;
      _remaining = seconds;
    });
  }

  void _customDuration() async {
    final ctrl = TextEditingController(text: '${_total ~/ 60}');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('自定义时长'),
        content: TextField(controller: ctrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: '分钟')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false),
              child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true),
              child: const Text('确定')),
        ],
      ),
    );
    if (ok == true) {
      final minutes = int.tryParse(ctrl.text) ?? 25;
      setState(() {
        _mode = 'custom';
        _total = minutes * 60;
        _remaining = _total;
      });
    }
  }

  void _startPause() {
    if (_state == TimerState.running) {
      _timer?.cancel();
      setState(() => _state = TimerState.paused);
      return;
    }
    if (_state == TimerState.idle) {
      _startedAt = DateTime.now().millisecondsSinceEpoch;
    }
    setState(() => _state = TimerState.running);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_remaining <= 1) {
        _finish(completed: true);
        return;
      }
      if (mounted) setState(() => _remaining--);
    });
  }

  Future<void> _finish({required bool completed}) async {
    _timer?.cancel();
    final start = _startedAt ?? DateTime.now().millisecondsSinceEpoch;
    await AppDatabase.instance.saveFocusSession(FocusSession(
      id: const Uuid().v4(),
      startedAt: start,
      durationSec: completed ? _total : _total - _remaining,
      completed: completed,
      mode: _mode,
      label: '',
    ));
    if (mounted) {
      setState(() {
        _state = TimerState.idle;
        _remaining = _total;
        _startedAt = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(completed ? '专注完成，做得好！' : '已结束本次专注'),
      ));
    }
  }

  Future<void> _changeNoise(String value) async {
    setState(() => _noise = value);
    await AppDatabase.instance.setSetting('whiteNoise', value);
    await _player.stop();
    if (value == 'none') return;
    final file = await _ensureNoiseFile(value);
    await _player.setSourceDeviceFile(file.path);
    await _player.setReleaseMode(ReleaseMode.loop);
    await _player.setVolume(0.35);
    await _player.resume();
  }

  Future<File> _ensureNoiseFile(String kind) async {
    final dir = await getApplicationSupportDirectory();
    final noiseDir = Directory(p.join(dir.path, 'MemoFlow', 'noise'))
      ..createSync(recursive: true);
    final file = File(p.join(noiseDir.path, '$kind.wav'));
    if (await file.exists()) return file;
    final random = Random();
    const sampleRate = 16000;
    const seconds = 8;
    final count = sampleRate * seconds;
    final bytes = ByteData(count * 2 + 44);
    void writeStr(int offset, String s) {
      for (var i = 0; i < s.length; i++) {
        bytes.setUint8(offset + i, s.codeUnitAt(i));
      }
    }
    writeStr(0, 'RIFF');
    bytes.setUint32(4, 36 + count * 2, Endian.little);
    writeStr(8, 'WAVE');
    writeStr(12, 'fmt ');
    bytes.setUint32(16, 16, Endian.little);
    bytes.setUint16(20, 1, Endian.little);
    bytes.setUint16(22, 1, Endian.little);
    bytes.setUint32(24, sampleRate, Endian.little);
    bytes.setUint32(28, sampleRate * 2, Endian.little);
    bytes.setUint16(32, 2, Endian.little);
    bytes.setUint16(34, 16, Endian.little);
    writeStr(36, 'data');
    bytes.setUint32(40, count * 2, Endian.little);
    double filter = 0;
    for (var i = 0; i < count; i++) {
      final white = random.nextDouble() * 2 - 1;
      final factor = switch (kind) {
        'rain' => 0.6,
        'ocean' => 0.02,
        'forest' => 0.12,
        _ => 0.3,
      };
      filter = filter * (1 - factor) + white * factor;
      final envelope = 0.7 + 0.3 * sin(i / sampleRate * 2 * pi * (kind == 'ocean' ? 0.12 : 0.5));
      final value = (filter * envelope * 12000).round().clamp(-32768, 32767);
      bytes.setInt16(44 + i * 2, value, Endian.little);
    }
    await file.writeAsBytes(bytes.buffer.asUint8List());
    return file;
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final historyAsync = ref.watch(focusSessionsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final progress = _total == 0 ? 0.0 : 1 - _remaining / _total;
    final mm = (_remaining ~/ 60).toString().padLeft(2, '0');
    final ss = (_remaining % 60).toString().padLeft(2, '0');

    return Scaffold(
      appBar: AppBar(title: Text(l.get('focus'))),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Column(
              children: [
                GlassCard(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Wrap(
                        spacing: 8,
                        children: [
                          ChoiceChip(
                            label: Text(l.get('focusMode')),
                            selected: _mode == 'focus',
                            onSelected: (_) => _setMode('focus')),
                          ChoiceChip(
                            label: Text(l.get('shortBreak')),
                            selected: _mode == 'short',
                            onSelected: (_) => _setMode('short')),
                          ChoiceChip(
                            label: Text(l.get('longBreak')),
                            selected: _mode == 'long',
                            onSelected: (_) => _setMode('long')),
                          ChoiceChip(
                            label: Text(l.get('custom')),
                            selected: _mode == 'custom',
                            onSelected: (_) => _customDuration()),
                        ],
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: 220,
                        height: 220,
                        child: CircularProgressIndicator(
                          value: progress,
                          strokeWidth: 10,
                          backgroundColor:
                              isDark ? Colors.white10 : Colors.black.withOpacity(0.06),
                          color: AppTheme.seed,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text('$mm:$ss',
                          style: Theme.of(context).textTheme.displayLarge?.copyWith(
                              fontFeatures: const [FontFeature.tabularFigures()])),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FilledButton.icon(
                            onPressed: _startPause,
                            icon: Icon(_state == TimerState.running
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded),
                            label: Text(_state == TimerState.running
                                ? l.get('pause')
                                : (_state == TimerState.paused
                                    ? l.get('resume')
                                    : l.get('startFocus'))),
                          ),
                          const SizedBox(width: 10),
                          OutlinedButton.icon(
                            onPressed: _state == TimerState.idle
                                ? null
                                : () => _finish(completed: false),
                            icon: const Icon(Icons.stop_rounded),
                            label: Text(l.get('stop')),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                GlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SectionHeader(title: l.get('whiteNoise'), icon: Icons.graphic_eq_rounded),
                      Wrap(
                        spacing: 8,
                        children: [
                          ['none', 'noiseNone'],
                          ['rain', 'noiseRain'],
                          ['ocean', 'noiseOcean'],
                          ['forest', 'noiseForest'],
                        ]
                            .map((e) => FilterChip(
                                  label: Text(l.get(e[1])),
                                  selected: _noise == e[0],
                                  onSelected: (_) => _changeNoise(e[0]),
                                ))
                            .toList(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                GlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SectionHeader(
                          title: l.get('focusHistory'), icon: Icons.history_rounded),
                      ...historyAsync.when(
                        data: (sessions) => sessions.isEmpty
                            ? [const Padding(
                                padding: EdgeInsets.all(18),
                                child: Center(child: Text('暂无专注记录',
                                    style: TextStyle(fontSize: 12))))]
                            : sessions.take(10).map((s) => ListTile(
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  leading: Icon(
                                      s.completed
                                          ? Icons.check_circle_rounded
                                          : Icons.remove_circle_outline_rounded,
                                      size: 17,
                                      color: s.completed ? Colors.green : Colors.orange),
                                  title: Text(
                                      '${{
                                        'focus': '专注',
                                        'short': '短休息',
                                        'long': '长休息',
                                        'custom': '自定义'
                                      }[s.mode] ?? '专注'} · ${s.durationSec ~/ 60} 分钟',
                                      style: const TextStyle(fontSize: 12)),
                                  trailing: Text(formatDateTime(s.startedAt),
                                      style: const TextStyle(fontSize: 10)),
                                )).toList(),
                        loading: () => [
                          const Padding(
                              padding: EdgeInsets.all(16),
                              child: Center(child: CircularProgressIndicator(strokeWidth: 2)))
                        ],
                        error: (e, _) => [Text('$e')],
                      ),
                    ],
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
