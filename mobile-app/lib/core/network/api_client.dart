import 'package:dio/dio.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'api_endpoints.dart';

class ApiClient {
  final Dio _dio;
  final SupabaseClient _supabase;

  // Initialise the shared API client
  ApiClient({required String baseUrl, required this._supabase})
    : _dio = Dio(
        BaseOptions(
          baseUrl: baseUrl,

          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 15),
          sendTimeout: const Duration(seconds: 15),

          followRedirects: false,

          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
          },
        ),
      ) {
    // Validate the backend URL
    final uri = Uri.tryParse(baseUrl);

    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment) {
      throw ArgumentError('A valid HTTPS backend URL is required.');
    }

    _setupInterceptors();
  }

  // Automatically attach the JWT access token
  void _setupInterceptors() {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final session = _supabase.auth.currentSession;

          // Prevent requests without a valid session
          if (session == null || session.isExpired) {
            handler.reject(
              DioException(
                requestOptions: options,
                type: DioExceptionType.cancel,
                message: 'Please sign in again.',
              ),
            );

            return;
          }

          // Only send credentials to the configured backend
          final backendUri = Uri.parse(_dio.options.baseUrl);

          if (options.uri.origin != backendUri.origin) {
            handler.reject(
              DioException(
                requestOptions: options,
                type: DioExceptionType.cancel,
                message: 'Unexpected API destination.',
              ),
            );

            return;
          }

          // Attach the authenticated user's JWT
          options.headers['Authorization'] = 'Bearer ${session.accessToken}';

          handler.next(options);
        },
      ),
    );
  }

  // GET - Retrieve customer jewellery
  Future<Response<Map<String, dynamic>>> getVaultItems({
    String? provenanceType,
  }) async {
    return _dio.get<Map<String, dynamic>>(
      ApiEndpoints.vaultItems,

      queryParameters: {'provenance_type': ?provenanceType},
    );
  }

  // PATCH - Update private jewellery notes
  Future<Response<Map<String, dynamic>>> updatePrivateNote({
    required String assetUuid,
    required String privateNote,
  }) async {
    return _dio.patch<Map<String, dynamic>>(
      ApiEndpoints.updatePrivateNote(assetUuid),

      data: {'private_note': privateNote},
    );
  }

  // Close the HTTP client when no longer needed
  void dispose() {
    _dio.close();
  }
}
