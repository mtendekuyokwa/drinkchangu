import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/load_error.dart';
import '../../feature_checkin/screens/checkin_screen.dart';
import '../../constants/app_sizes.dart';
import '../../constants/app_theme.dart';
import '../../constants/strings.dart';
import '../models/app_notification.dart';
import '../providers/notifications_provider.dart';

/// "What's pouring": alerts, newest first. The newest unread drink alert
/// gets the big black card.
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key, required this.onOpenPool});

  final void Function(String poolId) onOpenPool;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NotificationsProvider>();
    final page = provider.page;
    if (page == null) {
      return provider.error != null
          ? LoadError(message: provider.error!, onRetry: provider.load)
          : const Center(child: CircularProgressIndicator(color: AppTheme.ink));
    }
    final now = DateTime.now();
    final hero = page.items.where((n) => n.isDrinkAlert && !n.read).firstOrNull;
    final rest = [
      for (final n in page.items)
        if (n != hero) n,
    ];
    final startOfDay = DateTime(now.year, now.month, now.day);
    final groups = <String, List<AppNotification>>{
      Strings.now: [
        for (final n in rest)
          if (now.difference(n.createdAt).inMinutes < 60) n,
      ],
      Strings.earlierToday: [
        for (final n in rest)
          if (now.difference(n.createdAt).inMinutes >= 60 &&
              n.createdAt.toLocal().isAfter(startOfDay))
            n,
      ],
      Strings.older: [
        for (final n in rest)
          if (!n.createdAt.toLocal().isAfter(startOfDay)) n,
      ],
    };

    void open(AppNotification n) {
      provider.markRead(n);
      if (n.type == 'CHECKIN_PROMPT' && n.poolId != null) {
        CheckinScreen.open(context, poolId: n.poolId!);
      } else if (n.poolId != null) {
        onOpenPool(n.poolId!);
      }
    }

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: AppTheme.ink,
        onRefresh: provider.load,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            AppSizes.gutter,
            AppSizes.section,
            AppSizes.gutter,
            AppSizes.navClearance + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text.rich(
                    TextSpan(
                      style: TextStyle(
                        fontSize: 40,
                        height: 1.05,
                        letterSpacing: -1.5,
                        fontWeight: FontWeight.w300,
                        color: AppTheme.soft,
                      ),
                      children: [
                        TextSpan(text: '${Strings.whats}\n'),
                        TextSpan(
                          text: Strings.pouring,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppTheme.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (page.unread > 0)
                  TextButton(
                    onPressed: provider.markAllRead,
                    style: TextButton.styleFrom(foregroundColor: AppTheme.ink),
                    child: const Text(
                      Strings.markAllRead,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            if (page.items.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 30),
                child: Text(
                  Strings.nothingYet,
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.4,
                    color: AppTheme.muted,
                  ),
                ),
              ),
            if (hero != null) ...[
              _HeroAlert(n: hero, now: now, onTap: () => open(hero)),
              const SizedBox(height: 14),
            ],
            for (final MapEntry(key: label, value: items) in groups.entries)
              if (items.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 8, bottom: 8),
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.muted,
                    ),
                  ),
                ),
                Material(
                  color: AppTheme.card,
                  borderRadius: BorderRadius.circular(26),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      for (final (i, n) in items.indexed) ...[
                        if (i > 0)
                          const Divider(
                            height: 1,
                            indent: 64,
                            color: Color(0xFFEFEFEC),
                          ),
                        _Row(n: n, now: now, onTap: () => open(n)),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
            const SizedBox(height: 10),
            Center(
              child: Text(
                Strings.drinkAlertsToday(page.alertsToday, page.alertLimit),
                style: const TextStyle(fontSize: 12, color: AppTheme.muted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

IconData _iconFor(String type) => switch (type) {
  'DRINK_ALERT' => Icons.local_bar_rounded,
  'POOL_JOINED' => Icons.person_add_alt_1_rounded,
  'POOL_FUNDED' => Icons.celebration_rounded,
  'POOL_STOPPED' || 'POOL_REMOVED' => Icons.block_rounded,
  'POOL_INVITE' => Icons.mail_outline_rounded,
  'CHAT_MESSAGE' => Icons.chat_bubble_outline_rounded,
  'MEETUP_REMINDER' || 'LEAVE_CUTOFF' => Icons.schedule_rounded,
  'CHECKIN_PROMPT' => Icons.star_outline_rounded,
  'VERIFICATION_RESULT' => Icons.verified_outlined,
  'ROUND_SUGGESTED' => Icons.add_circle_outline_rounded,
  _ => Icons.notifications_none_rounded,
};

class _HeroAlert extends StatelessWidget {
  const _HeroAlert({required this.n, required this.now, required this.onTap});

  final AppNotification n;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.ink,
      borderRadius: BorderRadius.circular(28),
      child: InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppTheme.lime,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.local_bar_rounded, size: 28),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      n.title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.card,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      n.body,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.onInkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                Strings.ago(now.difference(n.createdAt)),
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.onInkMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.n, required this.now, required this.onTap});

  final AppNotification n;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: n.read ? AppTheme.canvas : AppTheme.lime,
                shape: BoxShape.circle,
              ),
              child: Icon(_iconFor(n.type), size: 18),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    n.title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: n.read ? FontWeight.w500 : FontWeight.w700,
                    ),
                  ),
                  if (n.body.isNotEmpty)
                    Text(
                      n.body,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.35,
                        color: AppTheme.muted,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              Strings.ago(now.difference(n.createdAt)),
              style: const TextStyle(fontSize: 12, color: AppTheme.muted),
            ),
          ],
        ),
      ),
    );
  }
}
