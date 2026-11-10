import 'package:flutter/material.dart';

import '../../common/functions/format.dart';
import '../../common/widgets/avatar.dart';
import '../../common/widgets/ink_button.dart';
import '../../constants/app_theme.dart';
import '../../constants/strings.dart';
import '../functions/till_api.dart';
import '../models/till.dart';

/// Someone's missing at the till: the host picks what happens.
Future<TillOption?> showMissingSheet(
  BuildContext context, {
  required Till till,
}) {
  return showModalBottomSheet<TillOption>(
    context: context,
    isScrollControlled: true,
    builder: (context) => _MissingSheet(till: till),
  );
}

class _MissingSheet extends StatefulWidget {
  const _MissingSheet({required this.till});

  final Till till;

  @override
  State<_MissingSheet> createState() => _MissingSheetState();
}

class _MissingSheetState extends State<_MissingSheet> {
  TillOption _option = TillOption.split;

  @override
  Widget build(BuildContext context) {
    final missing = widget.till.missing;
    final short = missing.fold(0, (sum, p) => sum + p.pledgeMwk);
    final options = [
      (TillOption.split, Strings.optSplit, Strings.optSplitSub),
      (TillOption.wait, Strings.optWait, Strings.optWaitSub),
      (TillOption.stop, Strings.optStop, Strings.optStopSub),
    ];
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AvatarStack(
                  people: [for (final p in missing) (p.name, p.photoUrl)],
                  size: 44,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        missing.length == 1
                            ? Strings.isntHere(missing.first.firstName)
                            : Strings.peopleArentHere(missing.length),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        Strings.short(mwk(short)),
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
            const SizedBox(height: 12),
            const Text(
              Strings.hostDecides,
              style: TextStyle(fontSize: 13, color: AppTheme.muted),
            ),
            const SizedBox(height: 12),
            RadioGroup<TillOption>(
              groupValue: _option,
              onChanged: (o) => setState(() => _option = o!),
              child: Column(
                children: [
                  for (final (option, title, sub) in options)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Material(
                        color: _option == option
                            ? AppTheme.lime
                            : AppTheme.card,
                        borderRadius: BorderRadius.circular(20),
                        child: RadioListTile<TillOption>(
                          value: option,
                          title: Text(
                            title,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(sub),
                          activeColor: AppTheme.ink,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            InkButton(
              label: Strings.goWithThis,
              onPressed: () => Navigator.pop(context, _option),
            ),
          ],
        ),
      ),
    );
  }
}
