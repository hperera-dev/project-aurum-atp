import '../models/jewellery_item.dart';

abstract interface class PrivateNoteRepository {
  String read(JewelleryItem item);

  // Section 3.5 PATCH returns the saved private_note for this asset.
  Future<String> updatePrivateNote({
    required String assetUuid,
    required String privateNote,
  });
}

// Owned by the vault, never shared across customer sessions.
class MemoryPrivateNoteRepository implements PrivateNoteRepository {
  final _saved = <String, String>{};

  @override
  String read(JewelleryItem item) =>
      _saved[item.assetUuid] ?? item.privateNote ?? '';

  @override
  Future<String> updatePrivateNote({
    required String assetUuid,
    required String privateNote,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    return _saved[assetUuid] = privateNote;
  }
}
