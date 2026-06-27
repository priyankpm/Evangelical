import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../common_utility/auth_helper.dart';
import '../provider.dart';

class SupabaseService {
  SupabaseService(this.ref);

  final dynamic ref;
  final SupabaseClient _client = Supabase.instance.client;

  bool _isRefreshing = false;

  Future<dynamic> _invokeFunction({
    required BuildContext context,
    required String functionName,
    required HttpMethod method,
    Map<String, dynamic>? body,
    Map<String, String>? headers,
    bool isRetry = false,
  }) async {
    try {
      final response = await _client.functions.invoke(
        functionName,
        method: method,
        body: body,
        headers: headers,
      );

      debugPrint(
        "✅ Supabase [$method] '$functionName' response: ${response.data}",
      );
      return response.data;
    } on FunctionException catch (fe) {
      print('===fe=====${fe}');

      if (fe.status == 401 && !isRetry) {
        debugPrint('🚨 41 SUPABASE 401 Unauthorized - Attempting token refresh');

        try {
          if (_isRefreshing) {
            debugPrint('⏳ Token refresh already in progress, waiting...');
            await Future.delayed(const Duration(milliseconds: 500));
            return await _invokeFunction(
              context: context,
              functionName: functionName,
              method: method,
              body: body,
              headers: headers,
              isRetry: true,
            );
          }

          _isRefreshing = true;

          final refreshed = await _refreshTokenAndRetry();

          _isRefreshing = false;

          if (!refreshed) {
            debugPrint('❌ Token refresh failed - Session expired');
            _handleUnauthorized(context);
            return null;
          }

          debugPrint('Token refreshed successfully - Retrying Supabase request');
          final retryResult = await _invokeFunction(
            context: context,
            functionName: functionName,
            method: method,
            body: body,
            headers: headers,
            isRetry: true,
          );

          return retryResult;
        } catch (refreshError) {
          _isRefreshing = false;
          debugPrint('❌ Error during token refresh process: $refreshError');
          _handleUnauthorized(context);
          return null;
        }
      } else if (fe.status == 401 && isRetry) {
        debugPrint('🚨 401 after retry - Session definitely expired');
        _handleUnauthorized(context);
        return null;
      }

      _raiseForStatus(fe, context);
      return null;
    } catch (e) {
      debugPrint('❌ Exception during Supabase request: $e');
      _showSnackBar(context, 'Server Error, Please try again');
      return null;
    }
  }

  // ------------------------
  // PUBLIC METHODS
  // ------------------------
  Future<dynamic> get(
    BuildContext context, {
    required String functionName,
    Map<String, String>? headers,
  }) {
    return _invokeFunction(
      context: context,
      functionName: functionName,
      method: HttpMethod.get,
      headers: headers,
    );
  }

  Future<dynamic> post(
    BuildContext context, {
    required String functionName,
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) {
    return _invokeFunction(
      context: context,
      functionName: functionName,
      method: HttpMethod.post,
      body: body,
      headers: headers,
    );
  }

  Future<dynamic> put(
    BuildContext context, {
    required String functionName,
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) {
    return _invokeFunction(
      context: context,
      functionName: functionName,
      method: HttpMethod.put,
      body: body,
      headers: headers,
    );
  }

  Future<dynamic> patch(
    BuildContext context, {
    required String functionName,
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) {
    return _invokeFunction(
      context: context,
      functionName: functionName,
      method: HttpMethod.patch,
      body: body,
      headers: headers,
    );
  }

  Future<dynamic> delete(
    BuildContext context, {
    required String functionName,
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) {
    return _invokeFunction(
      context: context,
      functionName: functionName,
      method: HttpMethod.delete,
      body: body,
      headers: headers,
    );
  }

  // ------------------------
  // ERROR HANDLING
  // ------------------------
  void _raiseForStatus(FunctionException exception, BuildContext context) {
    final int statusCode = exception.status;
    debugPrint("❌ Supabase Error [$statusCode]: ${exception.details}");

    if (statusCode == 401) {
      debugPrint('🚨 401 Unauthorized - Session expired');
      _handleUnauthorized(context);
    } else if (statusCode == 400) {
      _showSnackBar(context, 'Server Error, Please try again');
    } else if (statusCode == 404) {
      _showSnackBar(context, 'Server Error, Please try again');
    } else if (statusCode >= 500) {
      _showSnackBar(context, 'Server Error, Please try again');
    } else {
      _showSnackBar(context, 'Server Error, Please try again');
    }
  }

  void _handleUnauthorized(BuildContext context) {
    AuthHelper.handleUnauthorized(ref);
    _showSnackBar(context, 'Session expired. Please login again.');
  }
  void _showSnackBar(BuildContext context, String message) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.redAccent,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  Future<bool> _refreshTokenAndRetry() async {
    try {
      final result = await AuthHelper.refreshSession(ref);
      if (result) {
        await Future.delayed(const Duration(milliseconds: 100));
      }
      return result;
    } catch (e) {
      debugPrint('Token refresh error: $e');
      return false;
    }
  }
}

final supabaseServiceProvider = Provider<SupabaseService>((ref) {
  return SupabaseService(ref);
});