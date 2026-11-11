import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../common/functions/format.dart';
import '../../common/widgets/avatar.dart';
import '../../common/widgets/circle_icon_button.dart';
import '../../common/widgets/fill_glass.dart';
import '../../common/widgets/ink_button.dart';
import '../../common/widgets/sticker.dart';
import '../../constants/app_sizes.dart';
import '../../constants/app_theme.dart';
import '../../constants/strings.dart';
import '../../feature_chat/screens/chat_screen.dart';
import '../models/pool_detail.dart';

/// "Glass full!": the moment pledges cover the bottle.
class FundedScreen extends StatelessWidget {
  const FundedScreen({super.key, required this.pool});

  final PoolDetail pool;

  static Future<void> open(BuildContext context, {required PoolDetail pool}) {
    return Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 380),
        pageBuilder: (_, _, _) => FundedScreen(pool: pool),
        transitionsBuilder: (_, animation, _, child) => FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween(begin: 1.06, end: 1.0).animate(
              CurvedAnimation(parent: animation, curve: Curves.easeOut),
            ),
            child: child,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final card = pool.card;
    final plan = card.meetsWhereItBuys
        ? Strings.payAtTill
        : Strings.payThenOn(
            card.meetName ?? pool.privateAddress ?? Strings.privatePlace,
          );
    return Scaffold(
      backgroundColor: AppTheme.lime,
      body: Stack(
        children: [
          const Positioned.fill(
            child: IgnorePointer(child: CustomPaint(painter: _Confetti())),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.gutter),
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.centerRight,
                    child: Padding(
                      padding: const EdgeInsets.only(top: AppSizes.section),
                      child: CircleIconButton(
                        icon: Icons.close_rounded,
                        tooltip: Strings.close,
                        onPressed: () => Navigator.pop(context),
                      ),
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      children: [
                        Center(
                          child: FillGlass(
                            fraction: 1,
                            category: card.category,
                            height: 230,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Center(
                          child: Sticker(
                            Strings.funded,
                            color: AppTheme.ink,
                            textColor: AppTheme.lime,
                            degrees: -4,
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Center(
                          child: Text.rich(
                            TextSpan(
                              style: TextStyle(
                                fontSize: 52,
                                height: 1,
                                letterSpacing: -2,
                                fontWeight: FontWeight.w300,
                              ),
                              children: [
                                TextSpan(text: '${Strings.glass} '),
                                TextSpan(
                                  text: Strings.fullBang,
                                  style: TextStyle(fontWeight: FontWeight.w800),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          Strings.fundedBody(
                            mwk(card.pledgedMwk),
                            card.people.count,
                            card.title,
                          ),
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 15, height: 1.4),
                        ),
                        const SizedBox(height: 20),
                        Center(
                          child: AvatarStack(
                            people: [
                              for (final m in pool.members)
                                (m.person.name, m.person.photoUrl),
                            ],
                            size: 44,
                          ),
                        ),
                        const SizedBox(height: 22),
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: AppTheme.card,
                            borderRadius: BorderRadius.circular(26),
                          ),
                          child: Row(
                            children: [
                              Text(
                                clock(card.meetupAt),
                                style: const TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.8,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      Strings.meetAt(card.buyAt.name),
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      plan,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: AppTheme.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16, top: 12),
                    child: InkButton(
                      label: Strings.openChat,
                      icon: Icons.chat_bubble_outline_rounded,
                      onPressed: () => ChatScreen.openFor(context, pool.card),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Scattered black and white confetti, the same every time.
class _Confetti extends CustomPainter {
  const _Confetti();

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(7);
    final paint = Paint();
    for (var i = 0; i < 34; i++) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height * 0.3;
      paint.color = (i % 3 == 0 ? AppTheme.card : AppTheme.ink).withValues(
        alpha: 0.85,
      );
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(random.nextDouble() * math.pi);
      if (i.isEven) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(-5, -2, 10, 4),
            const Radius.circular(2),
          ),
          paint,
        );
      } else {
        canvas.drawCircle(Offset.zero, 2.6, paint);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
