import 'dart:typed_data';

import 'package:drinkchangu/common/functions/app_services.dart';
import 'package:drinkchangu/constants/strings.dart';
import 'package:drinkchangu/feature_login/functions/demo_auth_gateway.dart';
import 'package:drinkchangu/main.dart';
import 'package:flutter_test/flutter_test.dart';

import 'screens/screenshot_support.dart';

void main() {
  testWidgets('verify from the profile badge: ID, selfie, then pending', (
    tester,
  ) async {
    usePhone(tester);
    final server = onboardedServer();
    final picks = <bool>[];
    final services = AppServices(
      api: server,
      auth: DemoAuthGateway(signedIn: true),
      demo: true,
      locate: () async => (at: (lat: -13.9483, lng: 33.7802), error: null),
      pickPhoto: ({required bool camera, bool front = false}) async {
        picks.add(front);
        return Uint8List.fromList([0xFF, 0xD8, 0xFF]);
      },
    );
    await tester.pumpWidget(DrinkchanguApp(services: services));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip(Strings.navProfile));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.getVerifiedLink));
    await tester.pumpAndSettle();

    await tester.tap(find.text(Strings.addMyId));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.chooseFromGallery));
    await tester.pumpAndSettle();
    expect(find.text(Strings.idAdded), findsOneWidget);

    await tester.tap(find.text(Strings.takeMySelfie));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel(Strings.takeSelfie));
    await tester.pumpAndSettle();

    expect(picks, [false, true]); // the selfie used the front camera
    expect(server.store.me.verificationStatus, 'PENDING');
    expect(
      find.textContaining(Strings.checkingBold, findRichText: true),
      findsOneWidget,
    );

    await tester.tap(find.text(Strings.done));
    await tester.pumpAndSettle();
    expect(find.text(Strings.pendingLink), findsOneWidget);
  });

  testWidgets('settings save through the API', (tester) async {
    usePhone(tester);
    final server = onboardedServer();
    await tester.pumpWidget(
      DrinkchanguApp(services: demoServices(server: server, signedIn: true)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(Strings.navProfile));
    await tester.pumpAndSettle();

    await tester.tap(find.text(Strings.drinkAlerts));
    await tester.pumpAndSettle();
    expect(server.store.me.alertsEnabled, isFalse);

    await tester.tap(find.text(Strings.distance));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.km(10)).last);
    await tester.pumpAndSettle();
    expect(server.store.me.radiusKm, 10);
  });
}
