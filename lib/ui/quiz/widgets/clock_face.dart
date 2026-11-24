import 'package:material_ui/material_ui.dart';

import 'dart:math' as math;

/// 아날로그 시계 그림.
///
/// 이미지가 아니라 그림인 이유는 5분 단위 144가지 상태를 전부 이미지로
/// 들고 있을 수 없어서다. 시침은 분에 따라 조금씩 움직인다 — 3시 55분에
/// 시침이 3에 정확히 붙어 있으면 실제 시계와 달라 오히려 혼란스럽다.
class ClockFace extends StatelessWidget {
  const ClockFace({
    super.key,
    required this.hour,
    required this.minute,
    this.size = 260,
  });

  final int hour;
  final int minute;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _ClockPainter(
          hour: hour,
          minute: minute,
          dial: scheme.surface,
          ink: scheme.onSurface,
          accent: scheme.primary,
        ),
      ),
    );
  }
}

class _ClockPainter extends CustomPainter {
  const _ClockPainter({
    required this.hour,
    required this.minute,
    required this.dial,
    required this.ink,
    required this.accent,
  });

  final int hour;
  final int minute;
  final Color dial;
  final Color ink;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;

    canvas.drawCircle(center, radius - 2, Paint()..color = dial);
    canvas.drawCircle(
      center,
      radius - 2,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = ink,
    );

    _drawTicks(canvas, center, radius);
    _drawNumbers(canvas, center, radius);

    // 시침: 한 시간에 30도, 그 안에서 분만큼 더 간다.
    _drawHand(canvas, center, ((hour % 12) + minute / 60) * 30, radius * 0.5,
        10, ink);

    // 분침: 1분에 6도.
    _drawHand(canvas, center, minute * 6.0, radius * 0.78, 6, accent);

    canvas.drawCircle(center, 8, Paint()..color = ink);
  }

  void _drawTicks(Canvas canvas, Offset center, double radius) {
    final paint = Paint()..color = ink;

    for (var i = 0; i < 60; i++) {
      final isHour = i % 5 == 0;
      final angle = i * 6 * math.pi / 180 - math.pi / 2;
      final outer = radius - 10;
      final inner = outer - (isHour ? 18.0 : 8.0);

      paint.strokeWidth = isHour ? 4 : 2;
      canvas.drawLine(
        center + Offset(math.cos(angle) * inner, math.sin(angle) * inner),
        center + Offset(math.cos(angle) * outer, math.sin(angle) * outer),
        paint,
      );
    }
  }

  void _drawNumbers(Canvas canvas, Offset center, double radius) {
    for (var n = 1; n <= 12; n++) {
      final angle = n * 30 * math.pi / 180 - math.pi / 2;
      final painter = TextPainter(
        text: TextSpan(
          text: '$n',
          style: TextStyle(
            color: ink,
            fontSize: radius * 0.18,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      final distance = radius - 44;
      final offset = center +
          Offset(math.cos(angle) * distance, math.sin(angle) * distance) -
          Offset(painter.width / 2, painter.height / 2);

      painter.paint(canvas, offset);
    }
  }

  void _drawHand(Canvas canvas, Offset center, double degrees, double length,
      double width, Color color) {
    final angle = degrees * math.pi / 180 - math.pi / 2;

    canvas.drawLine(
      center,
      center + Offset(math.cos(angle) * length, math.sin(angle) * length),
      Paint()
        ..color = color
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_ClockPainter old) =>
      old.hour != hour ||
      old.minute != minute ||
      old.ink != ink ||
      old.accent != accent ||
      old.dial != dial;
}
