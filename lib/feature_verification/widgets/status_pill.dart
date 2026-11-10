import 'package:flutter/material.dart';

import '../../common/models/verification_status.dart';
import '../../constants/app_theme.dart';
import '../../constants/strings.dart';

/// The badge state as a small pill with a coloured dot.
class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.status});

  final VerificationStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, dot) = switch (status) {
      VerificationStatus.verified => (
        Strings.verified,
        const Color(0xFF6BBF3A),
      ),
      VerificationStatus.pending => (Strings.pendingReview, AppTheme.butter),
      _ => (Strings.unverified, AppTheme.onInkMuted),
    };
    return Container(
      height: 32,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
