import 'package:flutter/material.dart';

import '../models/drink_category.dart';

/// The goblet from the pool designs, filled to [fraction] with the drink's
/// colour. The level eases up whenever [fraction] changes.
class FillGlass extends StatelessWidget {
  const FillGlass({
    super.key,
    required this.fraction,
    required this.category,
    this.height = 300,
  });

  final double fraction;
  final DrinkCategory category;
  final double height;

  static Color liquidFor(DrinkCategory category) => switch (category) {
    DrinkCategory.gin => const Color(0xFFCFEAA6),
    DrinkCategory.beer => const Color(0xFFF0B33F),
    DrinkCategory.whisky => const Color(0xFFE2A04A),
    DrinkCategory.wine => const Color(0xFF8E1B3A),
    DrinkCategory.vodka => const Color(0xFFCFE3F5),
    DrinkCategory.brandy => const Color(0xFFB5651D),
    DrinkCategory.other => const Color(0xFFCFEAA6),
  };

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: 'Glass ${(fraction * 100).round()} percent full',
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: fraction.clamp(0, 1)),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (context, value, _) => CustomPaint(
          size: Size(height * 200 / 280, height),
          painter: _GlassPainter(value, liquidFor(category)),
        ),
      ),
    );
  }
}

class _GlassPainter extends CustomPainter {
  _GlassPainter(this.fill, this.liquid);

  final double fill;
  final Color liquid;

  static const _line = Color(0xFFCBCBC4);

  @override
  void paint(Canvas canvas, Size size) {
    // Drawn in the design's 200 x 280 viewBox.
    canvas.scale(size.width / 200, size.height / 280);
    final fillPaint = Paint();

    // Shadow, base and stem.
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(100, 270), width: 108, height: 14),
      fillPaint..color = const Color(0x120E0E0E),
    );
    final base = Rect.fromCenter(
      center: const Offset(100, 262),
      width: 88,
      height: 14,
    );
    canvas.drawOval(base, fillPaint..color = const Color(0xFFEDEDEA));
    canvas.drawOval(
      base,
      Paint()
        ..color = _line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(97, 164, 6, 96),
        const Radius.circular(3),
      ),
      fillPaint..color = const Color(0xFFE4E4DF),
    );

    final bowl = Path()
      ..moveTo(36, 36)
      ..cubicTo(36, 118, 68, 162, 100, 165)
      ..cubicTo(132, 162, 164, 118, 164, 36)
      ..close();

    // Liquid: everything in the bowl below the level.
    if (fill > 0) {
      const top = 44.0;
      const bottom = 165.0;
      final level = bottom - (bottom - top) * fill;
      canvas.save();
      canvas.clipPath(bowl);
      canvas.drawRect(
        Rect.fromLTRB(0, level, 200, 280),
        fillPaint..color = liquid,
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset(100, level), width: 200, height: 9),
        fillPaint..color = Color.lerp(liquid, Colors.white, 0.45)!,
      );
      // Ice.
      if (fill > 0.25) {
        canvas.save();
        canvas.translate(78, level + 18);
        canvas.rotate(-0.2);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(-16, -16, 30, 30),
            const Radius.circular(7),
          ),
          fillPaint..color = Colors.white.withValues(alpha: 0.6),
        );
        canvas.restore();
      }
      canvas.restore();
    }

    canvas.drawPath(
      bowl,
      fillPaint..color = Colors.white.withValues(alpha: 0.2),
    );
    canvas.drawPath(
      bowl,
      Paint()
        ..color = _line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(100, 36), width: 128, height: 14),
      Paint()
        ..color = _line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    // Shine.
    canvas.drawPath(
      Path()
        ..moveTo(50, 54)
        ..cubicTo(50, 100, 62, 128, 80, 146),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_GlassPainter old) =>
      old.fill != fill || old.liquid != liquid;
}
