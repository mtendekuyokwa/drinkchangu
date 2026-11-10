import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/functions/app_services.dart';
import '../../common/models/verification_status.dart';
import '../../common/widgets/circle_icon_button.dart';
import '../../common/widgets/ink_button.dart';
import '../../common/widgets/load_error.dart';
import '../../constants/app_sizes.dart';
import '../../constants/app_theme.dart';
import '../../constants/strings.dart';
import '../../feature_login/functions/account_api.dart';
import '../../feature_login/providers/session_provider.dart';
import '../providers/verification_provider.dart';
import '../widgets/status_pill.dart';
import 'selfie_screen.dart';

/// "Get verified, get better matches": add an ID, take a live selfie, send.
/// Opened from the profile badge or when joining a pool.
class VerifyScreen extends StatelessWidget {
  const VerifyScreen({super.key});

  /// Opens the screen, then refreshes the account so the badge updates.
  static Future<void> open(BuildContext context) async {
    final session = context.read<SessionProvider>();
    final api = context.read<AppServices>().api;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => const VerifyScreen(),
      ),
    );
    final me = await AccountApi(api).me();
    if (me.ok) session.setMe(me.value!);
  }

  @override
  Widget build(BuildContext context) {
    final services = context.read<AppServices>();
    return ChangeNotifierProvider(
      create: (_) =>
          VerificationProvider(api: services.api, upload: services.upload)
            ..load(),
      child: const _Verify(),
    );
  }
}

class _Verify extends StatelessWidget {
  const _Verify();

  Future<void> _addId(BuildContext context) async {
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
    if (camera == null || !context.mounted) return;
    final bytes = await context.read<AppServices>().pickPhoto(camera: camera);
    if (bytes != null && context.mounted) {
      context.read<VerificationProvider>().setIdPhoto(bytes);
    }
  }

