import 'package:aurum_mobile/navigation/main_navigation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Vault filters, layout and value visibility', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 850);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: MainNavigation()));
    await tester.pumpAndSettle();
    expect(find.text('LKR 900,502.26'), findsOneWidget);
    await tester.tap(find.byTooltip('Hide valuation'));
    await tester.pumpAndSettle();
    expect(find.text('LKR 900,502.26'), findsNothing);
    await tester.tap(find.text('Raja'));
    await tester.pumpAndSettle();
    expect(find.text('Bangle'), findsNothing);
    expect(find.text('Necklace'), findsOneWidget);
    expect(find.text('Earrings'), findsOneWidget);
    await tester.tap(find.byTooltip('List view'));
    await tester.pumpAndSettle();
    expect(find.text('10.200 g net'), findsOneWidget);
    await tester.tap(find.text('Vogue'));
    await tester.pumpAndSettle();
    expect(find.text('Bangle'), findsOneWidget);
    expect(find.text('Necklace'), findsNothing);
    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
    expect(find.text('Necklace'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
