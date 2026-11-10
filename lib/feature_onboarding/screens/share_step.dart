import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/models/budget.dart';
import '../../common/widgets/headline.dart';
import '../../common/widgets/ink_button.dart';
import '../../common/widgets/load_error.dart';
import '../../common/widgets/step_header.dart';
import '../../constants/app_sizes.dart';
import '../../constants/app_theme.dart';
import '../../constants/strings.dart';
import '../../feature_login/providers/session_provider.dart';
import '../providers/onboarding_provider.dart';
import '../widgets/budget_option.dart';
import '../widgets/radius_map.dart';

class ShareStep extends StatelessWidget {
  const ShareStep({super.key, required this.onBack});

  final VoidCallback onBack;

  Future<void> _finish(BuildContext context) async {
    final result = await context.read<OnboardingProvider>().finish();
    if (!context.mounted) return;
    final me = result.me;
    if (me != null) {
      context.read<SessionProvider>().setMe(me);
    } else {
      showSnack(context, result.error ?? Strings.somethingWentWrong);
    }
  }

  @override
  Widget build(BuildContext context) {
    final onboarding = context.watch<OnboardingProvider>();
    final budget = onboarding.draft.budget;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StepHeader(
          step: 3,
          total: OnboardingProvider.steps,
          onBack: onboarding.busy ? null : onBack,
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: AppSizes.gutter),
            children: [
              const SizedBox(height: 30),
              const Headline(
                light: Strings.shareLight,
                bold: Strings.shareBold,
              ),
              const SizedBox(height: 10),
              const Text(
                Strings.shareBody,
                style: TextStyle(
                  fontSize: 15,
                  height: 1.4,
                  color: AppTheme.muted,
                ),
              ),
              const SizedBox(height: 22),
              for (final option in Budget.values) ...[
                BudgetOption(
                  budget: option,
                  selected: option == budget,
                  onTap: () => onboarding.setBudget(option),
                ),
                const SizedBox(height: 8),
              ],
              const SizedBox(height: 14),
              const RadiusMap(radiusKm: 5),
              const Padding(
                padding: EdgeInsets.fromLTRB(4, 12, 4, 20),
                child: Text(
                  Strings.locationPrivacy,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: AppTheme.muted,
                  ),
                ),
              ),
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
            label: budget == null
                ? Strings.pickABudget
                : Strings.allowLocationAndStart,
            busy: onboarding.busy,
            onPressed: budget == null ? null : () => _finish(context),
          ),
        ),
      ],
    );
  }
}
