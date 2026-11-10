import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/models/api_response.dart';
import '../../common/widgets/load_error.dart';
import '../../feature_login/providers/session_provider.dart';
import '../models/pool_card.dart';
import '../models/pool_detail.dart';
import '../widgets/pledge_sheet.dart';
import '../widgets/verify_nudge_sheet.dart';

/// Unverified people see the verify nudge once per app run (always, for a
/// verified-only pool).
bool _nudgedThisRun = false;

/// Swipe right / "I'm in": the verify nudge if needed, then the pledge
/// sheet (skipped when [pledgeMwk] is already chosen), then the join call. Answers the pool as the joiner now sees it, or
/// null if they backed out or it failed (a snackbar says why).
Future<PoolDetail?> runJoinFlow(
  BuildContext context, {
  required PoolCard card,
  required Future<ApiResult<PoolDetail>> Function(int pledgeMwk) join,
  required VoidCallback onVerify,
  int? pledgeMwk,
}) async {
  final me = context.read<SessionProvider>().me;
  if (me != null && !me.verified && (card.locked || !_nudgedThisRun)) {
    _nudgedThisRun = true;
    final choice = await showVerifyNudge(context, card: card);
    if (choice == null || !context.mounted) return null;
    if (choice == VerifyChoice.verify) {
      onVerify();
      return null;
    }
  }
  if (!context.mounted) return null;
  final pledge = pledgeMwk ?? await showPledgeSheet(context, card: card);
  if (pledge == null || !context.mounted) return null;
  final result = await join(pledge);
  if (!context.mounted) return null;
  if (!result.ok) {
    if (result.code == ApiCodes.verificationRequired) {
      onVerify();
    }
    showSnack(context, result.message!);
    return null;
  }
  return result.value;
}
