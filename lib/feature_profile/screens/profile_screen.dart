import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/functions/app_services.dart';
import '../../common/models/budget.dart';
import '../../common/models/me.dart';
import '../../common/models/verification_status.dart';
import '../../common/widgets/avatar.dart';
import '../../common/widgets/load_error.dart';
import '../../common/widgets/text_prompt.dart';
import '../../constants/app_sizes.dart';
import '../../constants/app_theme.dart';
import '../../constants/strings.dart';
import '../../feature_login/functions/account_api.dart';
import '../../feature_login/providers/session_provider.dart';
import '../functions/blocks_api.dart';
import '../widgets/blocked_people_sheet.dart';
import '../widgets/edit_profile_sheet.dart';

/// You: the badge, your record, your drinks and your settings.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    required this.onVerify,
    required this.onCrews,
  });

  final VoidCallback onVerify;
  final VoidCallback onCrews;

  Future<void> _update(
    BuildContext context,
    Map<String, dynamic> changes,
  ) async {
    final session = context.read<SessionProvider>();
    final result = await AccountApi(context.read<AppServices>().api)
        .update(changes);
    if (!context.mounted) return;
    if (result.ok) {
      session.setMe(result.value!);
    } else {
      showSnack(context, result.message!);
    }
  }

  Future<void> _pick<T>(
    BuildContext context,
    String title,
    List<T> options,
    String Function(T) label,
    T current,
    ValueChanged<T> onPick,
  ) async {
    final picked = await showModalBottomSheet<T>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            for (final option in options)
              ListTile(
                title: Text(
                  label(option),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                trailing: option == current
                    ? const Icon(Icons.check_rounded)
                    : null,
                onTap: () => Navigator.pop(context, option),
              ),
          ],
        ),
      ),
    );
    if (picked != null) onPick(picked);
  }

  Future<void> _changePhoto(BuildContext context) async {
    final services = context.read<AppServices>();
    final camera = await showModalBottomSheet<bool>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text(Strings.takePhoto),
              onTap: () => Navigator.pop(context, true),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text(Strings.chooseFromGallery),
              onTap: () => Navigator.pop(context, false),
            ),
          ],
        ),
      ),
    );
    if (camera == null) return;
    final bytes = await services.pickPhoto(camera: camera, front: true);
    if (bytes == null || !context.mounted) return;
    final String url;
    try {
      url = await services.photos.upload(bytes);
    } on Object {
      if (context.mounted) showSnack(context, Strings.photoFailed);
      return;
    }
    if (!context.mounted) return;
    await _update(context, {'photoUrl': url});
    if (context.mounted) showSnack(context, Strings.photoUpdated);
  }

  Future<void> _delete(BuildContext context) async {
    final typed = await showTextPrompt(
      context,
      title: Strings.deleteTitle,
      body: Strings.deleteBody,
      hint: Strings.deleteWord,
      confirmLabel: Strings.delete,
      confirmColor: AppTheme.danger,
      canConfirm: (t) => t.trim() == Strings.deleteWord,
    );
    final sure = typed == Strings.deleteWord;
    if (sure != true || !context.mounted) return;
    final session = context.read<SessionProvider>();
    final result = await deleteAccount(context.read<AppServices>().api);
    if (!context.mounted) return;
    if (result.ok) {
      await session.signOut();
    } else {
      showSnack(context, result.message!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = context.watch<SessionProvider>().me;
    if (me == null) return const SizedBox.shrink();
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSizes.gutter,
          AppSizes.section,
          AppSizes.gutter,
          AppSizes.navClearance + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton(
              onPressed: () async {
                final changes = await showEditProfileSheet(context, me: me);
                if (changes != null && context.mounted) {
                  await _update(context, changes);
                }
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.ink,
                side: const BorderSide(color: AppTheme.line),
                backgroundColor: AppTheme.card,
                shape: const StadiumBorder(),
                minimumSize: const Size(64, 44),
              ),
              child: const Text(
                Strings.edit,
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
          const SizedBox(height: 8),
          _Identity(
            me: me,
            onVerify: onVerify,
            onPhoto: () => _changePhoto(context),
          ),
          if (me.bio != null && me.bio!.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(me.bio!, style: const TextStyle(fontSize: 15, height: 1.4)),
          ],
          const SizedBox(height: 22),
          _Stats(me: me),
          const SizedBox(height: 22),
          const Text(
            Strings.drinks,
            style: TextStyle(fontSize: 13, color: AppTheme.muted),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in me.favouriteCategories)
                _Tag(c.label, color: AppTheme.card),
              for (final b in me.favouriteBrands)
                _Tag(b, color: AppTheme.butter),
            ],
          ),
          const SizedBox(height: 22),
          Material(
            color: AppTheme.card,
            borderRadius: BorderRadius.circular(26),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                SwitchListTile(
                  value: me.alertsEnabled,
                  onChanged: (on) => _update(context, {'alertsEnabled': on}),
                  title: const Text(
                    Strings.drinkAlerts,
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(Strings.upToThreeADay),
                  activeTrackColor: AppTheme.ink,
                  activeThumbColor: AppTheme.lime,
                ),
                const _Divider(),
                _Setting(
                  label: Strings.distance,
                  value: Strings.km(me.radiusKm),
                  onTap: () => _pick<double>(
                    context,
                    Strings.distance,
                    const [2, 5, 10, 20],
                    Strings.km,
                    me.radiusKm,
                    (km) => _update(context, {'radiusKm': km}),
                  ),
                ),
                const _Divider(),
                _Setting(
                  label: Strings.usualShare,
                  value: me.budget?.label ?? '',
                  onTap: () => _pick<Budget?>(
                    context,
                    Strings.usualShare,
                    Budget.values,
                    (b) => b?.label ?? '',
                    me.budget,
                    (b) => _update(context, {'budget': b!.wire}),
                  ),
                ),
                const _Divider(),
                _Setting(label: Strings.yourCrews, value: '', onTap: onCrews),

                const _Divider(),
                _Setting(
                  label: Strings.blockedPeople,
                  value: '',
                  onTap: () => showBlockedPeople(
                    context,
                    api: BlocksApi(context.read<AppServices>().api),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Center(
            child: TextButton(
              onPressed: context.read<SessionProvider>().signOut,
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.ink,
                minimumSize: const Size(48, 48),
              ),
              child: const Text(
                Strings.logOut,
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
          Center(
            child: TextButton(
              onPressed: () => _delete(context),
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.danger,
                minimumSize: const Size(48, 48),
              ),
              child: const Text(Strings.deleteAccount),
            ),
          ),
        ],
      ),
    );
  }
}

class _Identity extends StatelessWidget {
  const _Identity({
    required this.me,
    required this.onVerify,
    required this.onPhoto,
  });

  final Me me;
  final VoidCallback onVerify;
  final VoidCallback onPhoto;

  @override
  Widget build(BuildContext context) {
    final (link, color) = switch (me.verification) {
      VerificationStatus.verified => (
        Strings.verified,
        const Color(0xFF6BBF3A),
      ),
      VerificationStatus.pending => (Strings.pendingLink, AppTheme.butter),
      VerificationStatus.rejected => (Strings.rejectedLink, AppTheme.danger),
      VerificationStatus.unverified => (
        Strings.getVerifiedLink,
        AppTheme.onInkMuted,
      ),
    };
    return Row(
      children: [
        Semantics(
          button: true,
          label: Strings.changePhoto,
          child: GestureDetector(
            onTap: onPhoto,
            child: Stack(
              children: [
                Avatar(
                  name: me.name,
                  photoUrl: me.photoUrl,
                  size: 84,
                  ringWidth: 0,
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: AppTheme.ink,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppTheme.canvas, width: 2),
                    ),
                    child: const Icon(
                      Icons.photo_camera_rounded,
                      size: 14,
                      color: AppTheme.lime,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text.rich(
                TextSpan(
                  style: const TextStyle(
                    fontSize: 30,
                    letterSpacing: -1,
                    fontWeight: FontWeight.w700,
                  ),
                  children: [
                    TextSpan(text: me.firstName),
                    if (me.age != null)
                      TextSpan(
                        text: ', ${me.age}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w300,
                          color: AppTheme.soft,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: me.verified ? null : onVerify,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          link,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            decoration: me.verified
                                ? null
                                : TextDecoration.underline,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Stats extends StatelessWidget {
  const _Stats({required this.me});

  final Me me;

  @override
  Widget build(BuildContext context) {
    final average = me.rating.average;
    return Row(
      children: [
        _Stat(
          value: '${me.reliability.showed}/${me.reliability.total}',
          label: Strings.showedUpStat,
        ),
        const SizedBox(width: AppSizes.gap),
        _Stat(value: '${me.reliability.total}', label: Strings.poolsJoined),
        const SizedBox(width: AppSizes.gap),
        _Stat(
          value: average == null ? '★ –' : '★ ${average.toStringAsFixed(1)}',
          label: average == null
              ? Strings.noRatingsYet
              : Strings.fromRatings(me.rating.count),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        decoration: BoxDecoration(
          color: AppTheme.card,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.6,
                ),
              ),
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, color: AppTheme.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.label, {required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      child: Text(
        label,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),
  );
}

class _Setting extends StatelessWidget {
  const _Setting({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(value, style: const TextStyle(color: AppTheme.muted)),
          const Icon(Icons.chevron_right_rounded, color: AppTheme.muted),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) => const Divider(
    height: 1,
    indent: 16,
    endIndent: 16,
    color: Color(0xFFEFEFEC),
  );
}
