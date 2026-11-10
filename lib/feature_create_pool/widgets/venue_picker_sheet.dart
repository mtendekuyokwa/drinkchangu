import 'package:flutter/material.dart';

import '../../common/functions/format.dart';
import '../../constants/app_theme.dart';
import '../../constants/strings.dart';
import '../models/venue.dart';

/// Bars and lodges nearby, for "drink at".
Future<Venue?> showVenuePicker(
  BuildContext context, {
  required List<Venue> venues,
}) {
  return showModalBottomSheet<Venue>(
    context: context,
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              Strings.pickVenue,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.6,
              ),
            ),
            const SizedBox(height: 12),
            for (final venue in venues)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: AppTheme.card,
                  borderRadius: BorderRadius.circular(20),
                  child: ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    title: Text(
                      venue.name,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      [
                        venue.typeLabel,
                        ?venue.area,
                        if (venue.distanceKm != null)
                          distanceLabel(venue.distanceKm!),
                      ].join(' · '),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Navigator.pop(context, venue),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
