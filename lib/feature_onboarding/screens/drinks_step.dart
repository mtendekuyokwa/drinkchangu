import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/models/drink_category.dart';
import '../../common/widgets/drink_tile.dart';
import '../../common/widgets/headline.dart';
import '../../common/widgets/ink_button.dart';
import '../../common/widgets/step_header.dart';
import '../../constants/app_sizes.dart';
import '../../constants/app_theme.dart';
import '../../constants/strings.dart';
import '../providers/onboarding_provider.dart';
import '../widgets/brand_chips.dart';

class DrinksStep extends StatelessWidget {
  const DrinksStep({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final onboarding = context.watch<OnboardingProvider>();
    final draft = onboarding.draft;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StepHeader(step: 2, total: OnboardingProvider.steps, onBack: onBack),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: AppSizes.gutter),
            children: [
              const SizedBox(height: 30),
              const Headline(
                light: Strings.drinksLight,
                bold: Strings.drinksBold,
              ),
              const SizedBox(height: 10),
              const Text(
                Strings.drinksBody,
                style: TextStyle(
                  fontSize: 15,
                  height: 1.4,
                  color: AppTheme.muted,
                ),
              ),
              const SizedBox(height: 30),
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: AppSizes.gap,
                crossAxisSpacing: AppSizes.gap,
                childAspectRatio: 0.95,
                clipBehavior: Clip.none,
                children: [
                  for (final category in DrinkCategory.pickable)
                    DrinkTile(
                      category: category,
                      selected: draft.categories.contains(category),
                      onTap: () => onboarding.toggleCategory(category),
                    ),
                ],
              ),
              const SizedBox(height: 26),
              const Text.rich(
                TextSpan(
                  text: Strings.brandsPrompt,
                  style: TextStyle(fontSize: 13, color: AppTheme.muted),
                  children: [
                    TextSpan(
                      text: Strings.optional,
                      style: TextStyle(
                        color: AppTheme.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              BrandChips(
                selected: draft.brands,
                onToggle: onboarding.toggleBrand,
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSizes.gutter,
            0,
            AppSizes.gutter,
            18,
          ),
          child: InkButton(
            label: draft.categories.isEmpty
                ? Strings.pickADrink
                : Strings.continueLabel,
            subtitle: draft.categories.isEmpty
                ? null
                : Strings.drinksSummary(
                    draft.categories.length,
                    draft.brands.length,
                  ),
            onPressed: draft.categories.isEmpty ? null : onboarding.next,
          ),
        ),
      ],
    );
  }
}
