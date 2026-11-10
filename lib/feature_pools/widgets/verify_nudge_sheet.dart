import 'package:flutter/material.dart';

import '../../common/functions/format.dart';
import '../../common/widgets/avatar.dart';
import '../../common/widgets/headline.dart';
import '../../common/widgets/ink_button.dart';
import '../../constants/app_sizes.dart';
import '../../constants/app_theme.dart';
import '../../constants/strings.dart';
import '../models/pool_card.dart';

enum VerifyChoice { verify, joinAnyway }

/// Shown when an unverified person goes to join. For a verified-only pool
/// the only way in is to verify.
Future<VerifyChoice?> showVerifyNudge(
  BuildContext context, {
  required PoolCard card,
}) {
  return showModalBottomSheet<VerifyChoice>(
    context: context,
    isScrollControlled: true,
    builder: (context) => _VerifyNudge(card: card),
  );
}

class _VerifyNudge extends StatelessWidget {
  const _VerifyNudge({required this.card});

  final PoolCard card;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSizes.gutter,
          0,
          AppSizes.gutter,
          16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              Strings.joiningPool(card.title, whenLabel(card.meetupAt)),
              style: const TextStyle(fontSize: 13, color: AppTheme.muted),
            ),
            const SizedBox(height: 8),
            card.locked
                ? const Headline(
                    light: Strings.verifiedOnlyLight,
                    bold: Strings.verifiedOnlyBold,
                    size: 34,
                  )
                : const Headline(
                    light: Strings.joinAs,
                    bold: Strings.verifiedQ,
                    size: 34,
                  ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.card,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Row(
                children: [
                  AvatarStack(
                    people: [
                      for (final p in card.crew.take(3)) (p.name, p.photoUrl),
                    ],
                    size: 34,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      card.locked
                          ? Strings.lockedBody
                          : Strings.verifiedInPool(
                              card.people.verifiedCount,
                              card.people.count,
                            ),
                      style: const TextStyle(fontSize: 13, height: 1.35),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            for (final perk in const [
              Strings.perkFirst,
              Strings.perkVerifiedPools,
              Strings.perkQuick,
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      decoration: const BoxDecoration(
                        color: AppTheme.lime,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.check_rounded, size: 15),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(perk, style: const TextStyle(fontSize: 14)),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 10),
            InkButton(
              label: Strings.verifyThenJoin,
              subtitle: Strings.spotHeld,
              icon: Icons.verified_rounded,
              onPressed: () => Navigator.pop(context, VerifyChoice.verify),
            ),
            if (!card.locked)
              Center(
                child: TextButton(
                  onPressed: () =>
                      Navigator.pop(context, VerifyChoice.joinAnyway),
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.muted,
                    minimumSize: const Size(48, 48),
                  ),
                  child: const Text(
                    Strings.joinAnyway,
                    style: TextStyle(decoration: TextDecoration.underline),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
