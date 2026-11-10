@Tags(['screenshots'])
library;

import 'package:drinkchangu/constants/strings.dart';
import 'package:drinkchangu/feature_checkin/screens/checkin_screen.dart';
import 'package:drinkchangu/feature_party/screens/party_screen.dart';
import 'package:drinkchangu/feature_till/screens/till_screen.dart';
import 'package:drinkchangu/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../pool_life_test.dart' show hostingSoon;
import 'screenshot_support.dart';

void main() {
  setUpAll(loadAppFonts);

  testWidgets('till, party and check-in', (tester) async {
    usePhone(tester);
    final server = hostingSoon();
    // Make the demo user a member of the live party too.
    server.store.pool('pool-party')!.party!.roles['me'] = 'MEMBER';
    await tester.pumpWidget(
      DrinkchanguApp(services: demoServices(server: server, signedIn: true)),
    );
    await tester.pumpAndSettle();
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);

    nav.push(
      MaterialPageRoute<void>(
        builder: (_) => const TillScreen(
          poolId: 'pool-gordons',
          place: 'Chipiku Area 47',
          canManage: true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.imHere));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/60_till.png'),
    );
    nav.pop();
    await tester.pumpAndSettle();

    nav.push(
      MaterialPageRoute<void>(
        builder: (_) =>
            PartyScreen(partyId: 'party-kumbali', onOpenRound: (_) {}),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/61_party.png'),
    );
    nav.pop();
    await tester.pumpAndSettle();

    nav.push(
      MaterialPageRoute<void>(
        builder: (_) => const CheckinScreen(poolId: 'pool-past'),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/62_checkin.png'),
    );
  });
}
