@Tags(['screenshots'])
library;

import 'package:drinkchangu/constants/strings.dart';
import 'package:drinkchangu/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'screenshot_support.dart';

void main() {
  setUpAll(loadAppFonts);

  testWidgets('alerts', (tester) async {
    usePhone(tester);
    await tester.pumpWidget(
      DrinkchanguApp(
        services: demoServices(server: onboardedServer(), signedIn: true),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(Strings.navAlerts));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/50_alerts.png'),
    );
  });
}
