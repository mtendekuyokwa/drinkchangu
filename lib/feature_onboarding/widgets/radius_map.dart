import 'package:flutter/material.dart';

import '../../constants/app_theme.dart';
import '../../constants/strings.dart';

/// A drawn street grid with you in the middle and the search radius around
/// you. Purely illustrative: no real map tiles, no real position.
class RadiusMap extends StatelessWidget {
  const RadiusMap({super.key, required this.radiusKm});

  final int radiusKm;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: SizedBox(
        height: 196,
        child: Stack(
          children: [
            const Positioned.fill(
              child: CustomPaint(painter: _StreetsPainter()),
            ),
            Positioned(
              left: 16,
              top: 16,
              child: Container(
                height: 30,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: AppTheme.ink,
                  borderRadius: BorderRadius.circular(15),
                ),
                alignment: Alignment.center,
                child: Text(
                  Strings.radiusAround(radiusKm),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.card,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StreetsPainter extends CustomPainter {
  const _StreetsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = AppTheme.card);
    final street = Paint()
      ..color = const Color(0xFFEDEDE9)
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round;
    for (final x in [0.12, 0.38, 0.7, 0.92]) {
      canvas.drawLine(
        Offset(size.width * x, 0),
        Offset(size.width * (x - 0.08), size.height),
        street,
      );
    }
    for (final y in [0.22, 0.55, 0.85]) {
      canvas.drawLine(
        Offset(0, size.height * y),
        Offset(size.width, size.height * (y + 0.06)),
        street,
      );
    }
    final centre = Offset(size.width / 2, size.height * 0.56);
    canvas.drawCircle(
      centre,
      size.height * 0.4,
      Paint()..color = AppTheme.lime.withValues(alpha: 0.35),
    );
    canvas.drawCircle(
      centre,
      size.height * 0.4,
      Paint()
        ..color = AppTheme.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    canvas.drawCircle(centre, 11, Paint()..color = AppTheme.card);
    canvas.drawCircle(centre, 7, Paint()..color = AppTheme.ink);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
