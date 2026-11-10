import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:imosys_flutter_package/imosys_flutter_package.dart';

import 'package:drinkchangu/main.dart';

void main() {
  testWidgets('App renders inside ImosysAppWrapper', (tester) async {
    await tester.pumpWidget(
      ImosysAppWrapper(
        config: ImosysConfig(
          defaultFontSize: 14,
          defaultFontColor: Colors.black87,
          primaryColor: Colors.deepPurple,
          defaultHorizontalPadding: 16,
          defaultVerticalPadding: 12,
          defaultHorizontalMargin: 16,
          defaultVerticalMargin: 8,
          defaultContainerRadius: 12,
        ),
        child: const MyApp(),
      ),
    );

    expect(find.text('Hello, Imosys!'), findsOneWidget);
    expect(find.text('Get started'), findsOneWidget);
  });
}
