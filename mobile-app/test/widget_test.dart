import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aurum_mobile/navigation/main_navigation.dart';

void main() {
  testWidgets(
    'AURUM bottom navigation works correctly',
    (WidgetTester tester) async {

      // Load the navigation screen directly
      await tester.pumpWidget(
        const MaterialApp(
          home: MainNavigation(),
        ),
      );

      // Check the default Vault screen
      expect(find.text('My Gold Vault'), findsOneWidget);

      // Check all four navigation tabs
      expect(find.text('Vault'), findsOneWidget);
      expect(find.text('News'), findsOneWidget);
      expect(find.text('Activity'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);

      // Navigate to News
      await tester.tap(find.text('News'));
      await tester.pumpAndSettle();

      expect(find.text('My Gold Vault'), findsNothing);

      // Navigate back to Vault
      await tester.tap(find.text('Vault'));
      await tester.pumpAndSettle();

      expect(find.text('My Gold Vault'), findsOneWidget);
    },
  );
}