import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aurum_mobile/navigation/main_navigation.dart';
import 'package:aurum_mobile/features/vault/screens/vault_screen.dart';

void main() {
  testWidgets(
    'AURUM bottom navigation works correctly',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: MainNavigation(),
        ),
      );

      await tester.pumpAndSettle();

      // Verify the vault dashboard.
      expect(find.byType(VaultScreen), findsOneWidget);
      expect(find.text('My collection'), findsOneWidget);

      // Navigate to News.
      await tester.tap(find.text('News'));
      await tester.pumpAndSettle();

      expect(find.text('Gold Rates & News'), findsOneWidget);

      // Navigate to Activity.
      await tester.tap(find.text('Activity'));
      await tester.pumpAndSettle();

      expect(find.text('My Activity'), findsOneWidget);

      // Navigate to Profile.
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();

      expect(find.text('My Profile'), findsOneWidget);

      // Return to the vault dashboard.
      await tester.tap(find.text('Vault'));
      await tester.pumpAndSettle();

      expect(find.byType(VaultScreen), findsOneWidget);
      expect(find.text('My collection'), findsOneWidget);
    },
  );
}