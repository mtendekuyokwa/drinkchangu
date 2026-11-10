@Tags(['screenshots'])
library;

import 'package:drinkchangu/constants/strings.dart';
import 'package:drinkchangu/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'screenshot_support.dart';

void main() {
  setUpAll(loadAppFonts);

  testWidgets('mood and start a pool', (tester) async {
    usePhone(tester);
    await tester.pumpWidget(
      DrinkchanguApp(
        services: demoServices(server: onboardedServer(), signedIn: true),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.navMood));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gin'));
    await tester.tap(find.text('Beer'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/30_mood.png'),
    );

    await tester.tap(
      find.textContaining(Strings.startMyOwnPool, findRichText: true),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/31_create.png'),
    );
    await tester.tap(find.text(Strings.change));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/32_drink_picker.png'),
    );
  });
}
