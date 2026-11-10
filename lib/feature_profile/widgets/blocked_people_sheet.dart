import 'package:flutter/material.dart';

import '../../common/models/person.dart';
import '../../common/widgets/avatar.dart';
import '../../constants/app_theme.dart';
import '../../constants/strings.dart';
import '../functions/blocks_api.dart';

/// People you've blocked, with a way to unblock.
Future<void> showBlockedPeople(BuildContext context, {required BlocksApi api}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) => _BlockedPeople(api: api),
  );
}

class _BlockedPeople extends StatefulWidget {
  const _BlockedPeople({required this.api});

  final BlocksApi api;

  @override
  State<_BlockedPeople> createState() => _BlockedPeopleState();
}

class _BlockedPeopleState extends State<_BlockedPeople> {
  List<Person>? _people;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final result = await widget.api.list();
    if (mounted) setState(() => _people = result.value ?? const []);
  }

  @override
  Widget build(BuildContext context) {
    final people = _people;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              Strings.blockedPeople,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            if (people == null)
              const Center(
                child: CircularProgressIndicator(color: AppTheme.ink),
              )
            else if (people.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Text(
                  Strings.nobodyBlocked,
                  style: TextStyle(color: AppTheme.muted),
                ),
              )
            else
              for (final person in people)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Avatar(
                    name: person.name,
                    photoUrl: person.photoUrl,
                    size: 40,
                    ringWidth: 0,
                  ),
                  title: Text(
                    person.name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  trailing: TextButton(
                    onPressed: () async {
                      await widget.api.unblock(person.id);
                      await _load();
                    },
                    style: TextButton.styleFrom(foregroundColor: AppTheme.ink),
                    child: const Text(Strings.unblock),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
