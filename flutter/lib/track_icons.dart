import 'package:material_ui/material_ui.dart';

class FestivalIcon extends StatelessWidget {
  const FestivalIcon({super.key});

  @override
  Widget build(BuildContext context) {
    return const CustomPaint(size: Size(34, 34), painter: _FestivalPainter());
  }
}

class TermIcon extends StatelessWidget {
  const TermIcon({super.key});

  @override
  Widget build(BuildContext context) {
    return const CustomPaint(size: Size(34, 34), painter: _TermPainter());
  }
}

class ZodiacIcon extends StatelessWidget {
  const ZodiacIcon({super.key});

  @override
  Widget build(BuildContext context) {
    return const CustomPaint(size: Size(34, 34), painter: _ZodiacPainter());
  }
}

class _FestivalPainter extends CustomPainter {
  const _FestivalPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 64, size.height / 64);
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
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _TermPainter extends CustomPainter {
  const _TermPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 64, size.height / 64);
    canvas.drawCircle(const Offset(32, 28), 13, Paint()..color = const Color(0xFFE0B84A));
    canvas.drawCircle(const Offset(32, 28), 8, Paint()..color = const Color(0xFFF3D37A));
    final ray = Paint()
      ..color = const Color(0xFF5F7F4A)
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(32, 8), const Offset(32, 14), ray);
    canvas.drawLine(const Offset(32, 42), const Offset(32, 48), ray);
    canvas.drawLine(const Offset(12, 28), const Offset(18, 28), ray);
    canvas.drawLine(const Offset(46, 28), const Offset(52, 28), ray);
    canvas.drawLine(const Offset(17.5, 13.5), const Offset(21.7, 17.7), ray);
    canvas.drawLine(const Offset(42.3, 38.3), const Offset(46.5, 42.5), ray);
    canvas.drawLine(const Offset(46.5, 13.5), const Offset(42.3, 17.7), ray);
    canvas.drawLine(const Offset(21.7, 38.3), const Offset(17.5, 42.5), ray);
    canvas.drawPath(
      Path()
        ..moveTo(10, 52)
        ..cubicTo(17, 47, 24, 47, 32, 52)
        ..cubicTo(40, 57, 47, 57, 54, 52),
      Paint()
        ..color = const Color(0xFF6E8F58)
        ..strokeWidth = 2.4
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
    final snow = Paint()..color = const Color(0xFF8AA8C4);
    canvas.drawCircle(const Offset(13, 20), 1.7, snow);
    canvas.drawCircle(const Offset(51, 17), 1.5, snow);
    canvas.drawCircle(const Offset(53, 40), 1.6, snow);
    canvas.drawCircle(const Offset(11, 38), 1.4, snow);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ZodiacPainter extends CustomPainter {
  const _ZodiacPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 64, size.height / 64);
    final body = Path()
      ..moveTo(16, 30)
      ..cubicTo(17, 22, 23, 16, 31, 15)
      ..cubicTo(32.5, 10.5, 36.5, 8, 41, 8.8)
      ..cubicTo(42.2, 12, 40, 15.2, 37.6, 17)
      ..cubicTo(43, 17.8, 47.2, 22, 48, 27.2)
      ..cubicTo(52.2, 28, 56.2, 31.8, 56.2, 36.6)
      ..cubicTo(56.2, 39.8, 54, 42.2, 51, 43)
      ..lineTo(48, 52)
      ..cubicTo(47.2, 55.4, 44.2, 57.4, 40.8, 57.4)
      ..lineTo(37.6, 57.4)
      ..lineTo(39.8, 48.8)
      ..lineTo(27.2, 48.8)
      ..lineTo(25, 57.4)
      ..lineTo(19.6, 57.4)
      ..lineTo(21.8, 47.8)
      ..cubicTo(17.2, 45.4, 14, 41, 14, 35.6)
      ..cubicTo(14, 33.6, 14.6, 31.8, 16, 30)
      ..close();
    canvas.drawPath(body, Paint()..color = const Color(0xFFB07E32));
    canvas.drawPath(
      Path()
        ..moveTo(41.5, 8.8)
        ..cubicTo(44.9, 8.6, 48.1, 10.8, 49.1, 14)
        ..cubicTo(45.7, 14.2, 42.7, 12.8, 40.7, 10.6)
        ..cubicTo(40.8, 9.6, 41, 9, 41.5, 8.8)
        ..close(),
      Paint()..color = const Color(0xFF7A5820),
    );
    canvas.drawPath(
      Path()
        ..moveTo(21.2, 21.5)
        ..cubicTo(17.6, 17.3, 17.8, 12.7, 21.4, 9.5)
        ..cubicTo(23.6, 12.9, 24.6, 16.7, 23.4, 20.7)
        ..close(),
      Paint()..color = const Color(0xFF7A5820),
    );
    canvas.drawCircle(const Offset(28.5, 26.5), 1.8, Paint()..color = const Color(0xFF2E210E));
    canvas.drawPath(
      Path()
        ..moveTo(47, 37.5)
        ..cubicTo(53.4, 38.1, 57.6, 42.3, 58.6, 47.7)
        ..cubicTo(54.2, 46.5, 50.2, 44.3, 47, 41.1)
        ..close(),
      Paint()..color = const Color(0xFFC9A15A),
    );
    canvas.drawPath(
      Path()
        ..moveTo(51.5, 49.5)
        ..cubicTo(54.7, 51.3, 56.7, 54.3, 56.9, 57.7)
        ..cubicTo(52.7, 56.9, 49.5, 54.5, 47.5, 51.3)
        ..close(),
      Paint()..color = const Color(0xFFC9A15A),
    );
    final star = Paint()..color = const Color(0xFF7A5820);
    canvas.drawCircle(const Offset(49, 13), 1.5, star);
    canvas.drawCircle(const Offset(55.5, 17.5), 1.5, star);
    canvas.drawCircle(const Offset(58.5, 24), 1.5, star);
    canvas.drawCircle(const Offset(53, 28.5), 1.5, star);
    canvas.drawPath(
      Path()
        ..moveTo(49, 13)
        ..lineTo(55.5, 17.5)
        ..lineTo(58.5, 24)
        ..lineTo(53, 28.5),
      Paint()
        ..color = const Color(0xFF7A5820)
        ..strokeWidth = 1.3
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
