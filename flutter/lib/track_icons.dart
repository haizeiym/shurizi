import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

class TrackNodeIcon extends StatefulWidget {
  const TrackNodeIcon({
    super.key,
    required this.name,
    required this.color,
    this.subtle = false,
  });

  final String name;
  final Color color;
  final bool subtle;

  @override
  State<TrackNodeIcon> createState() => _TrackNodeIconState();
}

class _TrackNodeIconState extends State<TrackNodeIcon> with SingleTickerProviderStateMixin {
  late final AnimationController controller;

  @override
  void initState() {
    super.initState();
    final periodMs = widget.subtle ? 4200 : 3000;
    controller = AnimationController(vsync: this, duration: Duration(milliseconds: periodMs))
      ..value = ((widget.name.hashCode & 0xff) / 255.0)
      ..repeat();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final zodiacGlyph = _zodiacGlyphs[widget.name];
    final amp = widget.subtle ? 0.65 : 1.0;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final t = controller.value;
        final phase = t * math.pi * 2;
        if (zodiacGlyph != null) {
          final scale = 1.0 + math.sin(phase) * 0.05 * amp;
          return CustomPaint(
            size: const Size(34, 34),
            painter: _ZodiacBadgePainter(color: widget.color, phase: phase, amp: amp),
            child: SizedBox(
              width: 34,
              height: 34,
              child: Center(
                child: Transform.scale(
                  scale: scale,
                  child: Text(
                    zodiacGlyph,
                    style: TextStyle(
                      fontSize: 16,
                      height: 1,
                      fontWeight: FontWeight.w600,
                      color: widget.color,
                    ),
                  ),
                ),
              ),
            ),
          );
        }
        return CustomPaint(
          size: const Size(34, 34),
          painter: _NodeIconPainter(
            name: widget.name,
            color: widget.color,
            t: t,
            phase: phase,
            amp: amp,
          ),
        );
      },
    );
  }
}

const _zodiacGlyphs = <String, String>{
  '白羊座': '♈',
  '金牛座': '♉',
  '双子座': '♊',
  '巨蟹座': '♋',
  '狮子座': '♌',
  '处女座': '♍',
  '天秤座': '♎',
  '天蝎座': '♏',
  '射手座': '♐',
  '摩羯座': '♑',
  '水瓶座': '♒',
  '双鱼座': '♓',
};

class _ZodiacBadgePainter extends CustomPainter {
  const _ZodiacBadgePainter({required this.color, required this.phase, required this.amp});

  final Color color;
  final double phase;
  final double amp;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.44;
    final ring = Paint()
      ..color = color.withValues(alpha: 0.24)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawCircle(center, radius, ring);

    // 缓慢旋转的轨道亮点与交替闪烁星辰
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(phase * 0.5 * amp);
    final orb = Paint()..color = color.withValues(alpha: 0.72);
    canvas.drawCircle(Offset(radius, 0), 1.6, orb);
    canvas.restore();

    final s1 = 0.35 + 0.55 * ((math.sin(phase) + 1) / 2);
    final s2 = 0.35 + 0.55 * ((math.sin(phase + 2.1) + 1) / 2);
    final s3 = 0.35 + 0.55 * ((math.sin(phase + 4.2) + 1) / 2);
    canvas.drawCircle(Offset(size.width * 0.2, size.height * 0.22), 1.0 + s1 * 0.6, Paint()..color = color.withValues(alpha: s1));
    canvas.drawCircle(Offset(size.width * 0.82, size.height * 0.26), 0.9 + s2 * 0.5, Paint()..color = color.withValues(alpha: s2));
    canvas.drawCircle(Offset(size.width * 0.78, size.height * 0.8), 1.0 + s3 * 0.6, Paint()..color = color.withValues(alpha: s3));
  }

  @override
  bool shouldRepaint(covariant _ZodiacBadgePainter oldDelegate) {
    return oldDelegate.phase != phase || oldDelegate.color != color || oldDelegate.amp != amp;
  }
}

