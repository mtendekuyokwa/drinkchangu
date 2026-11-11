import 'dart:async';
import 'dart:convert';

import 'package:drinkchangu/common/functions/app_services.dart';
import 'package:drinkchangu/constants/strings.dart';
import 'package:drinkchangu/feature_create_pool/screens/add_venue_screen.dart';
import 'package:drinkchangu/feature_login/functions/demo_auth_gateway.dart';
import 'package:drinkchangu/feature_pools/functions/share_links.dart';
import 'package:drinkchangu/feature_pools/screens/pool_screen.dart';
import 'package:drinkchangu/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'screens/screenshot_support.dart';

/// A real 1x1 PNG, so the avatar can decode it.
final _onePixelPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

void main() {
  test('share links: https host and app scheme', () {
    expect(shareCodeFrom(Uri.parse('https://drinkchangu.app/p/4XK9')), '4XK9');
    expect(shareCodeFrom(Uri.parse('drinkchangu://p/4XK9')), '4XK9');
    expect(shareCodeFrom(Uri.parse('https://example.com/p/4XK9')), isNull);
    expect(shareCodeFrom(Uri.parse('https://drinkchangu.app/about')), isNull);
  });

  testWidgets('a shared link opens the pool and the join carries the code', (
    tester,
  ) async {
    usePhone(tester);
    tester.view.physicalSize = const Size(1170, 3600);
    final server = onboardedServer();
    server.store.me.verificationStatus = 'VERIFIED';
    final links = StreamController<Uri>();
    addTearDown(links.close);
    final services = AppServices(
      api: server,
      auth: DemoAuthGateway(signedIn: true),
      demo: true,
      locate: () async => (at: (lat: -13.9483, lng: 33.7802), error: null),
      links: links.stream,
    );
    await tester.pumpWidget(DrinkchanguApp(services: services));
    await tester.pumpAndSettle();

    final code = 'pool-gordons'.hashCode.abs().toRadixString(36).toUpperCase();
    links.add(Uri.parse('https://drinkchangu.app/p/$code'));
    await tester.pumpAndSettle();
    expect(find.byType(PoolScreen), findsOneWidget);
    expect(tester.widget<PoolScreen>(find.byType(PoolScreen)).shareCode, code);
  });

  testWidgets('add a spot with a price from Start a pool', (tester) async {
    usePhone(tester);
    tester.view.physicalSize = const Size(1170, 3600);
    final server = onboardedServer();
    final before = server.store.venues.length;
    await tester.pumpWidget(
      DrinkchanguApp(services: demoServices(server: server, signedIn: true)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.navMood));
    await tester.pumpAndSettle();
    await tester.tap(
      find.textContaining(Strings.startMyOwnPool, findRichText: true),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.cantFindIt));
    await tester.pumpAndSettle();
    expect(find.byType(AddVenueScreen), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'Kambiri Bar');
    await tester.tap(find.text(Strings.addDrink));
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    await tester.enterText(
      fields.at(fields.evaluate().length - 3),
      'Malawi Gin',
    );
    await tester.enterText(fields.last, '14000');
    await tester.pump();
    await tester.tap(find.text(Strings.save));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.addSpot));
    await tester.pumpAndSettle();

    expect(server.store.venues.length, before + 1);
    final added = server.store.venues.last;
    expect(added.name, 'Kambiri Bar');
    expect(added.prices.single.priceMwk, 14000);
    expect(added.verified, isFalse);
  });

  testWidgets('change the profile photo', (tester) async {
    usePhone(tester);
    final server = onboardedServer();
    final services = AppServices(
      api: server,
      auth: DemoAuthGateway(signedIn: true),
      demo: true,
      locate: () async => (at: (lat: -13.9483, lng: 33.7802), error: null),
      pickPhoto: ({required bool camera, bool front = false}) async =>
          _onePixelPng,
    );
    await tester.pumpWidget(DrinkchanguApp(services: services));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(Strings.navProfile));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel(RegExp(Strings.changePhoto)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.chooseFromGallery));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
    expect(server.store.me.photoUrl, startsWith('demo://photo/'));
  });
}
