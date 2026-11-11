@Tags(['screenshots'])
library;

import 'package:drinkchangu/constants/strings.dart';
import 'package:drinkchangu/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'screenshot_support.dart';

void main() {
  setUpAll(loadAppFonts);

  testWidgets('crews and invites', (tester) async {
    usePhone(tester);
    final server = onboardedServer();
    server.store.pool('pool-past')!.checkins['me'] = {
      'p-tiwonge': (came: true, stars: 5),
      'p-chisomo': (came: true, stars: 4),
    };
    await tester.pumpWidget(
      DrinkchanguApp(services: demoServices(server: server, signedIn: true)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(Strings.navProfile));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.yourCrews));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/70_crews.png'),
    );
    await tester.tap(find.byTooltip(Strings.back));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(Strings.navPools));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/71_invite.png'),
    );
  });
}
