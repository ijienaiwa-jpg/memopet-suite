import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';

/// 桌宠情绪
enum Mood { idle, happy, thinking, sad, love, sleep }

/// 哆啦风格机器猫：纯自绘，无图片依赖，支持呼吸/眨眼/情绪变化。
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
    return SizedBox(
      width: widget.size,
      height: widget.size * 1.12,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          AnimatedBuilder(
            animation: _ctl,
            builder: (context, _) {
              return CustomPaint(
                painter: _DoraPainter(mood: widget.mood, t: _ctl.value),
                size: Size(widget.size, widget.size * 1.12),
              );
            },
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
}

class _DoraPainter extends CustomPainter {
  final Mood mood;
  final double t;

  _DoraPainter({required this.mood, required this.t});

  static const blue = Color(0xFF129FE0);
  static const white = Color(0xFFFFFFFF);
  static const red = Color(0xFFE5243B);
  static const gold = Color(0xFFFFD23F);
  static const orange = Color(0xFFF49B45);
  static const ink = Color(0xFF4A4A4A);

  Paint get fillBlue => Paint()..color = blue;
  Paint get fillWhite => Paint()..color = white;
  Paint get fillRed => Paint()..color = red;
  Paint get outline => Paint()
    ..color = ink
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.8
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round;

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width / 160, size.height / 180);
    final breathe = 1 + math.sin(t * math.pi * 2) * 0.016;
    final hop = mood == Mood.happy
        ? math.sin(t * math.pi * 6).abs() * 3
        : (mood == Mood.sleep ? 1.0 : 0.0);

    canvas.save();
    canvas.translate(
      (size.width - 160 * s) / 2,
      (size.height - 180 * s) / 2 + hop,
    );
    canvas.scale(s * breathe, s * breathe);

    _drawBody(canvas);
    _drawHead(canvas);
    _drawCollar(canvas);
    _drawMoodExtras(canvas);

    canvas.restore();
  }

  void _drawBody(Canvas canvas) {
    // 尾巴
    canvas.drawCircle(const Offset(42, 150), 8, fillRed);
    canvas.drawCircle(const Offset(42, 150), 8, outline);

    // 左臂（举起）
    final leftArm = Path()
      ..moveTo(52, 128)
      ..lineTo(36, 104)
      ..quadraticBezierTo(30, 96, 36, 92)
      ..quadraticBezierTo(43, 90, 47, 99)
      ..lineTo(60, 122)
      ..close();
    canvas.drawPath(leftArm, fillBlue);
    canvas.drawPath(leftArm, outline);
    canvas.drawCircle(const Offset(33, 96), 12, fillWhite);
    canvas.drawCircle(const Offset(33, 96), 12, outline);

    // 右臂
    final rightArm = Path()
      ..moveTo(110, 127)
      ..lineTo(127, 140)
      ..quadraticBezierTo(135, 145, 130, 153)
      ..quadraticBezierTo(124, 158, 118, 150)
      ..lineTo(104, 139)
      ..close();
    canvas.drawPath(rightArm, fillBlue);
    canvas.drawPath(rightArm, outline);
    canvas.drawCircle(const Offset(132, 150), 11, fillWhite);
    canvas.drawCircle(const Offset(132, 150), 11, outline);

    // 身体
    final body = RRect.fromRectAndRadius(
      const Rect.fromLTWH(48, 122, 64, 43),
      const Radius.circular(16),
    );
    canvas.drawRRect(body, fillBlue);
    canvas.drawRRect(body, outline);

    // 白肚子
    final belly = Rect.fromCenter(
        center: const Offset(80, 143), width: 53, height: 38);
    canvas.drawOval(belly, fillWhite);
    canvas.drawOval(belly, outline);

    // 口袋
    final pocket = Path()
      ..moveTo(62, 145)
      ..quadraticBezierTo(80, 164, 98, 145)
      ..close();
    canvas.drawPath(pocket, Paint()..color = const Color(0xFFEAF6FF));
    canvas.drawPath(pocket, outline);

    // 脚
    canvas.drawOval(
        Rect.fromCenter(center: const Offset(61, 167), width: 36, height: 17),
        fillWhite);
    canvas.drawOval(
        Rect.fromCenter(center: const Offset(61, 167), width: 36, height: 17),
        outline);
    canvas.drawOval(
        Rect.fromCenter(center: const Offset(101, 167), width: 36, height: 17),
        fillWhite);
    canvas.drawOval(
        Rect.fromCenter(center: const Offset(101, 167), width: 36, height: 17),
        outline);
  }

  void _drawHead(Canvas canvas) {
    // 蓝脑袋
    canvas.drawCircle(const Offset(80, 70), 54, fillBlue);
    canvas.drawCircle(const Offset(80, 70), 54, outline);

    // 大白脸
    final face = Rect.fromCenter(
        center: const Offset(80, 81), width: 86, height: 72);
    canvas.drawOval(face, fillWhite);
    canvas.drawOval(face, outline);

    // 眼睛（凸出）
    final blink = t > 0.94 && mood != Mood.sleep;
    if (mood == Mood.sleep || blink) {
      final line = Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round;
      canvas.drawPath(
        Path()
          ..moveTo(48, 50)
          ..quadraticBezierTo(60, 43, 73, 51),
        line,
      );
      canvas.drawPath(
        Path()
          ..moveTo(87, 51)
          ..quadraticBezierTo(100, 43, 112, 50),
        line,
      );
    } else {
      final pupilShift = mood == Mood.thinking ? 3.0 : 0.0;
      for (final dx in [62.0, 98.0]) {
        final eye = Rect.fromCenter(
            center: Offset(dx, 48), width: 27, height: 34);
        canvas.drawOval(eye, fillWhite);
        canvas.drawOval(eye, outline);
        canvas.drawOval(
          Rect.fromCenter(
              center: Offset(dx + 2 + pupilShift, 52), width: 9, height: 14),
          Paint()..color = ink,
        );
        canvas.drawCircle(
            Offset(dx - 1 + pupilShift, 46), 2.2, fillWhite);
      }
    }

    // 红鼻子
    canvas.drawCircle(const Offset(80, 67), 8.5, fillRed);
    canvas.drawCircle(const Offset(80, 67), 8.5, outline);
    canvas.drawCircle(const Offset(77, 64), 2.2, fillWhite);

    // 胡须（每边三根）
    final whisker = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    for (final s in [-1.0, 1.0]) {
      for (var i = 0; i < 3; i++) {
        final y = 70.0 + i * 9;
        canvas.drawLine(
          Offset(80 + s * 31, y),
          Offset(80 + s * 54, y - 8 + i * 6),
          whisker,
        );
      }
    }

    // 笑脸线条：鼻下竖线 + 大弧形嘴
    final mouth = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    if (mood == Mood.sad) {
      canvas.drawPath(
        Path()
          ..moveTo(53, 92)
          ..quadraticBezierTo(80, 78, 107, 92),
        mouth,
      );
    } else {
      canvas.drawLine(const Offset(80, 75), const Offset(80, 101), mouth);
      canvas.drawPath(
        Path()
          ..moveTo(49, 94)
          ..quadraticBezierTo(80, 123, 111, 94),
        mouth,
      );
      if (mood == Mood.happy || mood == Mood.love) {
        final tongue = Path()
          ..moveTo(95, 92)
          ..quadraticBezierTo(112, 88, 110, 105)
          ..quadraticBezierTo(104, 115, 97, 106)
          ..close();
        canvas.drawPath(tongue, Paint()..color = orange);
        canvas.drawPath(tongue, outline);
        canvas.drawLine(const Offset(103, 98), const Offset(101, 106), mouth);
      }
    }
  }

  void _drawCollar(Canvas canvas) {
    final collar = RRect.fromRectAndRadius(
      const Rect.fromLTWH(45, 112, 70, 10),
      const Radius.circular(5),
    );
    canvas.drawRRect(collar, fillRed);
    canvas.drawRRect(collar, outline);

    // 铃铛
    canvas.drawCircle(const Offset(80, 128), 10, Paint()..color = gold);
    canvas.drawCircle(const Offset(80, 128), 10, outline);
    canvas.drawPath(
      Path()
        ..moveTo(73, 126)
        ..quadraticBezierTo(80, 135, 87, 126),
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    canvas.drawCircle(const Offset(80, 133), 1.8, Paint()..color = ink);
    canvas.drawLine(const Offset(75, 121), const Offset(85, 121),
        Paint()..color = ink..strokeWidth = 1.2);
  }

  void _drawMoodExtras(Canvas canvas) {
    if (mood == Mood.love) {
      final heart = Paint()..color = const Color(0xFFFF6B9D);
      canvas.drawCircle(const Offset(128, 42), 6, heart);
      canvas.drawCircle(const Offset(136, 42), 6, heart);
      canvas.drawPath(
        Path()
          ..moveTo(124, 45)
          ..lineTo(140, 45)
          ..lineTo(132, 57)
          ..close(),
        heart,
      );
    }
    if (mood == Mood.sleep) {
      final tp = TextPainter(
        text: TextSpan(
          text: 'Z',
          style: TextStyle(
              color: const Color(0xFF38E1D0),
              fontSize: 20,
              fontWeight: FontWeight.w800),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(112 + math.sin(t * math.pi * 2) * 3, 20));
    }
  }

  @override
  bool shouldRepaint(covariant _DoraPainter old) =>
      old.t != t || old.mood != mood;
}
