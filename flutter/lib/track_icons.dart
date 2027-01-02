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
    final periodMs = widget.subtle ? 2800 : 1900;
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
    final amp = widget.subtle ? 0.72 : 1.0;

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          final t = controller.value;
          final phase = t * math.pi * 2;
          if (zodiacGlyph != null) {
            final scale = 1.0 + math.sin(phase) * 0.11 * amp;
            final bob = math.sin(phase * 2) * 1.4 * amp;
            final tilt = math.sin(phase) * 0.08 * amp;
            return CustomPaint(
              size: const Size(34, 34),
              painter: _ZodiacBadgePainter(color: widget.color, phase: phase, amp: amp),
              child: SizedBox(
                width: 34,
                height: 34,
                child: Center(
                  child: Transform.translate(
                    offset: Offset(0, bob),
                    child: Transform.rotate(
                      angle: tilt,
                      child: Transform.scale(
                        scale: scale,
                        child: Text(
                          zodiacGlyph,
                          style: TextStyle(
                            fontSize: 16,
                            height: 1,
                            fontWeight: FontWeight.w700,
                            color: widget.color,
                          ),
                        ),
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
      ),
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

    // 呼吸星晕底
    final pulse = (math.sin(phase) + 1) / 2;
    canvas.drawCircle(
      center,
      radius * (0.72 + pulse * 0.14 * amp),
      Paint()..color = color.withValues(alpha: 0.12 + pulse * 0.10),
    );

    // 外圈星环
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = color.withValues(alpha: 0.30)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // 两颗反向沿轨飞驰的亮星与短弧尾迹
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(phase * amp);
    canvas.drawArc(
      Rect.fromCircle(center: Offset.zero, radius: radius),
      -0.65,
      0.65,
      false,
      Paint()
        ..color = color.withValues(alpha: 0.42)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(Offset(radius, 0), 2.1, Paint()..color = color);
    canvas.drawCircle(Offset(-radius, 0), 1.5, Paint()..color = color.withValues(alpha: 0.72));
    canvas.restore();

    // 三颗十字星芒交替闪烁
    const pts = [Offset(0.18, 0.20), Offset(0.84, 0.24), Offset(0.78, 0.82)];
    for (var i = 0; i < pts.length; i += 1) {
      final s = 0.25 + 0.75 * ((math.sin(phase * 2 + i * 2.1) + 1) / 2);
      final p = Offset(size.width * pts[i].dx, size.height * pts[i].dy);
      final arm = (1.6 + s * 1.4) * amp;
      final sp = Paint()
        ..color = color.withValues(alpha: s)
        ..strokeWidth = 1.1
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(p.dx - arm, p.dy), Offset(p.dx + arm, p.dy), sp);
      canvas.drawLine(Offset(p.dx, p.dy - arm), Offset(p.dx, p.dy + arm), sp);
    }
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
    // 朝霞红日跃升 + 7 道光芒绽放 + 礼花星点 + 流动海平线
    final rise = (math.sin(phase) * 0.5 + 0.5) * 5.0 * amp;
    final sunGlow = Paint()..color = const Color(0xFFF3B353).withValues(alpha: 0.32);
    canvas.drawArc(Rect.fromLTWH(11, 16 - rise, 42, 42), math.pi, math.pi, true, sunGlow);
    canvas.drawArc(Rect.fromLTWH(16, 21 - rise, 32, 32), math.pi, math.pi, true, Paint()..color = const Color(0xFFD94B34));

    final ray = Paint()
      ..color = const Color(0xFFE09F3E)
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 7; i += 1) {
      final pulse = math.sin(phase * 2 + i * 0.8) * 3.6 * amp;
      final angle = math.pi + (i + 0.8) * (math.pi / 7.6);
      final p1 = Offset(32 + math.cos(angle) * 19, 37 - rise + math.sin(angle) * 19);
      final p2 = Offset(32 + math.cos(angle) * (25.5 + pulse), 37 - rise + math.sin(angle) * (25.5 + pulse));
      canvas.drawLine(p1, p2, ray);
    }
    // 顶部跳动小礼花星点
    for (var i = 0; i < 3; i += 1) {
      final p = (t + i * 0.33) % 1.0;
      final alpha = math.sin(p * math.pi).clamp(0.0, 1.0);
      final sx = 18.0 + i * 14.0 + math.sin(phase + i) * 3;
      final sy = 16.0 - p * 9.0 * amp;
      canvas.drawCircle(Offset(sx, sy), 2.1, Paint()..color = const Color(0xFFD94B34).withValues(alpha: alpha));
    }
    final waveShift = math.sin(phase) * 3.0 * amp;
    final horizon = Paint()
      ..color = color
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(9, 43), const Offset(55, 43), horizon);
    canvas.drawLine(Offset(15 + waveShift, 50), Offset(45 + waveShift, 50), horizon..strokeWidth = 2.0);
  }

  void _paintLantern(Canvas canvas) {
    // 红灯笼大幅轻快摇曳 + 内部烛光呼吸 + 穗子滞后惯性甩尾
    final swing = math.sin(phase) * 0.22 * amp;
    final tasselLag = math.sin(phase - 0.8) * 0.28 * amp;
    final glow = 0.22 + 0.24 * ((math.sin(phase * 2) + 1) / 2);

    canvas.save();
    canvas.translate(32, 4);
    canvas.rotate(swing);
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
      Rect.fromCenter(center: const Offset(32, 31), width: 22, height: 24),
      Paint()..color = const Color(0xFFFFD878).withValues(alpha: glow),
    );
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

    // 底部灯穗滞后惯性摆动
    canvas.save();
    canvas.translate(32, 53);
    canvas.rotate(tasselLag);
    canvas.translate(-32, -53);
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
    canvas.restore();
  }

  void _paintWillowBranch(Canvas canvas) {
    // 柳条大幅随风飘拂 + 叶片独立翻转 + 飞舞春瓣
    canvas.save();
    canvas.translate(16, 10);
    canvas.rotate(math.sin(phase) * 0.20 * amp);
    canvas.translate(-16, -10);

    final stem = Paint()
      ..color = const Color(0xFF3E6F4E)
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawPath(Path()..moveTo(16, 10)..quadraticBezierTo(34, 22, 42, 52), stem);
    final leaf = Paint()..color = const Color(0xFF5D9A6B);
    for (final p in const [Offset(24, 21), Offset(35, 24), Offset(31, 35), Offset(44, 36), Offset(36, 46)]) {
      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.rotate(0.5 + math.sin(phase * 1.5 + p.dy * 0.14) * 0.30 * amp);
      canvas.drawOval(const Rect.fromLTWH(-3.6, -7.2, 7.2, 14.4), leaf);
      canvas.restore();
    }
    canvas.restore();

    final petalP = t;
    final px = 14 + petalP * 38;
    final py = 18 + petalP * 26 + math.sin(phase * 2) * 4;
    canvas.drawCircle(
      Offset(px, py),
      2.2,
      Paint()..color = const Color(0xFF88C496).withValues(alpha: math.sin(petalP * math.pi).clamp(0.0, 1.0)),
    );
  }

  void _paintWheatEar(Canvas canvas) {
    // 金色麦穗波浪摇摆 + 麦粒逐级金光呼吸
    canvas.save();
    canvas.translate(32, 56);
    canvas.rotate(math.sin(phase) * 0.22 * amp);
    canvas.translate(-32, -56);

    final stem = Paint()
      ..color = const Color(0xFF9C6D1E)
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(32, 13), const Offset(32, 56), stem);
    for (var i = 0; i < 4; i += 1) {
      final y = 17.0 + i * 8.2;
      final glow = (math.sin(phase * 2 - i * 0.8) + 1) / 2;
      final grainColor = Color.lerp(const Color(0xFFC8912B), const Color(0xFFF3C653), glow)!;
      final grain = Paint()..color = grainColor;
      canvas.save();
      canvas.translate(25, y);
      canvas.rotate(-0.55 - glow * 0.12 * amp);
      canvas.drawOval(const Rect.fromLTWH(-3.2, -6.2, 6.4, 12.4), grain);
      canvas.restore();
      canvas.save();
      canvas.translate(39, y);
      canvas.rotate(0.55 + glow * 0.12 * amp);
      canvas.drawOval(const Rect.fromLTWH(-3.2, -6.2, 6.4, 12.4), grain);
      canvas.restore();
    }
    canvas.restore();
  }

  void _paintZongzi(Canvas canvas) {
    // 青粽欢快 Q 弹跳动与摇摆
    final hop = math.sin(phase * 2).abs() * 5.0 * amp;
    final tilt = math.sin(phase) * 0.18 * amp;
    final squashX = 1.0 + (1.0 - math.sin(phase * 2).abs()) * 0.08 * amp;
    final squashY = 1.0 - (1.0 - math.sin(phase * 2).abs()) * 0.06 * amp;

    canvas.save();
    canvas.translate(32, 36 - hop);
    canvas.rotate(tilt);
    canvas.scale(squashX, squashY);
    canvas.translate(-32, -36);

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
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(21, 31), const Offset(44, 39), rope);
    canvas.drawLine(const Offset(43, 31), const Offset(20, 39), rope);
    canvas.restore();
  }

  void _paintFullMoon(Canvas canvas) {
    // 明月双层光晕大幅呼吸 + 伴月星芒闪烁 + 双层流云反向悠游
    final pulse = (math.sin(phase) + 1) / 2;
    canvas.drawCircle(
      const Offset(32, 27),
      19.0 + pulse * 5.5 * amp,
      Paint()..color = const Color(0xFFF6D97C).withValues(alpha: 0.24 + pulse * 0.16),
    );
    canvas.drawCircle(const Offset(32, 27), 16.5, Paint()..color = const Color(0xFFE8B949));
    canvas.drawCircle(const Offset(37, 22), 10.5, Paint()..color = const Color(0xFFF8E08A).withValues(alpha: 0.78));

    // 月旁星辰闪烁
    final starAlpha = 0.25 + 0.75 * ((math.sin(phase * 2) + 1) / 2);
    canvas.drawCircle(const Offset(13, 16), 2.3, Paint()..color = const Color(0xFFE8B949).withValues(alpha: starAlpha));
    canvas.drawCircle(const Offset(53, 19), 1.9, Paint()..color = const Color(0xFFE8B949).withValues(alpha: 1.1 - starAlpha));

    final drift1 = math.sin(phase) * 7.0 * amp;
    final drift2 = -math.sin(phase) * 5.5 * amp;
    final cloud = Paint()
      ..color = const Color(0xFF9C7228)
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawPath(
      Path()
        ..moveTo(12 + drift1, 45)
        ..quadraticBezierTo(23 + drift1, 39, 33 + drift1, 44)
        ..quadraticBezierTo(43 + drift1, 49, 53 + drift1, 43),
      cloud,
    );
    canvas.drawPath(
      Path()
        ..moveTo(18 + drift2, 52)
        ..quadraticBezierTo(32 + drift2, 48, 46 + drift2, 52),
      cloud..strokeWidth = 1.9,
    );
  }

  void _paintNationalStar(Canvas canvas) {
    // 红金五角星脉冲跃动 + 礼花射线绽放
    final pulse = math.sin(phase);
    final scale = 1.0 + pulse * 0.14 * amp;

    // 外圈放射礼花短线
    final burst = Paint()
      ..color = const Color(0xFFF0C35A).withValues(alpha: 0.45 + pulse.abs() * 0.45)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 8; i += 1) {
      final a = i * math.pi / 4 + phase * 0.35;
      final r1 = 21.0 + pulse * 2.0 * amp;
      final r2 = 27.0 + pulse * 4.0 * amp;
      canvas.drawLine(
        Offset(32 + math.cos(a) * r1, 32 + math.sin(a) * r1),
        Offset(32 + math.cos(a) * r2, 32 + math.sin(a) * r2),
        burst,
      );
    }

    canvas.save();
    canvas.translate(32, 32);
    canvas.scale(scale);
    canvas.rotate(math.sin(phase) * 0.15 * amp);
    canvas.translate(-32, -32);

    final starPath = Path();
    const cx = 32.0;
    const cy = 32.0;
    const outer = 19.5;
    const inner = 8.2;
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
    // 嫩芽弹性拔节舒展 + 惊蛰高频爆闪金雷
    final stretch = 1.0 + math.sin(phase) * 0.12 * amp;
    canvas.save();
    canvas.translate(32, 53);
    canvas.rotate(math.sin(phase) * 0.18 * amp);
    canvas.scale(1.0 / math.sqrt(stretch), stretch);
    canvas.translate(-32, -53);

    final green = Paint()..color = const Color(0xFF568B42);
    final stem = Paint()
      ..color = const Color(0xFF3E692F)
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(32, 24), const Offset(32, 53), stem);
    canvas.drawOval(const Rect.fromLTWH(15, 16, 17, 12), green);
    canvas.drawOval(const Rect.fromLTWH(32, 20, 17, 12), green);
    canvas.restore();

    if (withBolt) {
      final flash = (math.sin(phase * 3) + 1) / 2;
      final bolt = Path()
        ..moveTo(47, 8)
        ..lineTo(39, 19)
        ..lineTo(46, 19)
        ..lineTo(40, 31);
      canvas.drawPath(
        bolt,
        Paint()
          ..color = const Color(0xFFE09F24).withValues(alpha: 0.25 + flash * 0.75)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  void _paintRain(Canvas canvas, {required bool withLeaf}) {
    // 雨丝斜向快落 + 底部扩散水花涟漪
    const bases = [Offset(18, 12), Offset(32, 10), Offset(46, 14), Offset(24, 24), Offset(39, 22)];
    for (var i = 0; i < bases.length; i += 1) {
      final progress = (t + i * 0.20) % 1.0;
      final dy = progress * 22.0 * amp;
      final alpha = math.sin(progress * math.pi).clamp(0.0, 1.0);
      final p = Offset(bases[i].dx - dy * 0.22, bases[i].dy + dy);
      final path = Path()
        ..moveTo(p.dx, p.dy - 6)
        ..quadraticBezierTo(p.dx + 4.8, p.dy + 2, p.dx, p.dy + 5.5)
        ..quadraticBezierTo(p.dx - 4.8, p.dy + 2, p.dx, p.dy - 6);
      canvas.drawPath(path, Paint()..color = const Color(0xFF3E8496).withValues(alpha: alpha));
    }
    // 底部水花涟漪
    final rippleR = 6.0 + t * 14.0 * amp;
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(32, 52), width: rippleR * 2.2, height: rippleR * 0.65),
      Paint()
        ..color = const Color(0xFF3E8496).withValues(alpha: (1.0 - t) * 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    if (withLeaf) {
      canvas.save();
      canvas.translate(28, 49);
      canvas.rotate(math.sin(phase) * 0.14 * amp);
      canvas.drawOval(const Rect.fromLTWH(-12, -4.5, 24, 9), Paint()..color = const Color(0xFF4D885B));
      canvas.restore();
    }
  }

  void _paintEquinox(Canvas canvas, {required bool isAutumn}) {
    // 昼夜圆盘流畅公转 + 边界流光
    canvas.save();
    canvas.translate(32, 32);
    canvas.rotate(phase * amp);
    canvas.translate(-32, -32);

    final leftColor = isAutumn ? const Color(0xFFD28F35) : const Color(0xFF5F9A58);
    final rightColor = isAutumn ? const Color(0xFF6A4E38) : const Color(0xFF3B6678);
    canvas.drawArc(const Rect.fromLTWH(13, 13, 38, 38), math.pi / 2, math.pi, true, Paint()..color = leftColor);
    canvas.drawArc(const Rect.fromLTWH(13, 13, 38, 38), -math.pi / 2, math.pi, true, Paint()..color = rightColor);
    canvas.drawCircle(const Offset(32, 22), 3.6, Paint()..color = Colors.white.withValues(alpha: 0.78));
    canvas.drawCircle(const Offset(32, 42), 3.6, Paint()..color = Colors.white.withValues(alpha: 0.45));
    canvas.drawCircle(
      const Offset(32, 32),
      19,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );
    canvas.restore();
  }

  void _paintLotus(Canvas canvas) {
    // 荷花花瓣优雅舒展开合 + 轻盈起伏
    final bloom = (math.sin(phase) * 0.5 + 0.5) * 0.24 * amp;
    final bob = math.sin(phase) * 2.2 * amp;
    canvas.save();
    canvas.translate(0, bob);

    final petal = Paint()..color = const Color(0xFFD16D7D);
    canvas.drawOval(const Rect.fromLTWH(25, 12, 14, 25), petal);
    canvas.save();
    canvas.translate(24, 33);
    canvas.rotate(-0.38 - bloom);
    canvas.drawOval(const Rect.fromLTWH(-6, -12, 12, 23), petal..color = const Color(0xFFE08B98));
    canvas.restore();
    canvas.save();
    canvas.translate(40, 33);
    canvas.rotate(0.38 + bloom);
    canvas.drawOval(const Rect.fromLTWH(-6, -12, 12, 23), petal);
    canvas.restore();
    canvas.drawOval(const Rect.fromLTWH(13, 42, 38, 10), Paint()..color = const Color(0xFF4E8656));
    canvas.restore();
  }

  void _paintHotSun(Canvas canvas, {required bool intense}) {
    // 烈日热浪扩散环 + 8 道光芒快速旋转伸缩
    final pulse = (math.sin(phase * 2) + 1) / 2;
    canvas.drawCircle(
      const Offset(32, 32),
      14.0 + t * 14.0 * amp,
      Paint()
        ..color = (intense ? const Color(0xFFD6532D) : const Color(0xFFE0A83E)).withValues(alpha: (1.0 - t) * 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
    canvas.drawCircle(const Offset(32, 32), 13.5, Paint()..color = intense ? const Color(0xFFD6532D) : const Color(0xFFE0A83E));
    canvas.drawCircle(const Offset(32, 32), 7.5 + pulse * 2.4 * amp, Paint()..color = const Color(0xFFF9DE82));

    final ray = Paint()
      ..color = intense ? const Color(0xFFC24322) : color
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    canvas.save();
    canvas.translate(32, 32);
    canvas.rotate(phase * amp);
    for (var i = 0; i < 8; i += 1) {
      final angle = i * math.pi / 4;
      final extra = (i.isEven ? pulse : 1.0 - pulse) * 3.2 * amp;
      canvas.drawLine(
        Offset(math.cos(angle) * 16.5, math.sin(angle) * 16.5),
        Offset(math.cos(angle) * (23.0 + extra), math.sin(angle) * (23.0 + extra)),
        ray,
      );
    }
    canvas.restore();
  }

  void _paintAutumnLeaf(Canvas canvas, {required bool frosty}) {
    // 秋叶/红枫呈 ∞ 字形轻盈飘荡摇摆 + 伴随小叶/霜点
    final swayX = math.sin(phase) * 4.5 * amp;
    final swayY = math.sin(phase * 2) * 2.5 * amp;
    final rot = math.sin(phase) * 0.28 * amp;

    canvas.save();
    canvas.translate(32 + swayX, 32 + swayY);
    canvas.rotate(rot);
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

    if (frosty) {
      final glint = 0.3 + 0.7 * ((math.sin(phase * 2) + 1) / 2);
      canvas.drawCircle(const Offset(14, 18), 2.2, Paint()..color = Colors.white.withValues(alpha: glint));
      canvas.drawCircle(const Offset(50, 44), 2.0, Paint()..color = Colors.white.withValues(alpha: 1.1 - glint));
    }
  }

  void _paintDewdrop(Canvas canvas, {required bool cold}) {
    // 晶莹露珠弹跳伸缩 + 高光频闪 + 底部水纹
    final bounce = math.sin(phase).abs();
    final dy = -bounce * 6.0 * amp;
    final sx = 1.0 + (1.0 - bounce) * 0.12 * amp;
    final sy = 1.0 - (1.0 - bounce) * 0.08 * amp;

    canvas.save();
    canvas.translate(32, 34 + dy);
    canvas.scale(sx, sy);
    canvas.translate(-32, -34);

    final drop = Path()
      ..moveTo(32, 11)
      ..cubicTo(48, 29, 48, 46, 32, 52)
      ..cubicTo(16, 46, 16, 29, 32, 11);
    canvas.drawPath(drop, Paint()..color = cold ? const Color(0xFF5D7A8C) : const Color(0xFF6B9EB5));
    final glint = 0.4 + 0.6 * ((math.sin(phase * 2) + 1) / 2);
    canvas.drawCircle(const Offset(26, 34), 3.6, Paint()..color = Colors.white.withValues(alpha: glint));
    canvas.restore();

    canvas.drawOval(
      Rect.fromCenter(center: const Offset(32, 55), width: (12 + bounce * 16) * amp, height: 4),
      Paint()
        ..color = (cold ? const Color(0xFF5D7A8C) : const Color(0xFF6B9EB5)).withValues(alpha: (1 - bounce) * 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  void _paintPlumBlossom(Canvas canvas) {
    // 寒梅弹性绽放轻旋 + 花蕊金辉脉动 + 飘舞雪粒
    final pulse = math.sin(phase);
    final scale = 1.0 + pulse * 0.12 * amp;

    canvas.save();
    canvas.translate(32, 32);
    canvas.scale(scale);
    canvas.rotate(math.sin(phase) * 0.22 * amp);
    canvas.translate(-32, -32);

    final petal = Paint()..color = const Color(0xFFC4556E);
    for (var i = 0; i < 5; i += 1) {
      final angle = -math.pi / 2 + i * (math.pi * 2 / 5);
      canvas.drawCircle(Offset(32 + math.cos(angle) * 11.2, 32 + math.sin(angle) * 11.2), 8.5, petal);
    }
    canvas.drawCircle(const Offset(32, 32), 5.6 + pulse.abs() * 1.2, Paint()..color = const Color(0xFFF6CF70));
    canvas.restore();

    // 飘落雪粒
    for (var i = 0; i < 2; i += 1) {
      final p = (t + i * 0.5) % 1.0;
      canvas.drawCircle(
        Offset(14.0 + i * 36.0 + math.sin(phase + i) * 3, 10 + p * 44),
        2.0,
        Paint()..color = Colors.white.withValues(alpha: math.sin(p * math.pi).clamp(0.0, 1.0) * 0.9),
      );
    }
  }

  void _paintSnowflake(Canvas canvas, {required bool heavy}) {
    // 六角雪花流畅公转 + 飘浮 + 闪烁冰晶微粒
    final bob = math.sin(phase * 2) * 3.0 * amp;
    canvas.save();
    canvas.translate(32, 32 + bob);
    canvas.rotate(phase * amp);

    final ice = Paint()
      ..color = heavy ? const Color(0xFF33688A) : const Color(0xFF4F84A6)
      ..strokeWidth = heavy ? 2.7 : 2.3
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 6; i += 1) {
      final angle = i * math.pi / 3;
      final end = Offset(math.cos(angle) * 20.5, math.sin(angle) * 20.5);
      canvas.drawLine(Offset.zero, end, ice);
      final mid = Offset(math.cos(angle) * 13, math.sin(angle) * 13);
      canvas.drawLine(mid, Offset(mid.dx + math.cos(angle + 0.7) * 6.5, mid.dy + math.sin(angle + 0.7) * 6.5), ice);
      canvas.drawLine(mid, Offset(mid.dx + math.cos(angle - 0.7) * 6.5, mid.dy + math.sin(angle - 0.7) * 6.5), ice);
    }
    canvas.restore();

    for (var i = 0; i < 3; i += 1) {
      final p = (t + i * 0.33) % 1.0;
      final alpha = math.sin(p * math.pi).clamp(0.0, 1.0);
      canvas.drawCircle(
        Offset(12.0 + i * 20.0, 8 + p * 48),
        1.9,
        Paint()..color = const Color(0xFF4F84A6).withValues(alpha: alpha * 0.75),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _NodeIconPainter oldDelegate) {
    return oldDelegate.phase != phase || oldDelegate.name != name || oldDelegate.color != color || oldDelegate.amp != amp;
  }
}
