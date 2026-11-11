import 'package:drinkchangu/common/functions/demo/demo_store.dart';
import 'package:drinkchangu/constants/strings.dart';
import 'package:drinkchangu/feature_chat/screens/chat_screen.dart';
import 'package:drinkchangu/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'screens/screenshot_support.dart';

void main() {
  testWidgets('members chat from the pool screen', (tester) async {
    usePhone(tester);
    final server = onboardedServer();
    final wine = server.store.pool('pool-wine')!;
    wine.members.add(DemoMember(server.store.mePerson, 4000));
    await tester.pumpWidget(
      DrinkchanguApp(services: demoServices(server: server, signedIn: true)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(Strings.navPools));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Nederburg', findRichText: true));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip(Strings.poolChat));
    await tester.pumpAndSettle();
    expect(find.byType(ChatScreen), findsOneWidget);
    expect(find.textContaining('black cap'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'On my way');
    await tester.tap(find.byTooltip(Strings.send));
    await tester.pumpAndSettle();
    expect(find.text('On my way'), findsOneWidget);
  });
}
