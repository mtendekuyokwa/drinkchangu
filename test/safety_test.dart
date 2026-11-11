import 'package:drinkchangu/constants/strings.dart';
import 'package:drinkchangu/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'screens/screenshot_support.dart';

void main() {
  testWidgets('report and block someone from a pool', (tester) async {
    usePhone(tester);
    tester.view.physicalSize = const Size(1170, 3600);
    final server = onboardedServer();
    await tester.pumpWidget(
      DrinkchanguApp(services: demoServices(server: server, signedIn: true)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining(' · details'));
    await tester.pumpAndSettle();

    // The top card is the live party; Yamikani hosts it.
    await tester.tap(find.text('Yamikani'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.report));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Made me feel unsafe'));
    await tester.tap(find.text(Strings.alsoBlock));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.sendReport));
    await tester.pumpAndSettle();

    expect(server.store.blocked, contains('p-yamikani'));
    expect(find.text(Strings.reportSent), findsOneWidget);
  });
}
