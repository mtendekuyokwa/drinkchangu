import 'package:drinkchangu/constants/strings.dart';
import 'package:drinkchangu/feature_create_pool/screens/create_pool_screen.dart';
import 'package:drinkchangu/feature_crews/screens/crews_screen.dart';
import 'package:drinkchangu/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'screens/screenshot_support.dart';

void main() {
  testWidgets('a crew starts a round', (tester) async {
    usePhone(tester);
    tester.view.physicalSize = const Size(1170, 3600);
    final server = onboardedServer();
    await tester.pumpWidget(
      DrinkchanguApp(services: demoServices(server: server, signedIn: true)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(Strings.navProfile));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.yourCrews));
    await tester.pumpAndSettle();
    expect(find.byType(CrewsScreen), findsOneWidget);
    expect(find.text('Friday Gin Crew'), findsOneWidget);

    await tester.tap(find.text(Strings.round2));
    await tester.pumpAndSettle();
    expect(find.byType(CreatePoolScreen), findsOneWidget);
    expect(find.text(Strings.withCrew('Friday Gin Crew')), findsOneWidget);
  });

  testWidgets('drink again: rated everyone 4+, save them as a crew', (
    tester,
  ) async {
    usePhone(tester);
    tester.view.physicalSize = const Size(1170, 3600);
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

    expect(find.text(Strings.drinkAgainWith), findsOneWidget);
    await tester.tap(find.text(Strings.saveAsCrew));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Malawi Gin Lot');
    await tester.pump();
    await tester.tap(find.text(Strings.save));
    await tester.pumpAndSettle();
    expect(
      server.store.crews.values.map((c) => c.name),
      contains('Malawi Gin Lot'),
    );
    expect(find.text('Malawi Gin Lot'), findsOneWidget);
  });

  testWidgets('an invite shows in My pools and can be declined', (
    tester,
  ) async {
    usePhone(tester);
    tester.view.physicalSize = const Size(1170, 3600);
    final server = onboardedServer();
    await tester.pumpWidget(
      DrinkchanguApp(services: demoServices(server: server, signedIn: true)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(Strings.navPools));
    await tester.pumpAndSettle();
    expect(find.text(Strings.invitedYou('Kondwani')), findsOneWidget);
    await tester.tap(find.text(Strings.decline));
    await tester.pumpAndSettle();
    expect(find.text(Strings.invitedYou('Kondwani')), findsNothing);
    expect(server.store.invites, isEmpty);
  });
}
