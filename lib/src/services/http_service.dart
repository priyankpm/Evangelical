// services/http_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../common_utility/auth_helper.dart';
import '../provider.dart';

/// Centralized HTTP service with automatic token injection and 401 handling
class HttpService {
  HttpService(this.ref);

  final dynamic ref;
  static const String baseUrl =
      'http://whiskers-dev.onesol.in:8000/functions/v1';

  /// GET request with automatic token injection and 401 handling
  Future<http.Response> get(
    String endpoint, {
    Map<String, String>? additionalHeaders,
  }) async {
    return _executeRequest(
      () async {
        final url = Uri.parse('$baseUrl$endpoint');
        final headers = await _buildHeaders(additionalHeaders);
        ref.read(loggerProvider).i('🌐 GET Request: $url');
        return await http
            .get(url, headers: headers)
            .timeout(const Duration(seconds: 30));
      },
      'GET',
      endpoint,
      additionalHeaders: additionalHeaders,
    );
  }

  /// POST request with automatic token injection and 401 handling
  Future<http.Response> post(
    String endpoint, {
    Map<String, dynamic>? body,
    Map<String, String>? additionalHeaders,
    dynamic body2,
  }) async {
    return _executeRequest(
      () async {
        final url = Uri.parse('$baseUrl$endpoint');
        final headers = await _buildHeaders(additionalHeaders);
        ref.read(loggerProvider).i('🌐 POST Request: $url');
        ref.read(loggerProvider).d('📤 Request Body: ${body ?? body2}');
        return await http
            .post(
              url,
              headers: headers,
              body: body != null ? json.encode(body) : json.encode(body2),
            )
            .timeout(const Duration(seconds: 30));
      },
      'POST',
      endpoint,
      body: body,
      body2: body2,
      additionalHeaders: additionalHeaders,
    );
  }

  /// PUT request with automatic token injection and 401 handling
  Future<http.Response> put(
    String endpoint, {
    Map<String, dynamic>? body,
    Map<String, String>? additionalHeaders,
  }) async {
    return _executeRequest(
      () async {
        final url = Uri.parse('$baseUrl$endpoint');
        final headers = await _buildHeaders(additionalHeaders);
        ref.read(loggerProvider).i('🌐 PUT Request: $url');
        ref.read(loggerProvider).d('📤 Request Body: $body');
        return await http
            .put(url, headers: headers, body: json.encode(body))
            .timeout(const Duration(seconds: 30));
      },
      'PUT',
      endpoint,
      body: body,
      additionalHeaders: additionalHeaders,
    );
  }

  /// PATCH request with automatic token injection and 401 handling
  Future<http.Response> patch(
    String endpoint, {
    Map<String, dynamic>? body,
    Map<String, String>? additionalHeaders,
  }) async {
    return _executeRequest(
      () async {
        final url = Uri.parse('$baseUrl$endpoint');
        final headers = await _buildHeaders(additionalHeaders);
        ref.read(loggerProvider).i('🌐 PATCH Request: $url');
        ref.read(loggerProvider).d('📤 Request Body: $body');
        return await http
            .patch(url, headers: headers, body: json.encode(body))
            .timeout(const Duration(seconds: 30));
      },
      'PATCH',
      endpoint,
      body: body,
      additionalHeaders: additionalHeaders,
    );
  }

  /// DELETE request with automatic token injection and 401 handling
  Future<http.Response> delete(
    String endpoint, {
    Map<String, dynamic>? body,
    Map<String, String>? additionalHeaders,
  }) async {
    return _executeRequest(
      () async {
        final url = Uri.parse('$baseUrl$endpoint');
        final headers = await _buildHeaders(additionalHeaders);
        ref.read(loggerProvider).i('🌐 DELETE Request: $url');
        return await http
            .delete(
              url,
              headers: headers,
              body: body != null ? json.encode(body) : null,
            )
            .timeout(const Duration(seconds: 30));
      },
      'DELETE',
      endpoint,
      body: body,
      additionalHeaders: additionalHeaders,
    );
  }

  /// Build headers with automatic token injection
  Future<Map<String, String>> _buildHeaders(
    Map<String, String>? additionalHeaders,
  ) async {
    final headers = <String, String>{'Content-Type': 'application/json'};

    // Add additional headers if provided
    if (additionalHeaders != null) {
      headers.addAll(additionalHeaders);
    }

    // Get access token from SharedPreferences
    final sharedPreferencesService = ref.read(sharedPreferencesServiceProvider);
    final accessToken = await sharedPreferencesService.getAccessToken();

    // Add Authorization header if token exists
    if (accessToken != null && accessToken.isNotEmpty) {
      headers['Authorization'] = 'Bearer $accessToken';
    }

    return headers;
  }

  Future<http.Response> _executeRequest(
    Future<http.Response> Function() request,
    String method,
    String endpoint, {
    Map<String, dynamic>? body,
    dynamic body2,
    Map<String, String>? additionalHeaders,
  }) async {
    try {
      final response = await request();
      final logger = ref.read(loggerProvider);

      logger.i('📡 $method Response: ${response.statusCode}');
      logger.d('📦 Response Body: ${response.body}');

      if (response.statusCode == 401) {
        logger.w('🚨 HTTP 401 Unauthorized - Attempting token refresh');

        final refreshed = await _refreshTokenAndRetry();
        if (!refreshed) {
          logger.e('❌ Token refresh failed - Logging out');
          AuthHelper.handleUnauthorized(ref);
          throw UnauthorizedException('Session expired. Please login again.');
        }

        logger.i('✅ Token refreshed - Rebuilding headers and retrying request');

        final retryHeaders = await _buildHeaders(additionalHeaders);
        
        Future<http.Response> retryRequest() async {
          final url = Uri.parse('$baseUrl$endpoint');
          switch (method) {
            case 'GET':
              return await http.get(url, headers: retryHeaders)
                  .timeout(const Duration(seconds: 30));
            case 'POST':
              return await http.post(url, headers: retryHeaders, body: body != null ? json.encode(body) : json.encode(body2),)
                  .timeout(const Duration(seconds: 30));
            case 'PUT':
              return await http.put(url, headers: retryHeaders, body: json.encode(body))
                  .timeout(const Duration(seconds: 30));
            case 'PATCH':
              return await http.patch(url, headers: retryHeaders, body: json.encode(body))
                  .timeout(const Duration(seconds: 30));
            case 'DELETE':
              return await http.delete(url, headers: retryHeaders, body: body != null ? json.encode(body) : null,)
                  .timeout(const Duration(seconds: 30));
            default:
              throw Exception('Unsupported HTTP method: $method');
          }
        }
        
        final retryResponse = await retryRequest();
        logger.i('📡 $method Retry Response: ${retryResponse.statusCode}');
        
        if (retryResponse.statusCode == 401) {
          AuthHelper.handleUnauthorized(ref);
          throw UnauthorizedException('Session expired. Please login again.');
        }
        
        return retryResponse;
      }

      return response;
    } catch (e) {
      if (e is UnauthorizedException) {
        rethrow;
      }
      ref.read(loggerProvider).e('Server Error, Please try again');
      rethrow;
    }
  }

  Future<bool> _refreshTokenAndRetry() async {
    return AuthHelper.refreshSession(ref);
  }
}

/// Custom exception for 401 Unauthorized errors
class UnauthorizedException implements Exception {
  final String message;

  UnauthorizedException(this.message);

  @override
  String toString() => message;
}

/// Provider for HttpService
final httpServiceProvider = Provider<HttpService>((ref) {
  return HttpService(ref);
});
