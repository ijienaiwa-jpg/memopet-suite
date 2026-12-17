import 'package:flutter/material.dart';

/// 桌宠心情
enum Mood { idle, happy, thinking, sad, love, sleep }

extension MoodText on Mood {
  String get label => switch (this) {
        Mood.idle => '心情很好',
        Mood.happy => '好开心呀',
        Mood.thinking => '认真想想',
        Mood.sad => '有点难过',
        Mood.love => '好喜欢！',
        Mood.sleep => '困啦…',
      };
  String get bubble => switch (this) {
        Mood.idle => '今天也要开开心心呀~',
        Mood.happy => '记好啦！你真棒 ✨',
        Mood.thinking => '嗯…认真写哦，我在看~',
        Mood.sad => '呜…删掉了吗，没关系~',
        Mood.love => '这条我好喜欢！💕',
        Mood.sleep => '夜深了，早点休息哦 zZ',
      };
}

/// 桌宠团团：一只奶油色的小猫，表情随备忘录操作变化。
class MascotPet extends StatefulWidget {
  final Mood mood;
  final double size;
  final VoidCallback? onTap;
  const MascotPet({
    super.key,
    required this.mood,
    this.size = 150,
    this.onTap,
  });

  @override
  State<MascotPet> createState() => _MascotPetState();
}

