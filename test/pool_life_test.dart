import 'package:drinkchangu/common/functions/demo/demo_server.dart';
import 'package:drinkchangu/common/functions/demo/demo_store.dart';
import 'package:drinkchangu/constants/strings.dart';
import 'package:drinkchangu/feature_checkin/screens/checkin_screen.dart';
import 'package:drinkchangu/feature_party/screens/party_screen.dart';
import 'package:drinkchangu/feature_till/screens/till_screen.dart';
import 'package:drinkchangu/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'screens/screenshot_support.dart';

/// Makes the demo user host of the gin pool, meeting in half an hour, with
/// Tiwonge (who turns up) and Thoko (who doesn't).
DemoServer hostingSoon() {
  final server = onboardedServer();
  final store = server.store;
  final gin = store.pool('pool-gordons')!;
  gin.meetupAt = DateTime.now().add(const Duration(minutes: 30));
  gin.members
    ..clear()
    ..addAll([
      DemoMember(store.mePerson, 8000, role: 'HOST'),
      DemoMember(store.person('p-tiwonge')!, 8000),
      DemoMember(store.person('p-thoko')!, 8000),
    ]);
  gin.settleStatus();
  return server;
}

Future<void> openHostedPool(WidgetTester tester) async {
  await tester.tap(find.byTooltip(Strings.navPools));
  await tester.pumpAndSettle();
  await tester.tap(find.text(Strings.hosting(1)));
  await tester.pumpAndSettle();
  await tester.tap(find.textContaining("Gordon's", findRichText: true).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('at the till: arrive, split for the no-show, pay', (
    tester,
  ) async {
    usePhone(tester);
    tester.view.physicalSize = const Size(1170, 3600);
    final server = hostingSoon();
    await tester.pumpWidget(
      DrinkchanguApp(services: demoServices(server: server, signedIn: true)),
    );
    await tester.pumpAndSettle();
    await openHostedPool(tester);

    await tester.tap(find.text(Strings.atTheTill));
    await tester.pumpAndSettle();
    expect(find.byType(TillScreen), findsOneWidget);
    await tester.tap(find.text(Strings.imHere));
    await tester.pumpAndSettle();
    expect(find.text(Strings.hereOf(2, 3)), findsOneWidget);

    await tester.tap(find.text(Strings.somebodyMissing));
    await tester.pumpAndSettle();
    expect(find.text(Strings.isntHere('Thoko')), findsOneWidget);
    await tester.tap(find.text(Strings.goWithThis));
    await tester.pumpAndSettle();
    // Thoko's 8,000 is split between the two who came: +4,000 each.
    expect(find.text('+4,000'), findsNWidgets(2));

    await tester.tap(find.text(Strings.wevePaid));
    await tester.pumpAndSettle();
    expect(server.store.pool('pool-gordons')!.paidAt, isNotNull);
    expect(find.text(Strings.paidDone), findsOneWidget);
  });

  testWidgets('host starts a party and posts a round', (tester) async {
    usePhone(tester);
    tester.view.physicalSize = const Size(1170, 3600);
    final server = hostingSoon();
    await tester.pumpWidget(
      DrinkchanguApp(services: demoServices(server: server, signedIn: true)),
    );
    await tester.pumpAndSettle();
    await openHostedPool(tester);

    await tester.tap(find.text(Strings.startTheParty));
    await tester.pumpAndSettle();
    expect(find.byType(PartyScreen), findsOneWidget);
    expect(
      find.text(Strings.liveYourRole(Strings.youreTheHost)),
      findsOneWidget,
    );

    await tester.tap(find.text(Strings.postRound));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Carlsberg Green, crate of 12'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.postRound).last);
    await tester.pumpAndSettle();
    final party = server.store.pool('pool-gordons')!.party!;
    expect(party.rounds, hasLength(2));
    expect(party.rounds.last.status, anyOf('OPEN', 'FUNDED'));

    await tester.tap(find.text(Strings.endNow));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.endNow).last);
    await tester.pumpAndSettle();
    expect(party.ended, isTrue);
    expect(find.text(Strings.partyOver), findsOneWidget);
  });

  testWidgets('how was the crew: came, no-show and stars', (tester) async {
    usePhone(tester);
    tester.view.physicalSize = const Size(1170, 3600);
    final server = onboardedServer();
    await tester.pumpWidget(
      DrinkchanguApp(services: demoServices(server: server, signedIn: true)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(Strings.navPools));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(Strings.past));
    await tester.tap(find.text(Strings.past));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Malawi Gin', findRichText: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.howWasTheCrew));
    await tester.pumpAndSettle();
    expect(find.byType(CheckinScreen), findsOneWidget);

    // The till already knows Tiwonge and Chisomo came; Thoko didn't show.
    await tester.tap(find.text(Strings.noShow).last);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('5 ${Strings.rateStars}').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.sendRatings));
    await tester.pumpAndSettle();

    final reports = server.store.pool('pool-past')!.checkins['me']!;
    expect(reports['p-tiwonge'], (came: true, stars: 5));
    expect(reports['p-thoko']?.came, isFalse);
  });
}
