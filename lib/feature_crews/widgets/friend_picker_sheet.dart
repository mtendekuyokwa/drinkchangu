import 'package:flutter/material.dart';

import '../../common/widgets/avatar.dart';
import '../../common/widgets/ink_button.dart';
import '../../constants/app_theme.dart';
import '../../constants/strings.dart';
import '../models/crew.dart';

/// Pick friends for a new crew. Answers their ids.
Future<List<String>?> showFriendPicker(
  BuildContext context, {
  required List<Friend> friends,
}) {
  return showModalBottomSheet<List<String>>(
    context: context,
    isScrollControlled: true,
    builder: (context) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      builder: (context, scroll) =>
          _FriendPicker(friends: friends, scroll: scroll),
    ),
  );
}

class _FriendPicker extends StatefulWidget {
  const _FriendPicker({required this.friends, required this.scroll});

  final List<Friend> friends;
  final ScrollController scroll;

  @override
  State<_FriendPicker> createState() => _FriendPickerState();
}

class _FriendPickerState extends State<_FriendPicker> {
  final Set<String> _picked = {};

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ListView(
            controller: widget.scroll,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            children: [
              const Text(
                Strings.pickFriends,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              if (widget.friends.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Text(
                    Strings.noFriendsYet,
                    style: TextStyle(color: AppTheme.muted),
                  ),
                ),
              for (final f in widget.friends)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _picked.contains(f.person.id),
                  onChanged: (on) => setState(
                    () => on == true
                        ? _picked.add(f.person.id)
                        : _picked.remove(f.person.id),
                  ),
                  secondary: Avatar(
                    name: f.person.name,
                    photoUrl: f.person.photoUrl,
                    size: 40,
                    ringWidth: 0,
                  ),
                  title: Text(
                    f.person.name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(Strings.drankTogether(f.poolsTogether)),
                  activeColor: AppTheme.ink,
                  checkColor: AppTheme.lime,
                ),
            ],
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: InkButton(
              label: Strings.createCrew,
              onPressed: _picked.isEmpty
                  ? null
                  : () => Navigator.pop(context, _picked.toList()),
            ),
          ),
        ),
      ],
    );
  }
}
