import 'package:flutter_test/flutter_test.dart';
import 'package:dio/dio.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:aurum_mobile/core/network/api_client.dart';
import 'package:aurum_mobile/core/network/api_endpoints.dart';

void main() {

  group('AURUM API Endpoint Tests', () {

    // Test 1: Check the vault endpoint
    test('Vault items endpoint is correct', () {
      expect(
        ApiEndpoints.vaultItems,
        '/api/v1/vault/items',
      );
    });

    // Test 2: Check the private note endpoint
    test('Private note endpoint includes asset ID', () {
      final endpoint =
          ApiEndpoints.updatePrivateNote('AU-000452');

      expect(
        endpoint,
        '/api/v1/vault/items/AU-000452/notes',
      );
    });

    // Test 3: Check URL encoding
    test('Special characters are safely encoded', () {
      final endpoint =
          ApiEndpoints.updatePrivateNote('AU/123');

      expect(
        endpoint,
        '/api/v1/vault/items/AU%2F123/notes',
      );
    });
  });

  group('AURUM API Client Tests', () {

    late SupabaseClient supabase;
    late ApiClient apiClient;

    setUp(() {
      // Dummy configuration for local testing only
      supabase = SupabaseClient(
        'https://example.supabase.co',
        'dummy-test-key',
      );

      apiClient = ApiClient(
        baseUrl: 'https://api.example.com',
        supabase: supabase,
      );
    });

    tearDown(() async {
      apiClient.dispose();
      await supabase.dispose();
    });

    // Test 4: Reject insecure backend URLs
    test('Rejects HTTP backend URLs', () {
      expect(
        () => ApiClient(
          baseUrl: 'http://api.example.com',
          supabase: supabase,
        ),
        throwsArgumentError,
      );
    });

    // Test 5: Reject invalid backend URLs
    test('Rejects invalid backend URLs', () {
      expect(
        () => ApiClient(
          baseUrl: 'invalid-url',
          supabase: supabase,
        ),
        throwsArgumentError,
      );
    });

    // Test 6: Prevent unauthenticated vault requests
    test('Blocks vault access without authentication', () async {
      await expectLater(
        apiClient.getVaultItems(),
        throwsA(
          isA<DioException>().having(
            (error) => error.type,
            'exception type',
            DioExceptionType.cancel,
          ),
        ),
      );
    });

    // Test 7: Prevent unauthenticated note updates
    test('Blocks note updates without authentication', () async {
      await expectLater(
        apiClient.updatePrivateNote(
          assetUuid: 'AU-000452',
          privateNote: 'Test jewellery note',
        ),
        throwsA(
          isA<DioException>().having(
            (error) => error.type,
            'exception type',
            DioExceptionType.cancel,
          ),
        ),
      );
    });
  });
}