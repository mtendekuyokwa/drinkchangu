import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/functions/format.dart';
import '../../common/widgets/avatar.dart';
import '../../constants/app_sizes.dart';
import '../../constants/app_theme.dart';
import '../../constants/strings.dart';
import '../../feature_login/providers/session_provider.dart';
import '../../feature_safety/widgets/member_sheet.dart';
import '../models/pool_detail.dart';

/// Everyone in the pool with what they chipped in. Open seats show as
/// dashed circles.
class CrewGrid extends StatelessWidget {
  const CrewGrid({super.key, required this.pool});

  final PoolDetail pool;

  @override
  Widget build(BuildContext context) {
    final myId = context.select<SessionProvider, String?>((s) => s.me?.id);
    final people = pool.card.people;
    final openSeats = (people.max - pool.members.length).clamp(0, 6);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.gutter,
        26,
        AppSizes.gutter,
        8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Expanded(
                child: Text.rich(
                  TextSpan(
                    style: TextStyle(
                      fontSize: 22,
                      letterSpacing: -0.6,
                      fontWeight: FontWeight.w300,
                      color: AppTheme.soft,
                    ),
                    children: [
                      TextSpan(text: '${Strings.the} '),
                      TextSpan(
                        text: Strings.crew,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppTheme.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Text(
                Strings.crewCount(
                  people.count,
                  people.max,
                  people.verifiedCount,
                ),
                style: const TextStyle(fontSize: 13, color: AppTheme.muted),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 6,
            runSpacing: 12,
            children: [
              for (final m in pool.members)
                _Seat(
                  name: m.person.id == myId ? Strings.you : m.person.firstName,
                  avatar: Avatar(
                    name: m.person.name,
                    photoUrl: m.person.photoUrl,
                    size: 50,
                    ringWidth: 0,
                  ),
                  caption: m.isHost ? Strings.host : mwkShort(m.pledgeMwk),
                  verified: m.person.verified,
                  semantics:
                      '${m.person.name}${m.isHost ? ', ${Strings.host}' : ''}, ${mwk(m.pledgeMwk)} MWK',
                  onTap: m.person.id == myId
                      ? null
                      : () => showMemberSheet(
                          context,
                          member: m,
                          poolId: pool.card.id,
                        ),
                ),
              for (var i = 0; i < openSeats; i++)
                _Seat(
                  name: '',
                  avatar: Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFFCFCFC8),
                        width: 1.5,
                      ),
                    ),
                    child: const Icon(
                      Icons.add_rounded,
                      size: 18,
                      color: Color(0xFFB5B5AF),
                    ),
                  ),
                  caption: '',
                  semantics: Strings.spotsLeft(1),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Seat extends StatelessWidget {
  const _Seat({
    required this.name,
    required this.avatar,
    required this.caption,
    required this.semantics,
    this.verified = false,
    this.onTap,
  });

  final String name;
  final Widget avatar;
  final String caption;
  final String semantics;
  final bool verified;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semantics,
      button: onTap != null,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: 54,
          child: Column(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  avatar,
                  if (verified)
                    Positioned(
                      right: -2,
                      bottom: -2,
                      child: Container(
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          color: AppTheme.ink,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppTheme.canvas, width: 2),
                        ),
                        child: const Icon(
                          Icons.check_rounded,
                          size: 10,
                          color: AppTheme.lime,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                caption,
                style: const TextStyle(fontSize: 11, color: AppTheme.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
