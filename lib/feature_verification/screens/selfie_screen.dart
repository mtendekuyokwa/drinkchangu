import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/functions/pick_photo.dart';
import '../../common/widgets/circle_icon_button.dart';
import '../../common/widgets/load_error.dart';
import '../../constants/app_sizes.dart';
import '../../constants/app_theme.dart';
import '../../constants/strings.dart';
import '../providers/verification_provider.dart';

/// Step 2: a live selfie from the front camera (never the gallery), then
/// both photos go up. Pops true once sent.
class SelfieScreen extends StatelessWidget {
  const SelfieScreen({super.key, required this.pickPhoto});

  final PickPhoto pickPhoto;

  Future<void> _shoot(BuildContext context) async {
    final provider = context.read<VerificationProvider>();
    final bytes = await pickPhoto(camera: true, front: true);
    if (bytes == null || !context.mounted) return;
    final result = await provider.send(bytes, DateTime.now());
    if (!context.mounted) return;
    if (result.ok) {
      Navigator.pop(context, true);
    } else {
      showSnack(context, result.message!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sending = context.watch<VerificationProvider>().sending;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSizes.gutter),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: AppSizes.section),
              Row(
                children: [
                  CircleIconButton(
                    icon: Icons.arrow_back_rounded,
                    tooltip: Strings.back,
                    onPressed: sending ? null : () => Navigator.pop(context),
                  ),
                  const Spacer(),
                  Container(
                    height: 32,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: AppTheme.lime,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.check_rounded, size: 16),
                        SizedBox(width: 4),
                        Text(
                          Strings.idAdded,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 26),
              const Text.rich(
                TextSpan(
                  style: TextStyle(
                    fontSize: 40,
                    height: 1.05,
                    letterSpacing: -1.5,
                    fontWeight: FontWeight.w300,
                    color: AppTheme.soft,
                  ),
                  children: [
                    TextSpan(text: '${Strings.selfieLight}\n'),
                    TextSpan(
                      text: Strings.selfieBold,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppTheme.ink,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppTheme.ink,
                    borderRadius: BorderRadius.circular(AppSizes.radiusCard),
                  ),
                  child: const Center(child: _FaceGuide()),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                Strings.selfieBody,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.45,
                  color: AppTheme.muted,
                ),
              ),
              const SizedBox(height: 18),
              Center(
                child: Semantics(
                  button: true,
                  label: Strings.takeSelfie,
                  child: GestureDetector(
                    onTap: sending ? null : () => _shoot(context),
                    child: Container(
                      width: 84,
                      height: 84,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AppTheme.ink, width: 4),
                      ),
                      padding: const EdgeInsets.all(6),
                      child: Container(
                        decoration: const BoxDecoration(
                          color: AppTheme.lime,
                          shape: BoxShape.circle,
                        ),
                        child: sending
                            ? const Padding(
                                padding: EdgeInsets.all(22),
                                child: CircularProgressIndicator(
                                  strokeWidth: 3,
                                  color: AppTheme.ink,
                                ),
                              )
                            : null,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

/// A dashed oval where the face goes.
class _FaceGuide extends StatelessWidget {
  const _FaceGuide();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 170,
      height: 220,
      decoration: BoxDecoration(
        border: Border.all(color: AppTheme.lime, width: 3),
        borderRadius: const BorderRadius.all(Radius.elliptical(85, 110)),
      ),
      child: const Icon(
        Icons.face_outlined,
        size: 64,
        color: AppTheme.onInkMuted,
      ),
    );
  }
}
