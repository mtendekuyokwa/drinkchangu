@Tags(['screenshots'])
library;

import 'package:drinkchangu/feature_discover/widgets/pool_card_view.dart';
import 'package:drinkchangu/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'screenshot_support.dart';

void main() {
  setUpAll(loadAppFonts);

  testWidgets('discover deck', (tester) async {
    usePhone(tester);
    await tester.pumpWidget(
      DrinkchanguApp(
        services: demoServices(server: onboardedServer(), signedIn: true),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/10_discover.png'),
    );

    // Mid-swipe, to see the stamp.
    final card = find.byType(PoolCardView).last; // the top card is painted last
    final gesture = await tester.startGesture(tester.getCenter(card));
    await gesture.moveBy(const Offset(90, 10));
    await tester.pump();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/11_discover_drag.png'),
    );
    await gesture.moveBy(const Offset(-90, -10));
    await gesture.up();
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip("Join, swipe right"));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/12_verify_nudge.png'),
    );
    await tester.tap(find.text('Join anyway, unverified'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/13_pledge.png'),
    );
  });
}
