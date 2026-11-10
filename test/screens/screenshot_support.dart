import 'dart:io';

import 'package:drinkchangu/common/functions/app_services.dart';
import 'package:drinkchangu/common/functions/demo/demo_server.dart';
import 'package:drinkchangu/common/functions/demo/demo_store.dart';
import 'package:drinkchangu/feature_login/functions/demo_auth_gateway.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Loads the bundled Inter Tight (and Material icons) so screenshots show
/// real type instead of the test font's boxes.
Future<void> loadAppFonts() async {
  final inter = FontLoader('InterTight');
  for (final w in [300, 400, 500, 600, 700, 800, 900]) {
    inter.addFont(_bytes('assets/fonts/InterTight-$w.ttf'));
  }
  await inter.load();
  final flutterRoot = Platform.environment['FLUTTER_ROOT'];
  final icons = File(
    '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  if (icons.existsSync()) {
    await (FontLoader('MaterialIcons')..addFont(_bytes(icons.path))).load();
  }
}

Future<ByteData> _bytes(String path) async =>
    ByteData.sublistView(await File(path).readAsBytes());

/// A Pixel-ish phone: 390 x 844 logical points.
void usePhone(WidgetTester tester) {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

AppServices demoServices({DemoServer? server, bool signedIn = false}) =>
    AppServices(
      api: server ?? DemoServer(latency: Duration.zero),
      auth: DemoAuthGateway(signedIn: signedIn),
      demo: true,
      locate: () async => (at: (lat: -13.9483, lng: 33.7802), error: null),
    );

/// A demo backend where the user has already onboarded.
DemoServer onboardedServer() {
  final store = DemoStore.seeded();
  store.me
    ..onboarded = true
    ..dateOfBirth = DateTime(1998, 3, 14)
    ..favouriteCategories = ['GIN', 'BEER']
    ..budget = 'MID';
  return DemoServer(store: store, latency: Duration.zero);
}
