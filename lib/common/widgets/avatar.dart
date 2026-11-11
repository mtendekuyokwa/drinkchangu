import 'package:flutter/material.dart';

import '../../constants/app_theme.dart';
import '../../feature_profile/functions/profile_photos.dart';

/// A round photo, or initials on a pastel picked from the name.
class Avatar extends StatelessWidget {
  const Avatar({
    super.key,
    required this.name,
    this.photoUrl,
    this.size = 30,
    this.ring = AppTheme.card,
    this.ringWidth = 2,
  });

  final String name;
  final String? photoUrl;
  final double size;
  final Color ring;
  final double ringWidth;

  static ImageProvider _image(String url) {
    final demo = url.startsWith('demo://')
        ? DemoProfilePhotos.bytesFor(url)
        : null;
    return demo != null ? MemoryImage(demo) : NetworkImage(url);
  }

  String get _initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    if (parts.isEmpty) return '?';
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

  @override
  Widget build(BuildContext context) {
    final fill =
        AppTheme.avatarFills[name.hashCode.abs() % AppTheme.avatarFills.length];
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: fill,
        border: ringWidth > 0
            ? Border.all(color: ring, width: ringWidth)
            : null,
        image: photoUrl == null
            ? null
            : DecorationImage(image: _image(photoUrl!), fit: BoxFit.cover),
      ),
      alignment: Alignment.center,
      child: photoUrl == null
          ? Text(
              _initials,
              style: TextStyle(
                fontSize: size * 0.34,
                fontWeight: FontWeight.w700,
                color: AppTheme.ink,
              ),
            )
          : null,
    );
  }
}

/// Overlapping avatars, as on a pool card's crew row.
class AvatarStack extends StatelessWidget {
  const AvatarStack({super.key, required this.people, this.size = 30});

  /// (name, photoUrl) pairs.
  final List<(String, String?)> people;
  final double size;

  @override
  Widget build(BuildContext context) {
    final overlap = size * 0.3;
    return SizedBox(
      height: size,
      width: people.isEmpty ? 0 : size + (people.length - 1) * (size - overlap),
      child: Stack(
        children: [
          for (var i = 0; i < people.length; i++)
            Positioned(
              left: i * (size - overlap),
              child: Avatar(
                name: people[i].$1,
                photoUrl: people[i].$2,
                size: size,
              ),
            ),
        ],
      ),
    );
  }
}