class _MascotPetState extends State<MascotPet>
    with TickerProviderStateMixin {
  late final AnimationController _breathe;
  late final AnimationController _blink;

  @override
  void initState() {
    super.initState();
    _breathe = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2600))
      ..repeat(reverse: true);
    _blink = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 180));
    _scheduleBlink();
  }

  void _scheduleBlink() async {
    while (mounted) {
      await Future.delayed(
          Duration(milliseconds: 2600 + (DateTime.now().millisecond % 2200)));
      if (!mounted) break;
      await _blink.forward();
      await _blink.reverse();
    }
  }

  @override
  void didUpdateWidget(covariant MascotPet old) {
    super.didUpdateWidget(old);
    if (widget.mood == Mood.happy || widget.mood == Mood.love) {
      _breathe.duration = const Duration(milliseconds: 420);
    } else {
      _breathe.duration = const Duration(milliseconds: 2600);
    }
  }

  @override
  void dispose() {
    _breathe.dispose();
    _blink.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: Listenable.merge([_breathe, _blink]),
        builder: (context, _) {
          final bob = widget.mood == Mood.happy || widget.mood == Mood.love
              ? -(_breathe.value) * 14
              : -_breathe.value * 5;
          final tilt = widget.mood == Mood.thinking
              ? -0.12
              : (widget.mood == Mood.sad ? 0.08 : 0.0);
          return Transform.translate(
            offset: Offset(0, bob),
            child: Transform.rotate(
              angle: tilt,
              child: SizedBox(
                width: widget.size,
                height: widget.size * 0.92,
                child: CustomPaint(
                  painter: _CatPainter(mood: widget.mood, blink: _blink.value),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CatPainter extends CustomPainter {
  final Mood mood;
  final double blink;
  _CatPainter({required this.mood, required this.blink});

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 170;
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(s);

    final cream = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFFFFDF9), Color(0xFFFBE9D8)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: 80));
    final line = Paint()
      ..color = const Color(0xFF4A4358)
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    // 阴影
    canvas.drawOval(Rect.fromCenter(center: const Offset(0, 70), width: 104, height: 18), Paint()..color = const Color(0x1AB9A6C8));

    // 尾巴
    final tail = Paint()
      ..color = const Color(0xFFF6D9C4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 13
      ..strokeCap = StrokeCap.round;
    final tailPath = Path()
      ..moveTo(52, 36)
      ..cubicTo(80, 34, 84, 6, 68, -2)
      ..cubicTo(60, -6, 52, 0, 56, 8);
    canvas.drawPath(tailPath, tail);

    // 身体
    canvas.drawOval(Rect.fromCenter(center: const Offset(0, 22), width: 138, height: 122), cream);

    // 耳朵
    final earL = Path()
      ..moveTo(-48, -40)
      ..cubicTo(-50, -68, -38, -78, -18, -56)
      ..close();
    final earR = Path()
      ..moveTo(48, -40)
      ..cubicTo(50, -68, 38, -78, 18, -56)
      ..close();
    canvas.drawPath(earL, cream);
    canvas.drawPath(earR, cream);
    canvas.drawPath(earL, Paint()..color = const Color(0xFFFFE3E9));
    canvas.drawPath(earR, Paint()..color = const Color(0xFFFFE3E9));
    canvas.drawPath(
      earL,
      Paint()
        ..color = const Color(0xFFFFC9D6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0,
    );

    // 前爪
    canvas.drawOval(Rect.fromCenter(center: const Offset(-26, 74), width: 38, height: 22), Paint()..color = const Color(0xFFFFF8EE));
    canvas.drawOval(Rect.fromCenter(center: const Offset(26, 74), width: 38, height: 22), Paint()..color = const Color(0xFFFFF8EE));

    // 腮红
    final blush = Paint()..color = const Color(0x8CFFB9C6);
    canvas.drawOval(Rect.fromCenter(center: const Offset(-36, 16), width: 26, height: 16), blush);
    canvas.drawOval(Rect.fromCenter(center: const Offset(36, 16), width: 26, height: 16), blush);

    // 眼睛
    _drawEyes(canvas, line);

    // 鼻子
    final nose = Paint()..color = const Color(0xFFF09AAE);
    final np = Path()
      ..moveTo(-4, 12)
      ..lineTo(4, 12)
      ..lineTo(0, 17)
      ..close();
    canvas.drawPath(np, nose);

    // 嘴巴
    _drawMouth(canvas, line, Paint()..color = const Color(0xFFF08398));

    // 装饰
    _drawDecor(canvas);

    canvas.restore();
  }

  void _drawEyes(Canvas c, Paint line) {
    final eyeFill = Paint()..color = const Color(0xFF4A4358);
    final shine = Paint()..color = Colors.white;
    double lx = -24, rx = 24, ey = 2;

    switch (mood) {
      case Mood.happy:
        // ^ ^
        c.drawPath(
          Path()..moveTo(lx - 10, ey + 4)..quadraticBezierTo(lx, ey - 10, lx + 10, ey + 4),
          line..strokeWidth = 5,
        );
        c.drawPath(
          Path()..moveTo(rx - 10, ey + 4)..quadraticBezierTo(rx, ey - 10, rx + 10, ey + 4),
          line..strokeWidth = 5,
        );
        break;
      case Mood.love:
        _heart(c, Offset(lx, ey), 11, const Color(0xFFFF6E96));
        _heart(c, Offset(rx, ey), 11, const Color(0xFFFF6E96));
        break;
      case Mood.thinking:
        c.drawOval(Rect.fromCenter(center: Offset(lx, ey), width: 16, height: 20), eyeFill);
        c.drawCircle(Offset(lx + 3, ey - 4), 2.6, shine);
        c.drawPath(
          Path()..moveTo(rx - 10, ey + 2)..quadraticBezierTo(rx, ey - 6, rx + 10, ey + 2),
          line..strokeWidth = 4.5,
        );
        break;
      case Mood.sad:
        c.drawPath(
          Path()..moveTo(lx - 10, ey - 4)..quadraticBezierTo(lx, ey + 6, lx + 10, ey - 4),
          line..strokeWidth = 4.5,
        );
        c.drawPath(
          Path()..moveTo(rx - 10, ey - 4)..quadraticBezierTo(rx, ey + 6, rx + 10, ey - 4),
          line..strokeWidth = 4.5,
        );
        // 泪滴
        c.drawPath(
          Path()
            ..moveTo(rx + 2, ey + 8)
            ..cubicTo(rx + 8, ey + 18, rx - 2, ey + 20, rx + 2, ey + 8)
            ..close(),
          Paint()..color = const Color(0xFF8FD3F4),
        );
        break;
      case Mood.sleep:
        c.drawPath(
          Path()..moveTo(lx - 10, ey + 2)..quadraticBezierTo(lx, ey + 8, lx + 10, ey + 2),
          line..strokeWidth = 4.2,
        );
        c.drawPath(
          Path()..moveTo(rx - 10, ey + 2)..quadraticBezierTo(rx, ey + 8, rx + 10, ey + 2),
          line..strokeWidth = 4.2,
        );
        break;
      default:
        final h = 23 * (1 - blink);
        c.drawOval(Rect.fromCenter(center: Offset(lx, ey), width: 17, height: h < 1 ? 1 : h), eyeFill);
        c.drawOval(Rect.fromCenter(center: Offset(rx, ey), width: 17, height: h < 1 ? 1 : h), eyeFill);
        if (blink < 0.5) {
          c.drawCircle(Offset(lx + 3, ey - 4), 3, shine);
          c.drawCircle(Offset(rx + 3, ey - 4), 3, shine);
        }
    }
  }

  void _drawMouth(Canvas c, Paint line, Paint fill) {
    switch (mood) {
      case Mood.happy:
      case Mood.love:
        c.drawPath(
          Path()
            ..moveTo(-12, 22)
            ..quadraticBezierTo(0, 39, 12, 22)
            ..quadraticBezierTo(0, 29, -12, 22)
            ..close(),
          fill,
        );
        break;
      case Mood.sad:
        c.drawPath(
          Path()..moveTo(-8, 30)..quadraticBezierTo(0, 23, 8, 30),
          line..strokeWidth = 2.6,
        );
        break;
      case Mood.thinking:
        c.drawCircle(Offset(0, 26), 4, fill);
        break;
      default:
        c.drawPath(
          Path()..moveTo(-12, 23)..quadraticBezierTo(0, 34, 12, 23),
          line..strokeWidth = 2.6,
        );
    }
  }

  void _drawDecor(Canvas c) {
    if (mood == Mood.happy || mood == Mood.love) {
      final star = Paint()..color = const Color(0xFFF4B740);
      _spark(c, const Offset(-58, -34), 8, star);
      _spark(c, const Offset(60, -20), 10, Paint()..color = const Color(0xFFFF90AC));
      _spark(c, const Offset(50, -46), 6, Paint()..color = const Color(0xFFA98BF4));
    }
    if (mood == Mood.sleep) {
      final z = TextPainter(
        text: const TextSpan(text: 'z', style: TextStyle(color: Color(0xFFA98BF4), fontSize: 18, fontWeight: FontWeight.bold)),
        textDirection: TextDirection.ltr,
      )..layout();
      z.paint(c, const Offset(48, -40));
      final z2 = TextPainter(
        text: const TextSpan(text: 'z', style: TextStyle(color: Color(0xFFA98BF4), fontSize: 12, fontWeight: FontWeight.bold)),
        textDirection: TextDirection.ltr,
      )..layout();
      z2.paint(c, const Offset(62, -54));
    }
  }

  void _heart(Canvas c, Offset o, double r, Color color) {
    final p = Path()
      ..moveTo(o.dx, o.dy + r * 0.7)
      ..cubicTo(o.dx - r * 1.4, o.dy - r * 0.2, o.dx - r * 0.5, o.dy - r * 1.1, o.dx, o.dy - r * 0.3)
      ..cubicTo(o.dx + r * 0.5, o.dy - r * 1.1, o.dx + r * 1.4, o.dy - r * 0.2, o.dx, o.dy + r * 0.7);
    c.drawPath(p, Paint()..color = color);
  }

  void _spark(Canvas c, Offset o, double r, Paint paint) {
    final p = Path();
    for (int i = 0; i < 4; i++) {
      final x = o.dx + (i == 0 ? 0 : (i == 2 ? 0 : (i == 1 ? r : -r)));
      final y = o.dy + (i == 0 ? -r : (i == 2 ? r : 0));
      if (i == 0) {
        p.moveTo(x, y);
      } else {
        p.lineTo(x, y);
      }
    }
    p.close();
    c.drawPath(p, paint);
  }

  @override
  bool shouldRepaint(covariant _CatPainter old) =>
      old.mood != mood || old.blink != blink;
}
