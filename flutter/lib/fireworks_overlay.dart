import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

class FireworksController extends ChangeNotifier {
  List<Color> _palette = const [
    Color(0xFFD94B34),
    Color(0xFFE8A838),
    Color(0xFF428A5B),
    Color(0xFF4678B8),
    Color(0xFFC4556E),
  ];
  int _nonce = 0;

  int get nonce => _nonce;
  List<Color> get palette => _palette;

  void launch({List<Color>? palette}) {
    if (palette != null && palette.isNotEmpty) {
      _palette = palette;
    }
    _nonce += 1;
    notifyListeners();
  }
}

class FireworksOverlay extends StatefulWidget {
  const FireworksOverlay({super.key, required this.controller});
  final FireworksController controller;

  @override
  State<FireworksOverlay> createState() => _FireworksOverlayState();
}

class _FireworksOverlayState extends State<FireworksOverlay> with SingleTickerProviderStateMixin {
  late final AnimationController _anim;
  final math.Random _rng = math.Random();
  List<_Burst> _bursts = const [];
  bool _active = false;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() => _active = false);
        }
      });
    widget.controller.addListener(_onLaunch);
  }

  @override
  void didUpdateWidget(covariant FireworksOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onLaunch);
      widget.controller.addListener(_onLaunch);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onLaunch);
    _anim.dispose();
    super.dispose();
  }

  void _onLaunch() {
    final palette = widget.controller.palette;
    final bursts = <_Burst>[];
    const centers = [
      Offset(0.24, 0.24),
      Offset(0.74, 0.22),
      Offset(0.50, 0.16),
      Offset(0.32, 0.36),
      Offset(0.68, 0.34),
    ];
    for (var i = 0; i < centers.length; i += 1) {
      final start = i * 0.12;
      final baseColor = palette[i % palette.length];
      final particles = <_Spark>[];
      const count = 22;
      for (var j = 0; j < count; j += 1) {
        final angle = (j / count) * math.pi * 2 + (_rng.nextDouble() - 0.5) * 0.22;
        final speed = 46.0 + _rng.nextDouble() * 54.0;
        final sparkColor = j % 3 == 0 ? const Color(0xFFFFD878) : baseColor;
        particles.add(
          _Spark(
            angle: angle,
            speed: speed,
            size: 1.8 + _rng.nextDouble() * 1.6,
            color: sparkColor,
            twinklePhase: _rng.nextDouble() * math.pi * 2,
          ),
        );
      }
      bursts.add(
        _Burst(
          center: Offset(
            (centers[i].dx + (_rng.nextDouble() - 0.5) * 0.08).clamp(0.14, 0.86),
            (centers[i].dy + (_rng.nextDouble() - 0.5) * 0.06).clamp(0.12, 0.45),
          ),
          startT: start,
          color: baseColor,
          sparks: particles,
        ),
      );
    }
    setState(() {
      _bursts = bursts;
      _active = true;
    });
    _anim.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    if (!_active) return const SizedBox.shrink();
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _anim,
          builder: (context, _) {
            return CustomPaint(
              size: Size.infinite,
              painter: _FireworksPainter(t: _anim.value, bursts: _bursts),
            );
          },
        ),
      ),
    );
  }
}

class _Burst {
  const _Burst({
    required this.center,
    required this.startT,
    required this.color,
    required this.sparks,
  });

  final Offset center;
  final double startT;
  final Color color;
  final List<_Spark> sparks;
}

class _Spark {
  const _Spark({
    required this.angle,
    required this.speed,
    required this.size,
    required this.color,
    required this.twinklePhase,
  });

  final double angle;
  final double speed;
  final double size;
  final Color color;
  final double twinklePhase;
}

class _FireworksPainter extends CustomPainter {
  const _FireworksPainter({required this.t, required this.bursts});

  final double t;
  final List<_Burst> bursts;

  @override
  void paint(Canvas canvas, Size size) {
    for (final burst in bursts) {
      final localT = (t - burst.startT) / (1.0 - burst.startT).clamp(0.25, 1.0);
      if (localT <= 0 || localT >= 1) continue;

      final cx = size.width * burst.center.dx;
      final cy = size.height * burst.center.dy;

      // 前 18% 时间为升空光束
      if (localT < 0.18) {
        final rise = localT / 0.18;
        final ease = Curves.easeOutCubic.transform(rise);
        final startY = size.height * 0.56;
        final curY = startY + (cy - startY) * ease;
        final tailY = curY + 26 * (1 - ease * 0.5);
        final beam = Paint()
          ..shader = LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [burst.color.withValues(alpha: 0), burst.color.withValues(alpha: 0.85)],
          ).createShader(Rect.fromPoints(Offset(cx, tailY), Offset(cx, curY)))
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(Offset(cx, tailY), Offset(cx, curY), beam);
        canvas.drawCircle(Offset(cx, curY), 2.5, Paint()..color = const Color(0xFFFFF4D2));
        continue;
      }

      // 后 82% 时间为绽放 + 重力微坠 + 闪烁消散
      final p = (localT - 0.18) / 0.82;
      final spread = Curves.easeOutQuart.transform(p);
      final fade = (1.0 - Curves.easeInQuad.transform(p)).clamp(0.0, 1.0);

      // 爆开瞬间的柔和光环
      if (p < 0.25) {
        final flash = (1.0 - p / 0.25);
        canvas.drawCircle(
          Offset(cx, cy),
          14 + p * 70,
          Paint()
            ..color = const Color(0xFFFFE49E).withValues(alpha: flash * 0.35)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0,
        );
      }

      for (final spark in burst.sparks) {
        final dist = spark.speed * spread;
        final gravity = p * p * 34.0;
        final px = cx + math.cos(spark.angle) * dist;
        final py = cy + math.sin(spark.angle) * dist + gravity;
        final prevDist = spark.speed * (spread - 0.10).clamp(0.0, 1.0);
        final prevGravity = ((p - 0.08).clamp(0.0, 1.0)) * ((p - 0.08).clamp(0.0, 1.0)) * 34.0;
        final tx = cx + math.cos(spark.angle) * prevDist;
        final ty = cy + math.sin(spark.angle) * prevDist + prevGravity;

        final twinkle = 0.65 + 0.35 * math.sin(p * math.pi * 6 + spark.twinklePhase);
        final alpha = (fade * twinkle).clamp(0.0, 1.0);

        final tailPaint = Paint()
          ..color = spark.color.withValues(alpha: alpha * 0.65)
          ..strokeWidth = spark.size * 0.72
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(Offset(tx, ty), Offset(px, py), tailPaint);
        canvas.drawCircle(Offset(px, py), spark.size * (0.65 + 0.35 * fade), Paint()..color = spark.color.withValues(alpha: alpha));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _FireworksPainter oldDelegate) => oldDelegate.t != t || oldDelegate.bursts != bursts;
}
