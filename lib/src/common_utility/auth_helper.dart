// common_utility/auth_helper.dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:whiskers_flutter_app/src/services/oauth_service.dart';
import 'package:whiskers_flutter_app/src/viewmodel/video/gif_controller.dart';
import 'package:whiskers_flutter_app/src/widgets/splash_screen/splash_screen.dart';

import '../provider.dart';
import 'hive_utility.dart';
import 'route_paths.dart';

/// Helper class for authentication operations
class AuthHelper {
  AuthHelper._();

  /// Initialize app state after successful login
  static Future<void> initializeAfterLogin(dynamic ref) async {
    final logger = ref.read(loggerProvider);

    try {
      logger.i('🚀 Initializing app state after login');

      // Initialize pet state
      ref
          .read(videoControllerProvider.notifier)
          .updatePetState(stateIdle, trackAction: false);

      logger.i('✅ App state initialized');

      // After deep link auth, restart the app flow completely
      // This ensures clean state and proper initialization
      logger.i('🔄 Restarting app flow after deep link login');

      // Small delay to ensure auth state is fully propagated
      await Future.delayed(const Duration(milliseconds: 800));

      final navService = ref.read(navigationServiceProvider);
      final currentContext = navService.navigatorKey.currentContext;

      if (currentContext != null && currentContext.mounted) {
        // Check if we're already on splash screen by inspecting the widget tree
        // The initial splash screen doesn't have a route name (loaded via home:)
        final isSplashScreen =
            currentContext.findAncestorWidgetOfExactType<SplashScreen>() !=
            null;

        if (isSplashScreen) {
          logger.i(
            'Already on splash screen, skipping navigation to avoid disposal',
          );
          // Let the existing splash screen handle the sync with the new session
          // The splash screen's auth restoration logic will trigger data sync
          return;
        }

        // Check current route - skip navigation if on loading screen
        final currentRoute = ModalRoute.of(currentContext)?.settings.name;
        if (currentRoute == RoutePaths.loadingScreen) {
          logger.i(
            'On loading screen, skipping navigation to preserve asset download',
          );
          // Let loading screen complete asset sync with the new session
          return;
        }

        // Navigate to splash screen and clear all previous routes
        // This forces a fresh start with the new auth session
        logger.i('Clearing navigation stack and restarting from splash');
        navService.pushNamedAndRemoveUntil(RoutePaths.splashScreen);
      } else {
        logger.w('No valid context available for navigation after login');
      }
    } catch (e, st) {
      logger.e('❌ Error initializing app state: $e\n$st');
    }
  }

  /// Attempt to restore session from stored tokens
  static Future<bool> restoreSession(dynamic ref) async {
    final logger = ref.read(loggerProvider);
    final sharedPreferencesService = ref.read(sharedPreferencesServiceProvider);

    try {
      logger.i('🔄 Attempting to restore session from storage');

      final refreshToken = await sharedPreferencesService.getRefreshToken();

      if (refreshToken == null || refreshToken.isEmpty) {
        logger.i('No refresh token found in storage');
        return false;
      }

      // Check if current session is valid
      final currentSession = Supabase.instance.client.auth.currentSession;
      if (currentSession != null) {
        logger.i('Valid session already exists');
        return true;
      }

      // Restore session using refresh token
      logger.i('Restoring session with refresh token');
      final response = await Supabase.instance.client.auth.setSession(
        refreshToken,
      );

      if (response.session != null) {
        logger.i('✅ Session restored successfully');

        // Save tokens
        await sharedPreferencesService.setAccessToken(
          response.session!.accessToken,
        );
        if (response.session!.refreshToken != null) {
          await sharedPreferencesService.setRefreshToken(
            response.session!.refreshToken!,
          );
        }

        return true;
      } else {
        logger.w('⚠️ Session restoration failed - no session returned');
        return false;
      }
    } catch (e, st) {
      logger.e('Error restoring session: $e', error: e, stackTrace: st);
      return false;
    }
  }

  static Future<bool> refreshSession(dynamic ref) async {
    final logger = ref.read(loggerProvider);
    final sharedPreferencesService = ref.read(sharedPreferencesServiceProvider);

    try {
      final session = Supabase.instance.client.auth.currentSession;
      if (session == null) {
        logger.w('⚠️ No active session found to refresh');
        return false;
      }

      if (session.refreshToken == null || session.refreshToken!.isEmpty) {
        logger.w('⚠️ No refresh token available in current session');
        return false;
      }

      logger.i('🔄 Attempting to refresh Supabase session');

      final refreshedSession = await Supabase.instance.client.auth
          .refreshSession()
          .timeout(
            const Duration(seconds: 15),
            onTimeout: () {
              logger.e('⏰ Token refresh timed out after 15 seconds');
              throw TimeoutException('Token refresh timeout');
            },
          );

      final newSession = refreshedSession.session;

      if (newSession == null) {
        logger.e('Refresh session returned null');
        return false;
      }

      if (newSession.accessToken.isEmpty) {
        logger.e('❌ Refresh response missing access token - cannot proceed');
        return false;
      }

      try {
        await sharedPreferencesService.setAccessToken(newSession.accessToken);
      } catch (e) {
        logger.e('Failed to save access token to storage: $e');
      }

      final refreshToken = newSession.refreshToken;
      if (refreshToken != null && refreshToken.isNotEmpty) {
        await sharedPreferencesService.setRefreshToken(refreshToken);
        logger.i('Refresh token updated');
      } else {
        logger.w('Refresh response missing refresh token');
      }

      return true;
    } catch (e) {
      logger.e('Token refresh failed: $e');
      return false;
    }
  }

