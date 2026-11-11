import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/headline.dart';
import '../../common/widgets/ink_button.dart';
import '../../common/widgets/step_header.dart';
import '../../common/widgets/sticker.dart';
import '../../constants/app_sizes.dart';
import '../../constants/app_theme.dart';
import '../../constants/strings.dart';
import '../functions/age_from.dart';
import '../providers/onboarding_provider.dart';
import '../widgets/date_part_field.dart';

class BirthdayStep extends StatefulWidget {
  const BirthdayStep({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  State<BirthdayStep> createState() => _BirthdayStepState();
}

class _BirthdayStepState extends State<BirthdayStep> {
  late final TextEditingController _day;
  late final TextEditingController _month;
  late final TextEditingController _year;
  final _monthFocus = FocusNode();
  final _yearFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    final dob = context.read<OnboardingProvider>().draft.dateOfBirth;
    String two(int n) => n.toString().padLeft(2, '0');
    _day = TextEditingController(text: dob == null ? '' : two(dob.day));
    _month = TextEditingController(text: dob == null ? '' : two(dob.month));
    _year = TextEditingController(text: dob == null ? '' : '${dob.year}');
  }

  @override
  void dispose() {
    _day.dispose();
    _month.dispose();
    _year.dispose();
    _monthFocus.dispose();
    _yearFocus.dispose();
    super.dispose();
  }

  void _changed() {
    context.read<OnboardingProvider>().setBirthday(
      dateFromParts(_day.text, _month.text, _year.text),
    );
  }

  @override
  Widget build(BuildContext context) {
    final onboarding = context.watch<OnboardingProvider>();
    final dob = onboarding.draft.dateOfBirth;
    final complete =
        _day.text.isNotEmpty &&
        _month.text.isNotEmpty &&
        _year.text.length == 4;
    final age = dob == null ? null : ageOn(dob, DateTime.now());
    final oldEnough = age != null && age >= AppSizes.minimumAge && age < 120;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StepHeader(
          step: 1,
          total: OnboardingProvider.steps,
          onBack: widget.onBack,
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: AppSizes.gutter),
            children: [
              const SizedBox(height: 40),
              const Headline(
                light: Strings.birthdayLight,
                bold: Strings.birthdayBold,
              ),
              const SizedBox(height: 12),
              const Text(
                Strings.birthdayBody,
                style: TextStyle(
                  fontSize: 15,
                  height: 1.4,
                  color: AppTheme.muted,
                ),
              ),
              const SizedBox(height: 34),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 2,
                    child: DatePartField(
                      label: Strings.day,
                      controller: _day,
                      maxLength: 2,
                      autofocus: true,
                      onChanged: (v) {
                        _changed();
                        if (v.length == 2) _monthFocus.requestFocus();
                      },
                    ),
                  ),
                  const SizedBox(width: AppSizes.gap),
                  Expanded(
                    flex: 2,
                    child: DatePartField(
                      label: Strings.month,
                      controller: _month,
                      focusNode: _monthFocus,
                      maxLength: 2,
                      onChanged: (v) {
                        _changed();
                        if (v.length == 2) _yearFocus.requestFocus();
                      },
                    ),
                  ),
                  const SizedBox(width: AppSizes.gap),
                  Expanded(
                    flex: 3,
                    child: DatePartField(
                      label: Strings.year,
                      controller: _year,
                      focusNode: _yearFocus,
                      maxLength: 4,
                      textInputAction: TextInputAction.done,
                      onChanged: (v) {
                        _changed();
                        if (v.length == 4) FocusScope.of(context).unfocus();
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Align(
                alignment: Alignment.centerLeft,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: !complete
                      ? const SizedBox(height: 34)
                      : dob == null
                      ? const Sticker(
                          Strings.notADate,
                          color: AppTheme.card,
                          degrees: -3,
                          fontSize: 14,
                        )
                      : oldEnough
                      ? Sticker(
                          Strings.ageWelcome(age),
                          degrees: -3,
                          fontSize: 14,
                        )
                      : const Sticker(
                          Strings.underAge,
                          color: AppTheme.butter,
                          degrees: -3,
                          fontSize: 14,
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
          child: Column(
            children: [
              const Text(
                Strings.termsNote,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: AppTheme.muted,
                ),
              ),
              const SizedBox(height: 14),
              InkButton(
                label: Strings.continueLabel,
                // Your birthday decides; continuing is agreeing to the terms.
                onPressed: oldEnough
                    ? () {
                        HapticFeedback.selectionClick();
                        onboarding.setAcceptedTerms(true);
                        onboarding.next();
                      }
                    : null,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
