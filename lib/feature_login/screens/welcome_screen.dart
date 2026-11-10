import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/models/drink_category.dart';
import '../../common/widgets/drink_icon.dart';
import '../../common/widgets/ink_button.dart';
import '../../common/widgets/load_error.dart';
import '../../common/widgets/sticker.dart';
import '../../constants/app_sizes.dart';
import '../../constants/app_theme.dart';
import '../../constants/strings.dart';
import '../providers/session_provider.dart';
import '../widgets/wordmark.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  Future<void> _signIn() async {
    final session = context.read<SessionProvider>();
    await session.signIn();
    if (!mounted) return;
    final error = session.error;
    if (error != null) showSnack(context, error);
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.select<SessionProvider, bool>((s) => s.busy);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSizes.gutter),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 22),
              Row(
                children: [
                  const Wordmark(),
                  const Spacer(),
                  Container(
                    height: 28,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppTheme.ink),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      Strings.adultsOnly,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 26),
              const Expanded(child: _Collage()),
              const SizedBox(height: 26),
              Text.rich(
                const TextSpan(
                  style: TextStyle(
                    fontSize: 44,
                    height: 1,
                    letterSpacing: -1.8,
                    fontWeight: FontWeight.w300,
                    color: AppTheme.soft,
                  ),
                  children: [
                    TextSpan(text: '${Strings.welcomeLight}\n'),
                    TextSpan(
                      text: Strings.welcomeBold,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppTheme.ink,
                      ),
                    ),
                  ],
                ),
                semanticsLabel:
                    '${Strings.welcomeLight} ${Strings.welcomeBold}',
              ),
              const SizedBox(height: 14),
              const Text(
                Strings.welcomeBody,
                style: TextStyle(
                  fontSize: 15,
                  height: 1.4,
                  color: AppTheme.muted,
                ),
              ),
              const SizedBox(height: 22),
              InkButton(
                label: Strings.continueWithGoogle,
                busy: busy,
                onPressed: _signIn,
                leading: Container(
                  width: 46,
                  height: 46,
                  decoration: const BoxDecoration(
                    color: AppTheme.card,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: const Text(
                    'G',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Center(
                child: Text(
                  Strings.adultsOnlyNote,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: AppTheme.muted),
                ),
              ),
              const SizedBox(height: 18),
            ],
          ),
        ),
      ),
    );
  }
}

/// Three drawn drinks on a white card, with stickers.
class _Collage extends StatelessWidget {
  const _Collage();

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.card,
          borderRadius: BorderRadius.circular(36),
        ),
        child: LayoutBuilder(
          builder: (context, box) {
            final h = box.maxHeight;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: box.maxWidth * 0.02,
                  bottom: h * 0.08,
                  child: DrinkIcon(
                    DrinkCategory.beer,
                    hero: true,
                    height: h * 0.62,
                  ),
                ),
                Positioned(
                  right: box.maxWidth * 0.0,
                  bottom: h * 0.16,
                  child: DrinkIcon(
                    DrinkCategory.whisky,
                    hero: true,
                    height: h * 0.5,
                  ),
                ),
                Positioned(
                  left: box.maxWidth * 0.26,
                  top: h * 0.05,
                  child: DrinkIcon(
                    DrinkCategory.gin,
                    hero: true,
                    height: h * 0.66,
                  ),
                ),
                const Positioned(
                  left: 18,
                  top: 40,
                  child: Sticker(Strings.welcomeStickerPools, degrees: -9),
                ),
                const Positioned(
                  right: 16,
                  top: 120,
                  child: Sticker(
                    Strings.welcomeStickerChipIn,
                    color: AppTheme.butter,
                    degrees: 8,
                  ),
                ),
                Positioned(
                  left: box.maxWidth * 0.33,
                  bottom: 26,
                  child: const Sticker(
                    Strings.welcomeStickerDrinks,
                    color: AppTheme.ink,
                    textColor: AppTheme.card,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
