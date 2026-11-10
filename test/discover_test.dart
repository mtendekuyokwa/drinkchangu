import 'package:drinkchangu/constants/strings.dart';
import 'package:drinkchangu/feature_pools/screens/pool_screen.dart';
import 'package:drinkchangu/main.dart';
import 'package:flutter_test/flutter_test.dart';

import 'screens/screenshot_support.dart';

void main() {
  testWidgets('skip a pool, then join the next one', (tester) async {
    usePhone(tester);
    final server = onboardedServer();
    await tester.pumpWidget(
      DrinkchanguApp(services: demoServices(server: server, signedIn: true)),
    );
    await tester.pumpAndSettle();

    final total = server.store.pools.where((p) => p.status == 'OPEN').length;
    expect(find.text(Strings.positionDetails(1, total)), findsOneWidget);

    await tester.tap(find.byTooltip(Strings.skipPool));
    await tester.pumpAndSettle();
    expect(find.text(Strings.positionDetails(2, total)), findsOneWidget);
    expect(server.store.skipped, hasLength(1));

    await tester.tap(find.byTooltip(Strings.joinPool));
    await tester.pumpAndSettle();
    // Unverified: the nudge comes first.
    expect(find.text(Strings.joinAnyway), findsOneWidget);
    await tester.tap(find.text(Strings.joinAnyway));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.imIn));
    await tester.pumpAndSettle();

    final joined = server.store.pools
        .where((p) => p.memberFor('me') != null && p.status != 'ENDED')
        .toList();
    expect(joined, hasLength(1));
    // A join that doesn't fill the glass opens the pool.
    expect(find.byType(PoolScreen), findsOneWidget);
    await tester.tap(find.byTooltip(Strings.back));
    await tester.pumpAndSettle();
    expect(find.text(Strings.positionDetails(3, total)), findsOneWidget);
  });

  testWidgets('backing out of the pledge puts the card back', (tester) async {
    usePhone(tester);
    final server = onboardedServer();
    server.store.me.verificationStatus = 'VERIFIED';
    await tester.pumpWidget(
      DrinkchanguApp(services: demoServices(server: server, signedIn: true)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip(Strings.joinPool));
    await tester.pumpAndSettle();
    expect(
      find.text(Strings.imIn),
      findsOneWidget,
    ); // verified: straight to the pledge
    await tester.tapAt(const Offset(10, 10)); // dismiss the sheet
    await tester.pumpAndSettle();
    expect(find.textContaining(' · details'), findsOneWidget);
    expect(
      server.store.pools.where(
        (p) => p.memberFor('me') != null && p.status != 'ENDED',
      ),
      isEmpty,
    );
  });
}
