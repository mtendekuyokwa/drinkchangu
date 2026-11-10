import 'package:flutter/material.dart';

import '../../common/models/me.dart';
import '../../common/widgets/ink_button.dart';
import '../../constants/app_theme.dart';
import '../../constants/strings.dart';

/// Name and bio. Answers the changed fields, or null.
Future<Map<String, dynamic>?> showEditProfileSheet(
  BuildContext context, {
  required Me me,
}) {
  return showModalBottomSheet<Map<String, dynamic>>(
    context: context,
    isScrollControlled: true,
    builder: (context) => _EditProfile(me: me),
  );
}

class _EditProfile extends StatefulWidget {
  const _EditProfile({required this.me});

  final Me me;

  @override
  State<_EditProfile> createState() => _EditProfileState();
}

class _EditProfileState extends State<_EditProfile> {
  late final _name = TextEditingController(text: widget.me.name);
  late final _bio = TextEditingController(text: widget.me.bio ?? '');

  @override
  void dispose() {
    _name.dispose();
    _bio.dispose();
    super.dispose();
  }

  InputDecoration _decoration(String label, {String? hint}) => InputDecoration(
    labelText: label,
    hintText: hint,
    filled: true,
    fillColor: AppTheme.card,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(20),
      borderSide: BorderSide.none,
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _name,
            maxLength: 40,
            textCapitalization: TextCapitalization.words,
            decoration: _decoration(Strings.name),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _bio,
            maxLength: 160,
            maxLines: 3,
            minLines: 2,
            textCapitalization: TextCapitalization.sentences,
            decoration: _decoration(Strings.bio, hint: Strings.bioHint),
          ),
          const SizedBox(height: 12),
          InkButton(
            label: Strings.save,
            icon: Icons.check_rounded,
            onPressed: () {
              final name = _name.text.trim();
              final bio = _bio.text.trim();
              Navigator.pop(context, {
                if (name.isNotEmpty && name != widget.me.name) 'name': name,
                if (bio != (widget.me.bio ?? ''))
                  'bio': bio.isEmpty ? null : bio,
              });
            },
          ),
        ],
      ),
    );
  }
}
