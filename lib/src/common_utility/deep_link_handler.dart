import 'dart:async';
import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:whiskers_flutter_app/src/common_utility/route_paths.dart';
import 'package:whiskers_flutter_app/src/common_utility/toast_utility.dart';
import 'package:whiskers_flutter_app/src/logger/log_handler.dart';
import 'package:whiskers_flutter_app/src/provider.dart';

class DeepLinkLogger {
  static const String tag = '[DeeeplinkLogger]';
  static final DeepLinkLogger _instance = DeepLinkLogger._();
  factory DeepLinkLogger() => _instance;
  DeepLinkLogger._();

  final AppLinks _appLinks = AppLinks();
  StreamSubscription<Uri>? _sub;
  dynamic _ref; // Can be Ref or WidgetRef
  BuildContext? _context;

  /// Flag to indicate deep link auth is in progress.
  /// Splash screen should wait and not navigate to login while this is true.
  static bool isDeepLinkAuthInProgress = false;

  void start({dynamic ref, BuildContext? context}) {
    _ref = ref;
    _context = context;
    _logInitial();
    _logStream();
  }

  void updateContext(BuildContext context, dynamic ref) {
    _context = context;
    _ref = ref;
  }

  Future<void> _logInitial() async {
    try {
      final uri = await _appLinks.getInitialLink();
      if (uri != null) {
        _printUri('INITIAL', uri);
        await handleUri(uri);
      }
    } catch (e, st) {
      mlog.e('$tag DEEPLINK initial error: $e\n$st');
    }
  }

  void _logStream() {
    _sub = _appLinks.uriLinkStream.listen((uri) async {
      _printUri('STREAM', uri);
      await handleUri(uri);
    }, onError: (e, st) => mlog.e('$tag DEEPLINK stream error: $e\n$st'));
  }

  void _printUri(String source, Uri uri) {
    mlog.i('$tag DEEPLINK $source: $uri');
    mlog.d('$tag   scheme: ${uri.scheme}');
    mlog.d('$tag   host: ${uri.host}');
    mlog.d('$tag   path: ${uri.path}');
    mlog.d('$tag   fragment: ${uri.fragment}');
    mlog.d('$tag   query: ${uri.query}');
    mlog.d('$tag   queryParams: ${uri.queryParameters}');
  }

  Future<void> handleUri(Uri uri) async {
    mlog.d('$tag DEEPLINK HANDLE: ${uri.path} ${uri.queryParameters}');

    // Check for error parameters first
    if (uri.queryParameters.containsKey('error')) {
      await _handleAuthError(uri);
      return;
    }

    // Check for auth callback with code (handles both login and password recovery)
    if (_isSupabaseAuthCallback(uri)) {
      await _handleSupabaseAuth(uri);
      return;
    }

    mlog.i('Unhandled deep link path: ${uri.path}');
  }

  bool _isSupabaseAuthCallback(Uri uri) {
    return uri.queryParameters.containsKey('code');
  }

  Future<void> _handleAuthError(Uri uri) async {
    final error = uri.queryParameters['error'];
    final errorCode = uri.queryParameters['error_code'];
    final errorDescription = uri.queryParameters['error_description'];

    mlog.e('$tag Auth error: $error ($errorCode) - $errorDescription');

    String userMessage = 'Auto login failed';

    // Map error codes to user-friendly messages
    if (errorCode == 'otp_expired') {
      userMessage =
          'Login link expired. Please request a new one or enter credentials.';
    } else if (error == 'access_denied') {
      userMessage = 'Access denied. Please try again.';
    } else if (errorDescription != null) {
      userMessage = errorDescription.replaceAll('+', ' ');
    }

    // Wait a bit to ensure MaterialApp is ready
    await Future.delayed(const Duration(milliseconds: 500));

    // Show error toast - use safe context check
    final context = _getSafeContext();
    if (context != null && context.mounted) {
      try {
        ToastUtility.showErrorToast(context, userMessage);
      } catch (e) {
        mlog.e('Failed to show error toast: $e');
      }

      // Navigate to login screen after a delay
      await Future.delayed(const Duration(seconds: 1));

      if (context.mounted) {
        try {
          Navigator.of(
            context,
          ).pushNamedAndRemoveUntil(RoutePaths.loginScreen, (route) => false);
        } catch (e) {
          mlog.e('Failed to navigate to login: $e');
        }
      }
    }
  }