class _NodeIconPainter extends CustomPainter {
  const _NodeIconPainter({
    required this.name,
    required this.color,
    required this.t,
    required this.phase,
    required this.amp,
  });

  final String name;
  final Color color;
  final double t;
  final double phase;
  final double amp;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 64, size.height / 64);
    switch (name) {
      // 7 个法定节日
      case '元旦':
        _paintNewYear(canvas);
      case '春节':
        _paintLantern(canvas);
      case '清明':
        _paintWillowBranch(canvas);
      case '劳动节':
        _paintWheatEar(canvas);
      case '端午':
        _paintZongzi(canvas);
      case '中秋':
        _paintFullMoon(canvas);
      case '国庆':
        _paintNationalStar(canvas);

      // 二十四节气（按物候特征精准匹配）
      case '立春' || '惊蛰':
        _paintSprout(canvas, withBolt: name == '惊蛰');
      case '雨水' || '谷雨':
        _paintRain(canvas, withLeaf: name == '谷雨');
      case '春分' || '秋分':
        _paintEquinox(canvas, isAutumn: name == '秋分');
      case '立夏' || '小暑':
        _paintLotus(canvas);
      case '小满' || '芒种':
        _paintWheatEar(canvas);
      case '夏至' || '大暑':
        _paintHotSun(canvas, intense: name == '大暑');
      case '立秋' || '处暑' || '霜降':
        _paintAutumnLeaf(canvas, frosty: name == '霜降');
      case '白露' || '寒露':
        _paintDewdrop(canvas, cold: name == '寒露');
      case '立冬' || '冬至':
        _paintPlumBlossom(canvas);
      case '小雪' || '大雪' || '小寒' || '大寒':
        _paintSnowflake(canvas, heavy: name == '大雪' || name == '大寒');
      default:
        _paintHotSun(canvas, intense: false);
    }
  }

  void _paintNewYear(Canvas canvas) {
    // 朝霞红日微微升起脉冲 + 光芒呼吸
    final rise = math.sin(phase) * 2.2 * amp;
    final sun = Paint()..color = const Color(0xFFD94B34);
    canvas.drawArc(Rect.fromLTWH(16, 20 - rise, 32, 32), math.pi, math.pi, true, sun);
    final ray = Paint()
      ..color = const Color(0xFFE09F3E)
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 5; i += 1) {
      final pulse = math.sin(phase + i * 0.7) * 2.4 * amp;
      final angle = math.pi + (i + 1) * (math.pi / 6);
      final p1 = Offset(32 + math.cos(angle) * 20, 36 - rise + math.sin(angle) * 20);
      final p2 = Offset(32 + math.cos(angle) * (26.5 + pulse), 36 - rise + math.sin(angle) * (26.5 + pulse));
      canvas.drawLine(p1, p2, ray);
    }
    final horizon = Paint()
      ..color = color
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(10, 42), const Offset(54, 42), horizon);
    canvas.drawLine(const Offset(18, 49), const Offset(46, 49), horizon..strokeWidth = 2.0);
  }

  void _paintLantern(Canvas canvas) {
    // 红灯笼绕顶部挂绳轻柔摇曳
    canvas.save();
    canvas.translate(32, 4);
    canvas.rotate(math.sin(phase) * 0.13 * amp);
    canvas.translate(-32, -4);

    final gold = Paint()
      ..color = const Color(0xFFB8863A)
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawLine(const Offset(32, 3), const Offset(32, 10), gold);
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(26, 9, 12, 5), const Radius.circular(1.6)),
      Paint()..color = const Color(0xFFC9A15A),
    );
    canvas.drawOval(Rect.fromCenter(center: const Offset(32, 31), width: 36, height: 37), Paint()..color = const Color(0xFFC44536));
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(32, 31), width: 36, height: 37),
      Paint()
        ..color = const Color(0xFFF0C36A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );
    final line = Paint()
      ..color = const Color(0xFFF0C36A)
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;
    canvas.drawLine(const Offset(32, 13.5), const Offset(32, 48.5), line);
    canvas.drawPath(Path()..moveTo(18, 24)..cubicTo(23, 27.2, 27.2, 28.4, 32, 28.4)..cubicTo(36.8, 28.4, 41, 27.2, 46, 24), line);
    canvas.drawPath(Path()..moveTo(16.5, 31)..cubicTo(21.9, 34.4, 26.5, 35.6, 32, 35.6)..cubicTo(37.5, 35.6, 42.1, 34.4, 47.5, 31), line);
    canvas.drawPath(Path()..moveTo(18, 38.5)..cubicTo(23, 41.3, 27.2, 42.3, 32, 42.3)..cubicTo(36.8, 42.3, 41, 41.3, 46, 38.5), line);
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(26, 48.5, 12, 4.5), const Radius.circular(1.6)),
      Paint()..color = const Color(0xFFC9A15A),
    );
    canvas.drawLine(const Offset(32, 53), const Offset(32, 56.5), gold..strokeWidth = 1.8);
    canvas.drawPath(
      Path()
        ..moveTo(27.5, 56.5)
        ..lineTo(36.5, 56.5)
        ..lineTo(35, 63)
        ..lineTo(29, 63)
        ..close(),
      Paint()..color = const Color(0xFFC44536),
    );
    canvas.restore();
  }

  void _paintWillowBranch(Canvas canvas) {
    // 柳枝随春风摇曳
    canvas.save();
    canvas.translate(16, 12);
    canvas.rotate(math.sin(phase) * 0.1 * amp);
    canvas.translate(-16, -12);

    final stem = Paint()
      ..color = const Color(0xFF3E6F4E)
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawPath(Path()..moveTo(16, 12)..quadraticBezierTo(34, 22, 42, 52), stem);
    final leaf = Paint()..color = const Color(0xFF5D9A6B);
    for (final p in const [Offset(24, 22), Offset(35, 24), Offset(31, 35), Offset(44, 36), Offset(36, 46)]) {
      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.rotate(0.5 + math.sin(phase + p.dy * 0.1) * 0.14 * amp);
      canvas.drawOval(const Rect.fromLTWH(-3.5, -7, 7, 14), leaf);
      canvas.restore();
    }
    canvas.restore();
  }

  void _paintWheatEar(Canvas canvas) {
    // 麦穗随风轻轻点头
    canvas.save();
    canvas.translate(32, 56);
    canvas.rotate(math.sin(phase) * 0.12 * amp);
    canvas.translate(-32, -56);

    final gold = Paint()..color = const Color(0xFFC8912B);
    final stem = Paint()
      ..color = const Color(0xFF9C6D1E)
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(32, 14), const Offset(32, 56), stem);
    for (var i = 0; i < 4; i += 1) {
      final y = 18.0 + i * 8.0;
      canvas.save();
      canvas.translate(25, y);
      canvas.rotate(-0.55);
      canvas.drawOval(const Rect.fromLTWH(-3, -6, 6, 12), gold);
      canvas.restore();
      canvas.save();
      canvas.translate(39, y);
      canvas.rotate(0.55);
      canvas.drawOval(const Rect.fromLTWH(-3, -6, 6, 12), gold);
      canvas.restore();
    }
    canvas.restore();
  }

  void _paintZongzi(Canvas canvas) {
    // 粽子轻盈晃动
    canvas.save();
    canvas.translate(32, 34);
    canvas.rotate(math.sin(phase) * 0.1 * amp);
    canvas.translate(-32, -34);

    final body = Path()
      ..moveTo(32, 11)
      ..lineTo(52, 47)
      ..quadraticBezierTo(32, 54, 12, 47)
      ..close();
    canvas.drawPath(body, Paint()..color = const Color(0xFF3E835C));
    canvas.drawPath(
      body,
      Paint()
        ..color = const Color(0xFF26573D)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    final rope = Paint()
      ..color = const Color(0xFFE7C782)
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(21, 31), const Offset(44, 39), rope);
    canvas.drawLine(const Offset(43, 31), const Offset(20, 39), rope);
    canvas.restore();
  }

  void _paintFullMoon(Canvas canvas) {
    // 明月柔光呼吸 + 流云缓飘
    final glow = 17.0 + math.sin(phase) * 1.4 * amp;
    canvas.drawCircle(const Offset(32, 29), glow + 3, Paint()..color = const Color(0xFFF6D97C).withValues(alpha: 0.25));
    canvas.drawCircle(const Offset(32, 29), 16.5, Paint()..color = const Color(0xFFE8B949));
    canvas.drawCircle(const Offset(37, 24), 10.5, Paint()..color = const Color(0xFFF6D97C).withValues(alpha: 0.72));

    final drift = math.sin(phase) * 4.2 * amp;
    final cloud = Paint()
      ..color = const Color(0xFF9C7228)
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawPath(
      Path()
        ..moveTo(14 + drift, 46)
        ..quadraticBezierTo(24 + drift, 40, 34 + drift, 45)
        ..quadraticBezierTo(44 + drift, 50, 52 + drift, 44),
      cloud,
    );
  }

  void _paintNationalStar(Canvas canvas) {
    // 五角星呼吸缩放微摆
    final scale = 1.0 + math.sin(phase) * 0.07 * amp;
    canvas.save();
    canvas.translate(32, 33);
    canvas.scale(scale);
    canvas.rotate(math.sin(phase) * 0.08 * amp);
    canvas.translate(-32, -33);

    final starPath = Path();
    const cx = 32.0;
    const cy = 33.0;
    const outer = 20.0;
    const inner = 8.4;
    for (var i = 0; i < 10; i += 1) {
      final r = i.isEven ? outer : inner;
      final angle = -math.pi / 2 + i * math.pi / 5;
      final x = cx + math.cos(angle) * r;
      final y = cy + math.sin(angle) * r;
      if (i == 0) {
        starPath.moveTo(x, y);
      } else {
        starPath.lineTo(x, y);
      }
    }
    starPath.close();
    canvas.drawPath(starPath, Paint()..color = const Color(0xFFD13227));
    canvas.drawPath(
      starPath,
      Paint()
        ..color = const Color(0xFFF0C35A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.restore();
  }

  void _paintSprout(Canvas canvas, {required bool withBolt}) {
    // 嫩芽舒展轻摇；惊蛰闪电闪烁
    canvas.save();
    canvas.translate(32, 52);
    canvas.rotate(math.sin(phase) * 0.1 * amp);
    canvas.translate(-32, -52);

    final green = Paint()..color = const Color(0xFF568B42);
    final stem = Paint()
      ..color = const Color(0xFF3E692F)
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(32, 26), const Offset(32, 52), stem);
    canvas.drawOval(const Rect.fromLTWH(16, 18, 16, 11), green);
    canvas.drawOval(const Rect.fromLTWH(32, 22, 16, 11), green);
    canvas.restore();

    if (withBolt) {
      final flash = 0.25 + 0.75 * ((math.sin(phase * 2) + 1) / 2);
      final bolt = Path()
        ..moveTo(46, 10)
        ..lineTo(40, 20)
        ..lineTo(45, 20)
        ..lineTo(41, 29);
      canvas.drawPath(
        bolt,
        Paint()
          ..color = const Color(0xFFD69A2D).withValues(alpha: flash)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  void _paintRain(Canvas canvas, {required bool withLeaf}) {
    // 雨滴循环飘落
    final drop = Paint()..color = const Color(0xFF427F8E);
    const bases = [Offset(22, 18), Offset(36, 14), Offset(29, 32), Offset(43, 28)];
    for (var i = 0; i < bases.length; i += 1) {
      final progress = (t + i * 0.25) % 1.0;
      final dy = progress * 12.0 * amp;
      final alpha = 1.0 - (progress - 0.5).abs() * 1.4;
      final p = Offset(bases[i].dx - dy * 0.2, bases[i].dy + dy);
      final path = Path()
        ..moveTo(p.dx, p.dy - 6)
        ..quadraticBezierTo(p.dx + 5, p.dy + 2, p.dx, p.dy + 5.5)
        ..quadraticBezierTo(p.dx - 5, p.dy + 2, p.dx, p.dy - 6);
      canvas.drawPath(path, drop..color = const Color(0xFF427F8E).withValues(alpha: alpha.clamp(0.25, 1.0)));
    }
    if (withLeaf) {
      canvas.drawOval(const Rect.fromLTWH(16, 46, 22, 9), Paint()..color = const Color(0xFF4D885B));
    }
  }

  void _paintEquinox(Canvas canvas, {required bool isAutumn}) {
    // 春分/秋分圆盘轻缓转动
    canvas.save();
    canvas.translate(32, 32);
    canvas.rotate(phase * 0.5 * amp);
    canvas.translate(-32, -32);

    final leftColor = isAutumn ? const Color(0xFFD28F35) : const Color(0xFF5F9A58);
    final rightColor = isAutumn ? const Color(0xFF6A4E38) : const Color(0xFF3B6678);
    canvas.drawArc(const Rect.fromLTWH(14, 14, 36, 36), math.pi / 2, math.pi, true, Paint()..color = leftColor);
    canvas.drawArc(const Rect.fromLTWH(14, 14, 36, 36), -math.pi / 2, math.pi, true, Paint()..color = rightColor);
    canvas.drawCircle(
      const Offset(32, 32),
      18,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    canvas.restore();
  }

  void _paintLotus(Canvas canvas) {
    // 荷花花瓣微风开合
    final bloom = math.sin(phase) * 0.08 * amp;
    final petal = Paint()..color = const Color(0xFFD16D7D);
    canvas.drawOval(const Rect.fromLTWH(25, 14, 14, 24), petal);
    canvas.save();
    canvas.translate(24, 32);
    canvas.rotate(-0.45 - bloom);
    canvas.drawOval(const Rect.fromLTWH(-6, -12, 12, 22), petal..color = const Color(0xFFE08B98));
    canvas.restore();
    canvas.save();
    canvas.translate(40, 32);
    canvas.rotate(0.45 + bloom);
    canvas.drawOval(const Rect.fromLTWH(-6, -12, 12, 22), petal);
    canvas.restore();
    canvas.drawOval(const Rect.fromLTWH(14, 42, 36, 10), Paint()..color = const Color(0xFF4E8656));
  }

  void _paintHotSun(Canvas canvas, {required bool intense}) {
    // 太阳光芒缓慢旋转 + 核心脉动
    final coreR = 8.0 + math.sin(phase) * 1.1 * amp;
    canvas.drawCircle(const Offset(32, 32), 13, Paint()..color = intense ? const Color(0xFFD6532D) : const Color(0xFFE0A83E));
    canvas.drawCircle(const Offset(32, 32), coreR, Paint()..color = const Color(0xFFF6D77B));
    final ray = Paint()
      ..color = intense ? const Color(0xFFC24322) : color
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    canvas.save();
    canvas.translate(32, 32);
    canvas.rotate(phase * 0.5 * amp);
    for (var i = 0; i < 8; i += 1) {
      final angle = i * math.pi / 4;
      canvas.drawLine(
        Offset(math.cos(angle) * 17, math.sin(angle) * 17),
        Offset(math.cos(angle) * 24, math.sin(angle) * 24),
        ray,
      );
    }
    canvas.restore();
  }

  void _paintAutumnLeaf(Canvas canvas, {required bool frosty}) {
    // 秋叶轻摇飘荡
    canvas.save();
    canvas.translate(32, 32);
    canvas.rotate(math.sin(phase) * 0.14 * amp);
    canvas.translate(-32, -32);

    final leaf = Path()
      ..moveTo(32, 10)
      ..quadraticBezierTo(52, 24, 44, 44)
      ..quadraticBezierTo(32, 50, 20, 44)
      ..quadraticBezierTo(12, 24, 32, 10);
    canvas.drawPath(leaf, Paint()..color = frosty ? const Color(0xFFC44D38) : const Color(0xFFD28836));
    final vein = Paint()
      ..color = const Color(0xFFFFF5E6)
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(32, 18), const Offset(32, 54), vein);
    canvas.drawLine(const Offset(32, 28), const Offset(23, 24), vein);
    canvas.drawLine(const Offset(32, 34), const Offset(41, 30), vein);
    canvas.restore();
  }

  void _paintDewdrop(Canvas canvas, {required bool cold}) {
    // 露珠上下微颤 + 高光闪烁
    final bob = math.sin(phase) * 2.0 * amp;
    final drop = Path()
      ..moveTo(32, 11 + bob)
      ..cubicTo(48, 29 + bob, 48, 46 + bob, 32, 52 + bob)
      ..cubicTo(16, 46 + bob, 16, 29 + bob, 32, 11 + bob);
    canvas.drawPath(drop, Paint()..color = cold ? const Color(0xFF5D7A8C) : const Color(0xFF6B9EB5));
    final glint = 0.45 + 0.5 * ((math.sin(phase * 2) + 1) / 2);
    canvas.drawCircle(Offset(26, 34 + bob), 3.2, Paint()..color = Colors.white.withValues(alpha: glint));
  }

  void _paintPlumBlossom(Canvas canvas) {
    // 寒梅轻颤呼吸
    final scale = 1.0 + math.sin(phase) * 0.06 * amp;
    canvas.save();
    canvas.translate(32, 32);
    canvas.scale(scale);
    canvas.rotate(math.sin(phase) * 0.1 * amp);
    canvas.translate(-32, -32);

    final petal = Paint()..color = const Color(0xFFC4556E);
    for (var i = 0; i < 5; i += 1) {
      final angle = -math.pi / 2 + i * (math.pi * 2 / 5);
      canvas.drawCircle(Offset(32 + math.cos(angle) * 11, 32 + math.sin(angle) * 11), 8.2, petal);
    }
    canvas.drawCircle(const Offset(32, 32), 5.5, Paint()..color = const Color(0xFFF3C86A));
    canvas.restore();
  }

  void _paintSnowflake(Canvas canvas, {required bool heavy}) {
    // 雪花缓缓旋转飘浮
    final bob = math.sin(phase) * 1.8 * amp;
    canvas.save();
    canvas.translate(32, 32 + bob);
    canvas.rotate(phase * 0.5 * amp);

    final ice = Paint()
      ..color = heavy ? const Color(0xFF3B6E8C) : const Color(0xFF5B8AA6)
      ..strokeWidth = heavy ? 2.6 : 2.2
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 6; i += 1) {
      final angle = i * math.pi / 3;
      final end = Offset(math.cos(angle) * 20, math.sin(angle) * 20);
      canvas.drawLine(Offset.zero, end, ice);
      final mid = Offset(math.cos(angle) * 13, math.sin(angle) * 13);
      canvas.drawLine(mid, Offset(mid.dx + math.cos(angle + 0.7) * 6, mid.dy + math.sin(angle + 0.7) * 6), ice);
      canvas.drawLine(mid, Offset(mid.dx + math.cos(angle - 0.7) * 6, mid.dy + math.sin(angle - 0.7) * 6), ice);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _NodeIconPainter oldDelegate) {
    return oldDelegate.phase != phase || oldDelegate.name != name || oldDelegate.color != color || oldDelegate.amp != amp;
  }
}
