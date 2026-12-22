class ApiEndpoints {
  ApiEndpoints._();

  // Customer Gold Vault
  static const String vaultItems =
      '/api/v1/vault/items';

  // Update private jewellery notes
  static String updatePrivateNote(String assetUuid) {
    return '/api/v1/vault/items/'
        '${Uri.encodeComponent(assetUuid)}/notes';
  }
}