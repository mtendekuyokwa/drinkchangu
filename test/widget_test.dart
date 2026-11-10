import 'package:drinkchangu/common/functions/app_services.dart';
import 'package:drinkchangu/common/functions/demo/demo_server.dart';
import 'package:drinkchangu/common/widgets/app_shell.dart';
import 'package:drinkchangu/constants/strings.dart';
import 'package:drinkchangu/feature_login/functions/demo_auth_gateway.dart';
import 'package:drinkchangu/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

AppServices demoServices() => AppServices(
  api: DemoServer(latency: Duration.zero),
  auth: DemoAuthGateway(),
  demo: true,
  locate: () async => (at: (lat: -13.9483, lng: 33.7802), error: null),
);

void main() {
  testWidgets('signs in, onboards and lands on the app', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(DrinkchanguApp(services: demoServices()));
    await tester.pumpAndSettle();
    expect(find.text(Strings.continueWithGoogle), findsOneWidget);

    await tester.tap(find.text(Strings.continueWithGoogle));
    await tester.pumpAndSettle();

    // 1. Birthday
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '14');
    await tester.enterText(fields.at(1), '03');
    await tester.enterText(fields.at(2), '1998');
    await tester.pumpAndSettle();
    expect(find.textContaining('Welcome in.'), findsOneWidget);
    await tester.tap(find.text(Strings.termsConsent));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.continueLabel));
    await tester.pumpAndSettle();

    // 2. Drinks
    expect(find.text(Strings.pickADrink), findsOneWidget);
    await tester.tap(find.text('Gin'));
    await tester.tap(find.text("Gordon's"));
    await tester.pumpAndSettle();
    expect(find.text(Strings.drinksSummary(1, 1)), findsOneWidget);
    await tester.tap(find.text(Strings.continueLabel));
    await tester.pumpAndSettle();

    // 3. Usual share; location falls back to Area 47 in the demo.
    await tester.tap(find.text('10k – 25k'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.allowLocationAndStart));
    await tester.pumpAndSettle();

    expect(find.byType(AppShell), findsOneWidget);
  });

  testWidgets('a birthday under 18 cannot continue', (tester) async {
    await tester.pumpWidget(DrinkchanguApp(services: demoServices()));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.continueWithGoogle));
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '01');
    await tester.enterText(fields.at(1), '01');
    await tester.enterText(fields.at(2), '${DateTime.now().year - 15}');
    await tester.pumpAndSettle();
    expect(find.text(Strings.underAge), findsOneWidget);
  });
}
