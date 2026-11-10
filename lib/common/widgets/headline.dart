import 'package:flutter/material.dart';

import '../../constants/app_theme.dart';

/// The two-weight headline: a light grey line, then a bold ink line
/// ("When's your / birthday?").
class Headline extends StatelessWidget {
  const Headline({
    super.key,
    required this.light,
    required this.bold,
    this.size = 40,
    this.boldFirst = false,
  });

  final String light;
  final String bold;
  final double size;

  /// "Find your round" style: bold word on the first line.
  final bool boldFirst;

  @override
  Widget build(BuildContext context) {
    final base = TextStyle(
      fontSize: size,
      height: 1.05,
      letterSpacing: -size * 0.038,
      fontWeight: FontWeight.w300,
      color: AppTheme.soft,
    );
    const strong = TextStyle(fontWeight: FontWeight.w700, color: AppTheme.ink);
    return Semantics(
      header: true,
      child: Text.rich(
        TextSpan(
          style: base,
          children: boldFirst
              ? [
                  TextSpan(text: bold, style: strong),
                  TextSpan(text: '\n$light'),
                ]
              : [
                  TextSpan(text: '$light\n'),
                  TextSpan(text: bold, style: strong),
                ],
        ),
      ),
    );
  }
}
