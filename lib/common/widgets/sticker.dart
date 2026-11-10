import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../constants/app_theme.dart';

/// A tilted label stuck onto a card ("72% full", "You're 28. Welcome in.").
class Sticker extends StatelessWidget {
  const Sticker(
    this.text, {
    super.key,
    this.color = AppTheme.lime,
    this.textColor = AppTheme.ink,
    this.degrees = -4,
    this.fontSize = 13,
  });

  final String text;
  final Color color;
  final Color textColor;
  final double degrees;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: degrees * math.pi / 180,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
            color: textColor,
          ),
        ),
      ),
    );
  }
}
