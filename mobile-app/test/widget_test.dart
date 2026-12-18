import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aurum_mobile/main.dart';

void main() {
  testWidgets('AURUM bottom navigation works correctly',
      (WidgetTester tester) async {

    await tester.pumpWidget(const MyApp());

    expect(find.text('My Gold Vault'), findsOneWidget);

    await tester.tap(find.text('News'));
    await tester.pumpAndSettle();
    expect(find.text('Gold Rates & News'), findsOneWidget);

    await tester.tap(find.text('Activity'));
    await tester.pumpAndSettle();
    expect(find.text('My Activity'), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('My Profile'), findsOneWidget);

    await tester.tap(find.text('Vault'));
    await tester.pumpAndSettle();
    expect(find.text('My Gold Vault'), findsOneWidget);

    expect(find.byType(NavigationBar), findsOneWidget);
  });
}