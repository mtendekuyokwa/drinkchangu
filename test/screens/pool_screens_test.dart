@Tags(['screenshots'])
library;

import 'package:drinkchangu/common/functions/demo/demo_store.dart';
import 'package:drinkchangu/constants/strings.dart';
import 'package:drinkchangu/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'screenshot_support.dart';

void main() {
  setUpAll(loadAppFonts);

  testWidgets('pool screens', (tester) async {
    usePhone(tester);
    final server = onboardedServer();
    final store = server.store;
    store.me.verificationStatus = 'VERIFIED';
    // Already in the wine pool, to show My pools.
    store.pools
        .firstWhere((p) => p.id == 'pool-wine')
        .members
        .add(DemoMember(store.mePerson, 4000));
    await tester.pumpWidget(
      DrinkchanguApp(services: demoServices(server: server, signedIn: true)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.textContaining(' · details'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/20_pool.png'),
    );

    for (var i = 0; i < 60; i++) {
      await tester.tap(find.byTooltip(Strings.raisePledge));
      await tester.pump();
    }
    await tester.tap(find.text(Strings.imIn));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/21_funded.png'),
    );
    await tester.tap(find.byTooltip(Strings.close));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/22_pool_member.png'),
    );

    await tester.tap(find.byTooltip(Strings.back));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(Strings.navPools));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/23_my_pools.png'),
    );
  });
}
