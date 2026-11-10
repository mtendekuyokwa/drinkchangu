import 'package:drinkchangu/constants/strings.dart';
import 'package:drinkchangu/feature_pools/screens/pool_screen.dart';
import 'package:drinkchangu/main.dart';
import 'package:flutter_test/flutter_test.dart';

import 'screens/screenshot_support.dart';

void main() {
  testWidgets('alerts show unread, open the pool and mark read', (
    tester,
  ) async {
    usePhone(tester);
    final server = onboardedServer();
    await tester.pumpWidget(
      DrinkchanguApp(services: demoServices(server: server, signedIn: true)),
    );
    await tester.pumpAndSettle();

    expect(
      find.bySemanticsLabel('${Strings.navAlerts}, 2 new'),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip(Strings.navAlerts));
    await tester.pumpAndSettle();
    expect(
      find.text('Someone wants gin, 200 m away'),
      findsOneWidget,
    ); // the hero alert

    await tester.tap(find.text('Someone wants gin, 200 m away'));
    await tester.pumpAndSettle();
    expect(find.byType(PoolScreen), findsOneWidget);
    expect(server.store.notes.firstWhere((n) => n.id == 'n1').read, isTrue);

    await tester.tap(find.byTooltip(Strings.back));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.markAllRead));
    await tester.pumpAndSettle();
    expect(server.store.notes.every((n) => n.read), isTrue);
    expect(find.text(Strings.markAllRead), findsNothing);
  });
}