  Future<void> _handleSupabaseAuth(Uri uri) async {
    mlog.i('$tag 🔐 Handling Supabase auth redirect');

    // Set flag to prevent splash screen from navigating to login
    isDeepLinkAuthInProgress = true;

    try {
      // Process auth callback - this will establish the session
      final response = await Supabase.instance.client.auth.getSessionFromUrl(
        uri,
      );
      final session = response.session;

      mlog.i('$tag ✅ User signed in: ${session.user.id}');
      mlog.d('$tag Redirect type: ${response.redirectType}');
      mlog.d(
        '$tag Redirect type runtimeType: ${response.redirectType.runtimeType}',
      );
      mlog.d('$tag Original URI path: ${uri.path}');

      // Check if this is a password recovery flow
      // Can be detected via:
      // 1. redirectType equals AuthChangeEvent.passwordRecovery enum
      // 2. redirectType string contains 'passwordRecovery'
      // 3. Original deep link path contains 'forgotpassword'
      final redirectTypeStr = response.redirectType?.toString() ?? '';
      final isPasswordRecovery =
          response.redirectType == AuthChangeEvent.passwordRecovery ||
          redirectTypeStr.contains('passwordRecovery') ||
          uri.path.contains('forgotpassword');

      mlog.d(
        '$tag isPasswordRecovery check: $isPasswordRecovery (redirectTypeStr: $redirectTypeStr)',
      );

      if (isPasswordRecovery) {
        mlog.i(
          '$tag 🔑 Password recovery detected, navigating to set password screen',
        );

        // Wait for UI to be ready
        await Future.delayed(const Duration(milliseconds: 500));

        final context = _getSafeContext();
        if (context != null && context.mounted) {
          Navigator.of(context).pushNamedAndRemoveUntil(
            RoutePaths.setNewPasswordScreen,
            (route) => false,
          );
        } else {
          mlog.w('$tag No context available for password reset navigation');
          // Try using navigation service as fallback
          if (_ref != null) {
            try {
              final navService = _ref.read(navigationServiceProvider);
              navService.pushNamedAndRemoveUntil(
                RoutePaths.setNewPasswordScreen,
              );
            } catch (e) {
              mlog.e('$tag Failed to navigate via nav service: $e');
            }
          }
        }

        isDeepLinkAuthInProgress = false;
        return;
      }

      // Regular sign-in flow - session established, AuthStateService will handle navigation
      mlog.i('$tag Auth callback handled, session established');

      // Try to show success toast if context available, but don't fail if it doesn't work
      try {
        await Future.delayed(const Duration(milliseconds: 500));
        final context = _getSafeContext();
        if (context != null && context.mounted) {
          ToastUtility.showSuccessToast(context, 'Login successful!');
        } else {
          mlog.d('$tag No context available for success toast');
        }
      } catch (e) {
        mlog.d('$tag Could not show success toast: $e');
        // Not critical - session is established, AuthStateService will handle the rest
      }
    } catch (e, st) {
      mlog.e('$tag Supabase auth failed: $e\n$st');
      isDeepLinkAuthInProgress = false;

      String errorMessage = 'Auto login failed';

      if (e.toString().contains('expired')) {
        mlog.w('$tag Login link expired');
        errorMessage = 'Login link expired';
      } else if (e.toString().contains('invalid')) {
        mlog.w('$tag Invalid login link');
        errorMessage = 'Invalid login link';
      }

      // Try to show error and navigate, but don't crash if UI not ready
      try {
        await Future.delayed(const Duration(milliseconds: 500));
        final errorContext = _getSafeContext();
        if (errorContext != null && errorContext.mounted) {
          ToastUtility.showErrorToast(errorContext, errorMessage);

          await Future.delayed(const Duration(seconds: 1));

          if (errorContext.mounted) {
            Navigator.of(
              errorContext,
            ).pushNamedAndRemoveUntil(RoutePaths.loginScreen, (route) => false);
          }
        } else {
          mlog.w('$tag No context available, cannot show error or navigate');
        }
      } catch (uiError) {
        mlog.e('$tag UI error handling failed: $uiError');
        // Even if UI fails, at least we logged the auth failure
      }
    }
  }

  /// Get a safe context that has ScaffoldMessenger
  BuildContext? _getSafeContext() {
    // Try stored context first
    if (_context != null && _context!.mounted) {
      try {
        // Check if ScaffoldMessenger is available
        ScaffoldMessenger.of(_context!);
        return _context;
      } catch (e) {
        mlog.d('$tag Context does not have ScaffoldMessenger yet: $e');
      }
    }

    // Try to get context from navigation service if ref is available
    if (_ref != null) {
      try {
        final navService = _ref.read(navigationServiceProvider);
        final navContext = navService.navigatorKey.currentContext;
        if (navContext != null && navContext.mounted) {
          try {
            ScaffoldMessenger.of(navContext);
            return navContext;
          } catch (e) {
            mlog.d(
              '$tag Navigation context does not have ScaffoldMessenger: $e',
            );
          }
        }
      } catch (e) {
        mlog.d('$tag Could not get context from navigation service: $e');
      }
    }

    return null;
  }

  void dispose() {
    _sub?.cancel();
    _sub = null;
    _ref = null;
    _context = null;
  }
}
