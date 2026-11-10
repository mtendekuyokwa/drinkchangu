import 'package:flutter/material.dart';

import '../../constants/app_theme.dart';

/// "Drink" light, "changu" bold.
class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.size = 17});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        style: TextStyle(
          fontSize: size,
          fontWeight: FontWeight.w300,
          letterSpacing: -0.4,
          color: AppTheme.ink,
        ),
        children: const [
          TextSpan(text: 'Drink'),
          TextSpan(
            text: 'changu',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