  /// Handle 401 Unauthorized - Clear session and navigate to login
  static Future<void> handleUnauthorized(dynamic ref) async {
    final logger = ref.read(loggerProvider);

    try {
      logger.i('🔓 Handling unauthorized access - Logging out user');

      // 1. Sign out from Supabase
      try {
        await Supabase.instance.client.auth.signOut();
        logger.i('Supabase sign out successful');
      } catch (e) {
        logger.e('Supabase sign out error: $e');
        // Continue with local cleanup even if Supabase sign out fails
      }

      // Sign out from OAuth provider
      try {
        await OAuthService().signOut();
      } catch (e) {
        logger.w('OAuth sign out error: $e');
      }

      // 2. Clear SharedPreferences
      final sharedPreferencesService = ref.read(
        sharedPreferencesServiceProvider,
      );
      final currentUserId = await sharedPreferencesService.getUserId();

      await sharedPreferencesService.clearAll();
      logger.i('SharedPreferences cleared');

      // 3. Clear all Hive data
      try {
        await HiveUtils.clearAllHiveData(userId: currentUserId);
        logger.i('Hive data cleared');
      } catch (e) {
        logger.e('Error clearing Hive data: $e');
      }

      _invalidateProviders(ref);
      logger.i('All providers invalidated');
      // 4. Navigate to login screen
      final navigationService = ref.read(navigationServiceProvider);

      // Use pushNamedAndRemoveUntil to clear the entire navigation stack
      navigationService.pushNamedAndRemoveUntil(RoutePaths.loginScreen);

      logger.i('Navigated to login screen');

      // 5. Show message to user
      final navigatorKey = navigationService.navigatorKey;
      if (navigatorKey.currentContext != null) {
        _showLogoutMessage(navigatorKey.currentContext!);
      }
    } catch (e) {
      logger.e('Error during unauthorized handling: $e');
      // Even if something fails, try to navigate to login
      try {
        ref
            .read(navigationServiceProvider)
            .pushNamedAndRemoveUntil(RoutePaths.loginScreen);
      } catch (navError) {
        logger.e('Navigation to login failed: $navError');
      }
    }
  }

  /// Manually trigger logout (for logout button)
  static Future<void> logout(dynamic ref) async {
    final logger = ref.read(loggerProvider);

    try {
      logger.i('🔓 User initiated logout');

      // Sign out from Supabase
      try {
        await Supabase.instance.client.auth.signOut();
        logger.i('Supabase sign out successful');
      } catch (e) {
        logger.e('Supabase sign out error: $e');
      }

      // Sign out from OAuth provider (if user signed in via OAuth)
      try {
        await OAuthService().signOut();
        logger.i('OAuth sign out successful');
      } catch (e) {
        logger.w('OAuth sign out error (may not have been OAuth user): $e');
      }

      // 2. Clear SharedPreferences
      final sharedPreferencesService = ref.read(
        sharedPreferencesServiceProvider,
      );
      final currentUserId = await sharedPreferencesService.getUserId();

      await sharedPreferencesService.clearAll();

      logger.i('SharedPreferences cleared');

      // 3. Clear all Hive data
      try {
        await HiveUtils.clearAllHiveData(userId: currentUserId);
        logger.i('Hive data cleared');
      } catch (e) {
        logger.e('Error clearing Hive data: $e');
      }

      _invalidateProviders(ref);
      logger.i('All providers invalidated');

      // 4. Navigate to login screen
      final navigationService = ref.read(navigationServiceProvider);

      // Use pushNamedAndRemoveUntil to clear the entire navigation stack
      navigationService.pushNamedAndRemoveUntil(RoutePaths.loginScreen);

      logger.i('Navigated to login screen');

      // Note: No message shown for manual logout
    } catch (e) {
      logger.e('Error during logout: $e');
      rethrow;
    }
  }

  /// Handle password change - navigate to forgot password screen with email pre-filled
  static Future<void> handlePasswordChange(dynamic ref) async {
    final logger = ref.read(loggerProvider);
    final navigationService = ref.read(navigationServiceProvider);

    try {
      logger.i('🔓 User initiated password change');

      // Navigate to forgot password screen in reset mode (email will be pre-filled)
      navigationService.pushNamed(
        RoutePaths.forgotPasswordScreen,
        arguments: true, // isResetMode = true
      );
    } catch (e) {
      logger.e('Error during password change navigation: $e');
    }
  }

  static void _invalidateProviders(dynamic ref) {
    try {
      ref.invalidate(videoControllerProvider);
      ref.invalidate(mediaViewModelProvider);
      // ref.invalidate(backgroundImageProvider);
      // ref.invalidate(imageStorageProvider);
      ref.invalidate(foodViewModelProvider);

      ref.invalidate(chatViewModelProvider);
      ref.invalidate(scheduleProvider);
      // ref.invalidate(showPetProvider);
      // ref.invalidate(showHomescreenProvider);
      // ref.invalidate(hasMicBeenTappedProvider);
      // ref.invalidate(thoughtBubbleProvider);
      print('All providers invalidated - in-memory state cleared');
    } catch (e) {
      print('Error invalidating providers: $e');
    }
  }

  /// Show logout message to user
  static void _showLogoutMessage(BuildContext context) {
    try {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Session expired. Please login again.'),
          backgroundColor: Colors.orange,
          duration: Duration(seconds: 3),
        ),
      );
    } catch (e) {
      debugPrint('Failed to show logout message: $e');
    }
  }
}
