import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';

/// 桌宠情绪
enum Mood { idle, happy, thinking, sad, love, sleep }

/// 使用用户参考图抠图后的哆啦形象，保留原始五官比例，避免自绘穿模。
class DoraPet extends StatefulWidget {
  final Mood mood;
  final double size;
  final VoidCallback? onTap;
  final VoidCallback? onDoubleTap;
  final String bubble;

  const DoraPet({
    super.key,
    this.mood = Mood.idle,
    this.size = 140,
    this.onTap,
    this.onDoubleTap,
    this.bubble = '',
  });

  @override
  State<DoraPet> createState() => _DoraPetState();
}

class _DoraPetState extends State<DoraPet> with SingleTickerProviderStateMixin {
  late final AnimationController _ctl;
  Timer? _tapTimer;

  @override
  void initState() {
    super.initState();
    _ctl = AnimationController(vsync: this, duration: const Duration(seconds: 3))
      ..repeat();
  }

  @override
  void dispose() {
    _tapTimer?.cancel();
    _ctl.dispose();
    super.dispose();
  }

  void _handleTap() {
    _tapTimer?.cancel();
    _tapTimer = Timer(const Duration(milliseconds: 240), () {
      widget.onTap?.call();
    });
  }

  void _handleDoubleTap() {
    _tapTimer?.cancel();
    widget.onDoubleTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final h = widget.size * 838 / 680;
    return SizedBox(
      width: widget.size,
      height: h,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          AnimatedBuilder(
            animation: _ctl,
            builder: (context, _) {
              final breathe = 1 + math.sin(_ctl.value * math.pi * 2) * 0.018;
              final hop = widget.mood == Mood.happy
                  ? math.sin(_ctl.value * math.pi * 6).abs() * 5
                  : 0.0;
              return Transform.translate(
                offset: Offset(0, -hop),
                child: Transform.scale(
                  scale: breathe,
                  child: Image.asset(
                    'assets/dora.png',
                    width: widget.size,
                    height: h,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.high,
                  ),
                ),
              );
            },
          ),
          if (_moodBadge() != null)
            Positioned(
              right: 0,
              top: widget.size * 0.08,
              child: _moodBadge()!,
            ),
          if (widget.bubble.isNotEmpty)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFF101522).withValues(alpha: .92),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0x33FFFFFF)),
                  boxShadow: const [
                    BoxShadow(color: Color(0x66000000), blurRadius: 18)
                  ],
                ),
                child: Text(
                  widget.bubble,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    height: 1.35,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _handleTap,
              onDoubleTap: _handleDoubleTap,
            ),
          ),
        ],
      ),
    );
  }

  Widget? _moodBadge() {
    switch (widget.mood) {
      case Mood.love:
        return const Text('♥', style: TextStyle(fontSize: 22, color: Color(0xFFFF6B9D)));
      case Mood.sleep:
        return const Text('Z', style: TextStyle(fontSize: 22, color: Color(0xFF38E1D0), fontWeight: FontWeight.w800));
      case Mood.thinking:
        return const Text('?', style: TextStyle(fontSize: 22, color: Color(0xFFFFD23F), fontWeight: FontWeight.w800));
      case Mood.sad:
        return const Text('💧', style: TextStyle(fontSize: 18));
      case Mood.happy:
        return const Text('✦', style: TextStyle(fontSize: 22, color: Color(0xFF38E1D0)));
      case Mood.idle:
        return null;
    }
  }
}
