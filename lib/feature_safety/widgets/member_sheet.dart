import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/functions/app_services.dart';
import '../../common/widgets/avatar.dart';
import '../../common/widgets/ink_button.dart';
import '../../common/widgets/load_error.dart';
import '../../constants/app_theme.dart';
import '../../constants/strings.dart';
import '../../feature_pools/models/pool_detail.dart';
import '../functions/safety_api.dart';

/// Someone in a pool: their record, and a way to report or block them.
Future<void> showMemberSheet(
  BuildContext context, {
  required PoolMember member,
  String? poolId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _MemberSheet(
      member: member,
      poolId: poolId,
      api: SafetyApi(context.read<AppServices>().api),
    ),
  );
}

class _MemberSheet extends StatefulWidget {
  const _MemberSheet({
    required this.member,
    required this.poolId,
    required this.api,
  });

  final PoolMember member;
  final String? poolId;
  final SafetyApi api;

  @override
  State<_MemberSheet> createState() => _MemberSheetState();
}

class _MemberSheetState extends State<_MemberSheet> {
  bool _reporting = false;
  String? _reason;
  bool _block = false;
  bool _sending = false;
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _sendReport() async {
    setState(() => _sending = true);
    final result = await widget.api.report(
      userId: widget.member.person.id,
      reason: _reason!,
      poolId: widget.poolId,
      note: _note.text.trim(),
      block: _block,
    );
    if (!mounted) return;
    setState(() => _sending = false);
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    messenger.showSnackBar(
      SnackBar(content: Text(result.ok ? Strings.reportSent : result.message!)),
    );
  }

  Future<void> _blockNow() async {
    final name = widget.member.person.firstName;
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.canvas,
        title: Text(
          Strings.blockQ(name),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        content: const Text(Strings.blockBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            style: TextButton.styleFrom(foregroundColor: AppTheme.ink),
            child: const Text(Strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: AppTheme.danger),
            child: const Text(Strings.block),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    final result = await widget.api.block(widget.member.person.id);
    if (!mounted) return;
    if (!result.ok) {
      showSnack(context, result.message!);
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    messenger.showSnackBar(const SnackBar(content: Text(Strings.blocked)));
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.member;
    final average = m.rating.average;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Avatar(
                    name: m.person.name,
                    photoUrl: m.person.photoUrl,
                    size: 56,
                    ringWidth: 0,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          m.person.name,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          [
                            if (m.person.verified) Strings.verified,
                            if (average != null)
                              '★ ${average.toStringAsFixed(1)}',
                            if (m.reliability.total > 0)
                              Strings.showedOf(
                                m.reliability.showed,
                                m.reliability.total,
                              ),
                          ].join(' · '),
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
              const SizedBox(height: 18),
              if (!_reporting)
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => setState(() => _reporting = true),
                        icon: const Icon(Icons.flag_outlined),
                        label: const Text(Strings.report),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.ink,
                          side: const BorderSide(color: AppTheme.line),
                          minimumSize: const Size.fromHeight(52),
                          shape: const StadiumBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _blockNow,
                        icon: const Icon(Icons.block_rounded),
                        label: const Text(Strings.block),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.danger,
                          side: const BorderSide(color: AppTheme.line),
                          minimumSize: const Size.fromHeight(52),
                          shape: const StadiumBorder(),
                        ),
                      ),
                    ),
                  ],
                )
              else ...[
                const Text(
                  Strings.reportWhy,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final MapEntry(key: code, value: label)
                        in Strings.reportReasons.entries)
                      ChoiceChip(
                        label: Text(label),
                        selected: _reason == code,
                        onSelected: (_) => setState(() => _reason = code),
                        showCheckmark: false,
                        selectedColor: AppTheme.ink,
                        backgroundColor: AppTheme.card,
                        side: BorderSide(
                          color: _reason == code ? AppTheme.ink : AppTheme.line,
                        ),
                        shape: const StadiumBorder(),
                        labelStyle: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: _reason == code ? AppTheme.card : AppTheme.ink,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _note,
                  maxLength: 500,
                  maxLines: 3,
                  minLines: 2,
                  decoration: InputDecoration(
                    hintText: Strings.reportNoteHint,
                    filled: true,
                    fillColor: AppTheme.card,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _block,
                  onChanged: (v) => setState(() => _block = v),
                  title: const Text(
                    Strings.alsoBlock,
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(Strings.alsoBlockSub),
                  activeTrackColor: AppTheme.ink,
                  activeThumbColor: AppTheme.lime,
                ),
                const SizedBox(height: 8),
                InkButton(
                  label: Strings.sendReport,
                  icon: Icons.flag_rounded,
                  busy: _sending,
                  onPressed: _reason == null ? null : _sendReport,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
