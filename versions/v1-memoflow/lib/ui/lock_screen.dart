import 'package:flutter/material.dart';

import '../core/database.dart';
import '../core/theme.dart';

class LockScreen extends StatefulWidget {
  final Widget Function() onUnlocked;
  const LockScreen({super.key, required this.onUnlocked});

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  final _controller = TextEditingController();
  String _error = '';

  Future<void> _unlock() async {
    final settings = await AppDatabase.instance.getSettings();
    if (_controller.text == settings.lockPin) {
      if (mounted) Navigator.of(context).pushReplacement(MaterialPageRoute(
        builder: (_) => widget.onUnlocked(),
      ));
    } else {
      setState(() {
        _error = '密码错误';
        _controller.clear();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isDark
                ? [const Color(0xFF1B1E35), const Color(0xFF111320)]
                : [const Color(0xFFE8ECFF), const Color(0xFFF6F7FB)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 340),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                          colors: [AppTheme.seed, Color(0xFF8E7CFF)]),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Icon(Icons.lock_rounded,
                        color: Colors.white, size: 30),
                  ),
                  const SizedBox(height: 20),
                  Text('MemoFlow',
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 6),
                  Text('请输入 4 位密码解锁',
                      style: TextStyle(
                          fontSize: 13,
                          color: isDark ? Colors.white54 : Colors.black54)),
                  const SizedBox(height: 24),
                  TextField(
                    controller: _controller,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    maxLength: 4,
                    autofocus: true,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 24, letterSpacing: 12),
                    decoration: const InputDecoration(counterText: ''),
                    onSubmitted: (_) => _unlock(),
                  ),
                  if (_error.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(_error,
                        style: const TextStyle(
                            color: Colors.redAccent, fontSize: 12)),
                  ],
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _unlock,
                      child: const Text('解锁'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
