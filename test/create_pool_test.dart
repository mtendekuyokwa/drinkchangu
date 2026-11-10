import 'package:drinkchangu/constants/strings.dart';
import 'package:drinkchangu/feature_create_pool/screens/create_pool_screen.dart';
import 'package:drinkchangu/feature_pools/screens/pool_screen.dart';
import 'package:drinkchangu/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'screens/screenshot_support.dart';

void main() {
  testWidgets('mood narrows the deck to the picked drink', (tester) async {
    usePhone(tester);
    final server = onboardedServer();
    await tester.pumpWidget(
      DrinkchanguApp(services: demoServices(server: server, signedIn: true)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(Strings.navMood));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Whisky'));
    await tester.pumpAndSettle();
    final whisky = server.store.pools
        .where((p) => p.price.category == 'WHISKY' && p.status == 'OPEN')
        .length;
    await tester.tap(find.text(Strings.showPools(whisky)));
    await tester.pumpAndSettle();

    expect(find.text('Whisky'), findsOneWidget); // the mood chip
    expect(find.text(Strings.positionDetails(1, whisky)), findsOneWidget);
    await tester.tap(find.byTooltip(Strings.clearMood));
    await tester.pumpAndSettle();
    expect(find.text('Whisky'), findsNothing);
  });

  testWidgets('start a pool from the mood screen', (tester) async {
    usePhone(tester);
    // Tall enough that the whole form is on screen.
    tester.view.physicalSize = const Size(1170, 3600);
    final server = onboardedServer();
    final before = server.store.pools.length;
    await tester.pumpWidget(
      DrinkchanguApp(services: demoServices(server: server, signedIn: true)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(Strings.navMood));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Beer'));
    await tester.tap(
      find.textContaining(Strings.startMyOwnPool, findRichText: true),
    );
    await tester.pumpAndSettle();
    expect(find.byType(CreatePoolScreen), findsOneWidget);
    expect(find.text(Strings.inTheMoodFor('Beer')), findsOneWidget);

    // A private place switches verified-only on and wants an address.
    await tester.tap(find.text(Strings.privatePlaceOption));
    await tester.pumpAndSettle();
    expect(find.text(Strings.privateNeedsVerified), findsOneWidget);
    expect(find.text(Strings.needAddress), findsOneWidget);
    await tester.tap(find.text(Strings.samePlace));
    await tester.tap(find.text(Strings.inOneHour));
    await tester.pumpAndSettle();

    await tester.tap(find.text(Strings.postPool));
    await tester.pumpAndSettle();

    expect(server.store.pools.length, before + 1);
    final pool = server.store.pools.first;
    expect(pool.price.category, 'BEER');
    expect(pool.hostId, 'me');
    expect(find.byType(PoolScreen), findsOneWidget);
    expect(find.text(Strings.stopPool), findsOneWidget); // hosts can stop it
    expect(find.text(Strings.yourPledge), findsOneWidget);
  });
}
