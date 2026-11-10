import 'package:drinkchangu/common/functions/demo/demo_store.dart';
import 'package:drinkchangu/constants/strings.dart';
import 'package:drinkchangu/feature_pools/screens/funded_screen.dart';
import 'package:drinkchangu/feature_pools/screens/pool_screen.dart';
import 'package:drinkchangu/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'screens/screenshot_support.dart';

void main() {
  testWidgets('details, fill the glass from the pool screen, then funded', (
    tester,
  ) async {
    usePhone(tester);
    final server = onboardedServer();
    server.store.me.verificationStatus = 'VERIFIED';
    await tester.pumpWidget(
      DrinkchanguApp(services: demoServices(server: server, signedIn: true)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.textContaining(' · details'));
    await tester.pumpAndSettle();
    expect(find.byType(PoolScreen), findsOneWidget);

    // Raise the pledge to the top, then join: that fills the glass.
    final raise = find.byTooltip(Strings.raisePledge);
    for (var i = 0; i < 60; i++) {
      await tester.tap(raise);
      await tester.pump();
    }
    await tester.tap(find.text(Strings.imIn));
    await tester.pumpAndSettle();
    expect(find.byType(FundedScreen), findsOneWidget);

    await tester.tap(find.byTooltip(Strings.close));
    await tester.pumpAndSettle();
    expect(find.text(Strings.yourPledge), findsOneWidget);
  });

  testWidgets('a host stops their pool with a reason', (tester) async {
    usePhone(tester);
    final server = onboardedServer();
    final store = server.store;
    final pool = store.pools.first;
    pool.members
      ..clear()
      ..add(DemoMember(store.mePerson, 5000, role: 'HOST'));
    await tester.pumpWidget(
      DrinkchanguApp(services: demoServices(server: server, signedIn: true)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip(Strings.navPools));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.hosting(1)));
    await tester.pumpAndSettle();
    await tester.tap(
      find.textContaining(pool.price.drinkName.split(',').first).last,
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text(Strings.stopPool), 200);
    await tester.ensureVisible(find.text(Strings.stopPool));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.stopPool));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Not enough people'));
    await tester.tap(find.text(Strings.stopNow));
    await tester.pumpAndSettle();

    expect(pool.status, 'STOPPED');
    expect(pool.stopReason, 'NOT_ENOUGH_PEOPLE');
    await tester.fling(find.byType(ListView).last, const Offset(0, 1500), 3000);
    await tester.pumpAndSettle();
    expect(find.textContaining(Strings.poolStopped), findsOneWidget);
    expect(find.text(Strings.stopPool), findsNothing);
  });
}
