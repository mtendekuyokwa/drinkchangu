import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../constants/app_images.dart';
import '../models/drink_category.dart';

/// One of the hand-drawn glasses. [hero] picks the big drawing that breaks
/// out of a pool card.
class DrinkIcon extends StatelessWidget {
  const DrinkIcon(
    this.category, {
    super.key,
    this.height = 64,
    this.hero = false,
  });

  final DrinkCategory category;
  final double height;
  final bool hero;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      hero ? AppImages.drinkHero(category) : AppImages.drinkIcon(category),
      height: height,
      semanticsLabel: category.label,
    );
  }
}