  Future<void> _selfie(BuildContext context) async {
    final provider = context.read<VerificationProvider>();
    final pickPhoto = context.read<AppServices>().pickPhoto;
    final sent = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: provider,
          child: SelfieScreen(pickPhoto: pickPhoto),
        ),
      ),
    );
    if (sent == true && context.mounted) await provider.load();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<VerificationProvider>();
    final state = provider.state;
    Widget body;
    if (state == null) {
      body = provider.error != null
          ? LoadError(message: provider.error!, onRetry: provider.load)
          : const Center(child: CircularProgressIndicator(color: AppTheme.ink));
    } else if (state.status == VerificationStatus.pending) {
      body = const _Outcome(
        light: Strings.checkingLight,
        bold: Strings.checkingBold,
        body: Strings.checkingBody,
      );
    } else if (state.status == VerificationStatus.verified) {
      body = const _Outcome(
        light: Strings.verifiedLight,
        bold: Strings.verifiedBold,
        body: Strings.verifiedBody,
      );
    } else {
      body = _Steps(
        rejected: state.status == VerificationStatus.rejected
            ? state.rejectReason ?? 'OTHER'
            : null,
        hasId: provider.hasId,
      );
    }
    final canStart =
        state != null &&
        (state.status == VerificationStatus.unverified ||
            state.status == VerificationStatus.rejected);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSizes.gutter,
                AppSizes.section,
                AppSizes.gutter,
                0,
              ),
              child: Row(
                children: [
                  CircleIconButton(
                    icon: Icons.close_rounded,
                    tooltip: Strings.close,
                    onPressed: () => Navigator.pop(context),
                  ),
                  const Spacer(),
                  if (state != null) StatusPill(status: state.status),
                ],
              ),
            ),
            Expanded(child: body),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSizes.gutter,
                0,
                AppSizes.gutter,
                8,
              ),
              child: canStart
                  ? InkButton(
                      label: provider.hasId
                          ? Strings.takeMySelfie
                          : Strings.addMyId,
                      icon: provider.hasId
                          ? Icons.photo_camera_front_outlined
                          : Icons.badge_outlined,
                      onPressed: () =>
                          provider.hasId ? _selfie(context) : _addId(context),
                    )
                  : InkButton(
                      label: Strings.done,
                      icon: Icons.check_rounded,
                      onPressed: () => Navigator.pop(context),
                    ),
            ),
            if (canStart)
              TextButton(
                onPressed: () => Navigator.pop(context),
                style: TextButton.styleFrom(
                  foregroundColor: AppTheme.muted,
                  minimumSize: const Size(48, 48),
                ),
                child: const Text(Strings.notNow),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _Steps extends StatelessWidget {
  const _Steps({required this.rejected, required this.hasId});

  /// The reject reason of the last try, if it was rejected.
  final String? rejected;
  final bool hasId;

  @override
  Widget build(BuildContext context) {
    const bold = TextStyle(fontWeight: FontWeight.w700, color: AppTheme.ink);
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.gutter),
      children: [
        const SizedBox(height: 26),
        const Text.rich(
          TextSpan(
            style: TextStyle(
              fontSize: 38,
              height: 1.08,
              letterSpacing: -1.4,
              fontWeight: FontWeight.w300,
              color: AppTheme.soft,
            ),
            children: [
              TextSpan(text: '${Strings.get} '),
              TextSpan(text: Strings.verifiedComma, style: bold),
              TextSpan(text: '\n${Strings.getBetter} '),
              TextSpan(text: Strings.matches, style: bold),
            ],
          ),
        ),
        if (rejected != null) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.butter,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Text(
              Strings.rejectReasons[rejected] ??
                  Strings.rejectReasons['OTHER']!,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
            ),
          ),
        ],
        const SizedBox(height: 22),
        for (final perk in const [
          Strings.perkDeckFirst,
          Strings.perkJoinVerified,
          Strings.perkAlertsFirst,
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                Container(
                  width: 26,
                  height: 26,
                  decoration: const BoxDecoration(
                    color: AppTheme.lime,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check_rounded, size: 16),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(perk, style: const TextStyle(fontSize: 15)),
                ),
              ],
            ),
          ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _StepCard(
                step: Strings.step1,
                title: Strings.anyId,
                hint: hasId ? Strings.idAdded : Strings.uploadOrPhoto,
                icon: Icons.badge_outlined,
                done: hasId,
              ),
            ),
            const SizedBox(width: AppSizes.gap),
            const Expanded(
              child: _StepCard(
                step: Strings.step2,
                title: Strings.liveSelfie,
                hint: Strings.cameraOnly,
                icon: Icons.face_retouching_natural_outlined,
                done: false,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const Text(
          Strings.reviewNote,
          style: TextStyle(fontSize: 13, height: 1.45, color: AppTheme.muted),
        ),
        const SizedBox(height: 20),
      ],
    );
  }
}

class _StepCard extends StatelessWidget {
  const _StepCard({
    required this.step,
    required this.title,
    required this.hint,
    required this.icon,
    required this.done,
  });

  final String step;
  final String title;
  final String hint;
  final IconData icon;
  final bool done;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: done ? AppTheme.lime : AppTheme.card,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            step,
            style: const TextStyle(fontSize: 12, color: AppTheme.muted),
          ),
          const SizedBox(height: 14),
          Icon(done ? Icons.check_circle_rounded : icon, size: 36),
          const SizedBox(height: 14),
          Text(
            title,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          Text(
            hint,
            style: const TextStyle(fontSize: 12, color: AppTheme.muted),
          ),
        ],
      ),
    );
  }
}

class _Outcome extends StatelessWidget {
  const _Outcome({required this.light, required this.bold, required this.body});

  final String light;
  final String bold;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.gutter),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              style: const TextStyle(
                fontSize: 44,
                height: 1.05,
                letterSpacing: -1.6,
                fontWeight: FontWeight.w300,
                color: AppTheme.soft,
              ),
              children: [
                TextSpan(text: '$light\n'),
                TextSpan(
                  text: bold,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppTheme.ink,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            body,
            style: const TextStyle(
              fontSize: 15,
              height: 1.45,
              color: AppTheme.muted,
            ),
          ),
        ],
      ),
    );
  }
}
