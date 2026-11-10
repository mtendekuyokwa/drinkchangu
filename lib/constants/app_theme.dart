import 'package:flutter/material.dart';

import 'app_sizes.dart';
import 'fonts.dart';

/// The editorial lime-and-black look from the approved designs: a warm
/// off-white canvas, white cards, black ink, and lime or butter stickers for
/// the one thing on screen that matters most.
class AppTheme {
  static const Color canvas = Color(0xFFF3F3F1);
  static const Color card = Color(0xFFFFFFFF);
  static const Color ink = Color(0xFF0E0E0E);
  static const Color lime = Color(0xFFC6F36B);
  static const Color limeWash = Color(0xFFE7F6CC);
  static const Color butter = Color(0xFFF6E27A);
  static const Color line = Color(0xFFE2E2DE);
  static const Color track = Color(0xFFDCDCD7);
  static const Color muted = Color(0xFF6E6E6A);

  /// The grey of the light half of a two-weight headline.
  static const Color soft = Color(0xFF7A7A75);

  /// Secondary text on black.
  static const Color onInkMuted = Color(0xFFB5B5AF);
  static const Color danger = Color(0xFFD64545);

  /// Avatar fills for people without a photo, picked by name.
  static const List<Color> avatarFills = [
    Color(0xFFC6F36B),
    Color(0xFFF6E27A),
    Color(0xFFCFE3F5),
    Color(0xFFF5C9C0),
    Color(0xFFE0D4F5),
    Color(0xFFD9EAD3),
  ];

  static ThemeData get light {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: lime,
          brightness: Brightness.light,
        ).copyWith(
          primary: ink,
          onPrimary: card,
          secondary: lime,
          onSecondary: ink,
          surface: canvas,
          onSurface: ink,
          outline: line,
          error: danger,
        );
    final text = ThemeData.light().textTheme.apply(
      fontFamily: Fonts.interTight,
      bodyColor: ink,
      displayColor: ink,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: canvas,
      fontFamily: Fonts.interTight,
      textTheme: text,
      splashFactory: InkSparkle.splashFactory,
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        // Clear of the floating nav and the pool actions bar.
        insetPadding: const EdgeInsets.fromLTRB(
          AppSizes.gutter,
          0,
          AppSizes.gutter,
          100,
        ),
        backgroundColor: ink,
        contentTextStyle: const TextStyle(
          fontFamily: Fonts.interTight,
          color: card,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusPill),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: canvas,
        showDragHandle: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppSizes.radiusCard),
          ),
        ),
      ),
      // Buttons that set their own textStyle replace the theme's, font and
      // all; give them the family here so labels never fall back to Roboto.
      filledButtonTheme: const FilledButtonThemeData(
        style: ButtonStyle(
          textStyle: WidgetStatePropertyAll(
            TextStyle(fontFamily: Fonts.interTight),
          ),
        ),
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: ink,
        selectionColor: limeWash,
        selectionHandleColor: ink,
      ),
    );
  }
}
