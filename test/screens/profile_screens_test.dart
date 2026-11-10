@Tags(['screenshots'])
library;

import 'package:drinkchangu/constants/strings.dart';
import 'package:drinkchangu/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'screenshot_support.dart';

void main() {
  setUpAll(loadAppFonts);

  testWidgets('profile and verification', (tester) async {
    usePhone(tester);
    final server = onboardedServer();
    server.store.me
      ..bio = 'Gin and good playlists. Usually around Area 47 after work.'
      ..favouriteBrands = ["Gordon's", 'Carlsberg'];
    await tester.pumpWidget(
      DrinkchanguApp(services: demoServices(server: server, signedIn: true)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(Strings.navProfile));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/40_profile.png'),
    );
    await tester.tap(find.text(Strings.getVerifiedLink));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/41_verify.png'),
    );
  });
}
