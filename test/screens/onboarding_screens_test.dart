@Tags(['screenshots'])
library;

import 'package:drinkchangu/constants/strings.dart';
import 'package:drinkchangu/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'screenshot_support.dart';

/// Renders each onboarding screen to test/screens/goldens/ for a visual
/// check. Run with `flutter test --update-goldens --tags screenshots`.
void main() {
  setUpAll(loadAppFonts);

  testWidgets('onboarding screens', (tester) async {
    usePhone(tester);
    await tester.pumpWidget(DrinkchanguApp(services: demoServices()));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/01_welcome.png'),
    );

    await tester.tap(find.text(Strings.continueWithGoogle));
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '14');
    await tester.enterText(fields.at(1), '03');
    await tester.enterText(fields.at(2), '1998');
    await tester.tap(find.text(Strings.termsConsent));
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/02_birthday.png'),
    );

    await tester.tap(find.text(Strings.continueLabel));
    await tester.pumpAndSettle();
    for (final drink in ['Gin', 'Whisky', 'Beer']) {
      await tester.tap(find.text(drink));
    }
    await tester.tap(find.text("Gordon's"));
    await tester.tap(find.text('Carlsberg'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/03_drinks.png'),
    );

    await tester.tap(find.text(Strings.continueLabel));
    await tester.pumpAndSettle();
    await tester.tap(find.text('10k – 25k'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/04_share.png'),
    );
  });
}
