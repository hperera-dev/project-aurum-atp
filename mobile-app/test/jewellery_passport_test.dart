import 'package:aurum_mobile/features/vault/data/mock_vault_data.dart';
import 'package:aurum_mobile/features/vault/data/private_note_repository.dart';
import 'package:aurum_mobile/features/vault/screens/jewellery_passport_screen.dart';
import 'package:aurum_mobile/main_preview.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _FailOnce extends MemoryPrivateNoteRepository {
  bool fail = true;
  @override
  Future<String> updatePrivateNote({
    required String assetUuid,
    required String privateNote,
  }) async {
    if (fail) {
      fail = false;
      throw Exception('Offline');
    }
    return super.updatePrivateNote(
      assetUuid: assetUuid,
      privateNote: privateNote,
    );
  }
}

void main() {
  Future<void> tap(WidgetTester t, String label) async {
    final target = find.text(label);
    await t.ensureVisible(target);
    await t.pumpAndSettle();
    await t.tap(target);
    await t.pumpAndSettle();
  }

  Future<void> back(WidgetTester t) async {
    await t.tap(find.byType(BackButton));
    await t.pumpAndSettle();
    expect(find.text('My collection'), findsOneWidget);
  }

  Future<void> preview(WidgetTester t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 850);
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(const AurumPreviewApp());
    await t.pumpAndSettle();
  }

  testWidgets('Filtered list opens correct passport and back preserves C02', (
    t,
  ) async {
    await preview(t);
    await tap(t, 'Raja');
    await t.tap(find.byTooltip('List view'));
    await t.pumpAndSettle();
    await tap(t, 'Necklace');
    for (final label in [
      'Jewellery Passport',
      'Raja Jewellers',
      'Bambalapitiya',
      '#NK-2045',
      'Birthday gift',
      '10.200 g',
      '12.500 g',
      'Retailer verified',
    ]) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.textContaining('AU-000453'), findsOneWidget);
    await back(t);
    expect(find.text('Bangle'), findsNothing);
    expect(find.text('10.200 g net'), findsOneWidget);
  });

  testWidgets(
    'Add, cancel and edit a note, retaining separate notes across routes',
    (t) async {
      await preview(t);
      await tap(t, 'Ring');
      await tap(t, 'Add note');
      await t.enterText(find.byType(TextField), 'My ring');
      await t.ensureVisible(find.text('Save'));
      await t.pumpAndSettle();
      await t.tap(find.text('Save'));
      await t.pump();
      expect(find.text('Saving…'), findsOneWidget);
      await t.pumpAndSettle();
      expect(find.text('Note saved'), findsOneWidget);
      await back(t);
      await tap(t, 'Bangle');
      expect(find.text('Gift from Amma - Dec 2026'), findsOneWidget);
      expect(find.text('My ring'), findsNothing);
      await tap(t, 'Edit note');
      await t.enterText(find.byType(TextField), 'Box 1');
      await tap(t, 'Save');
      await back(t);
      await tap(t, 'Ring');
      expect(find.text('My ring'), findsOneWidget);
      await tap(t, 'Edit note');
      await t.enterText(find.byType(TextField), 'Discard');
      await tap(t, 'Cancel');
      expect(find.text('My ring'), findsOneWidget);
      await tap(t, 'Edit note');
      expect(
        t.widget<TextField>(find.byType(TextField)).controller!.text,
        'My ring',
      );
      await t.enterText(find.byType(TextField), 'Box 2');
      await tap(t, 'Save');
      await back(t);
      await tap(t, 'Bangle');
      expect(find.text('Box 1'), findsOneWidget);
      await back(t);
      await tap(t, 'Ring');
      expect(find.text('Box 2'), findsOneWidget);
    },
  );

  testWidgets('Failed save retains draft and original until retry succeeds', (
    t,
  ) async {
    final item = MockVaultData.vault.items.first;
    final notes = _FailOnce();
    await t.pumpWidget(
      MaterialApp(
        home: JewelleryPassportScreen(item: item, notes: notes, isDemo: true),
      ),
    );
    await tap(t, 'Edit note');
    await t.enterText(find.byType(TextField), 'Keep draft');
    await tap(t, 'Save');
    expect(find.textContaining('Could not save'), findsOneWidget);
    expect(find.text('Keep draft'), findsOneWidget);
    expect(notes.read(item), item.privateNote);
    await tap(t, 'Save');
    expect(notes.read(item), 'Keep draft');
    expect(find.text('Note saved'), findsOneWidget);
  });

  testWidgets(
    'Note actions remain reachable on a narrow screen with keyboard',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(320, 640);
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      addTearDown(t.view.resetViewInsets);
      await t.pumpWidget(
        MaterialApp(
          home: JewelleryPassportScreen(
            item: MockVaultData.vault.items.first,
            notes: MemoryPrivateNoteRepository(),
            isDemo: true,
          ),
        ),
      );
      await tap(t, 'Edit note');
      t.view.viewInsets = const FakeViewPadding(bottom: 290);
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), 'First line\nSecond line');
      await tap(t, 'Save');
      expect(find.text('Note saved'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
}
