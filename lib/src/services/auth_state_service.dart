import 'dart:async';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:whiskers_flutter_app/src/common_utility/analytics_provider.dart';
import 'package:whiskers_flutter_app/src/common_utility/auth_helper.dart';
import 'package:whiskers_flutter_app/src/common_utility/deep_link_handler.dart';
import 'package:whiskers_flutter_app/src/logger/log_handler.dart';
import 'package:whiskers_flutter_app/src/provider.dart';
import 'package:whiskers_flutter_app/src/services/oauth_service.dart';

/// Service to monitor and respond to Supabase auth state changes
class AuthStateService {
  AuthStateService._();

  static final AuthStateService _instance = AuthStateService._();
  factory AuthStateService() => _instance;

  StreamSubscription<AuthState>? _authSubscription;
  Ref? _ref;
  bool _isInitialized = false;

  /// Track last handled user ID to prevent duplicate signedIn handling
  String? _lastHandledUserId;
  DateTime? _lastHandledTime;

  /// Initialize the auth state listener
  void initialize(Ref ref) {
    if (_isInitialized) {
      mlog.w('AuthStateService already initialized');
      return;
    }

    _ref = ref;
    _setupAuthListener();
    _isInitialized = true;
    mlog.i('✅ AuthStateService initialized');
  }

  void _setupAuthListener() {
    _authSubscription = Supabase.instance.client.auth.onAuthStateChange.listen(
      (AuthState authState) async {
        await _handleAuthStateChange(authState);
      },
      onError: (error, stackTrace) {
        mlog.e('Auth state listener error: $error\\n$stackTrace');
      },
    );
  }

  Future<void> _handleAuthStateChange(AuthState authState) async {
    if (_ref == null) {
      mlog.e('❌ Ref is null, cannot handle auth state change');
      return;
    }

    final event = authState.event;
    final session = authState.session;

    mlog.i('🔐 Auth state changed: $event');

    switch (event) {
      case AuthChangeEvent.signedIn:
        await _handleSignedIn(session);
        break;

      case AuthChangeEvent.signedOut:
        await _handleSignedOut();
        break;

      case AuthChangeEvent.tokenRefreshed:
        await _handleTokenRefreshed(session);
        break;

      case AuthChangeEvent.userUpdated:
        mlog.i('User updated');
        break;

      case AuthChangeEvent.passwordRecovery:
        mlog.i('Password recovery initiated');
        break;

      default:
        mlog.d('Unhandled auth event: $event');
    }
  }

  Future<void> _handleSignedIn(Session? session) async {
    if (_ref == null || session == null) return;

    final userId = session.user.id;
    final now = DateTime.now();

    // Deduplicate: skip if same user was handled within last 2 seconds
    if (_lastHandledUserId == userId && _lastHandledTime != null) {
      final elapsed = now.difference(_lastHandledTime!);
      if (elapsed.inSeconds < 2) {
        mlog.i('⏭️ Skipping duplicate signedIn event for $userId');
        return;
      }
    }

    _lastHandledUserId = userId;
    _lastHandledTime = now;

    try {
      mlog.i('✅ User signed in: $userId');

      // Clear deep link auth flag now that auth is complete
      DeepLinkLogger.isDeepLinkAuthInProgress = false;

      final sharedPreferencesService = _ref!.read(
        sharedPreferencesServiceProvider,
      );

      // Save tokens
      await sharedPreferencesService.setAccessToken(session.accessToken);
      if (session.refreshToken != null) {
        await sharedPreferencesService.setRefreshToken(session.refreshToken!);
      }

      // Save user info
      await sharedPreferencesService.setUserEmail(session.user.email ?? '');
      await sharedPreferencesService.setUserId(userId);
      await sharedPreferencesService.setLoggedIn(true);

      mlog.i('Session tokens saved to storage');

      // Track login analytics
      AnalyticsProvider.setUserId(userId);
      AnalyticsProvider.push(
        AnalyticsEvent.userLogin,
        params: {'user_id': userId, 'email': session.user.email ?? ''},
      );

      // Skip navigation if OAuth profile completion is in progress
      if (OAuthService.isOAuthFlowInProgress) {
        mlog.i('⏸️ OAuth flow in progress - skipping navigation');
        return;
      }

      // Initialize app after login
      await AuthHelper.initializeAfterLogin(_ref!);
    } catch (e, st) {
      mlog.e('Error handling signed in state: $e\n$st');
    }
  }

  Future<void> _handleSignedOut() async {
    if (_ref == null) return;

    try {
      mlog.i('🔓 User signed out');

      // Track logout analytics
      AnalyticsProvider.push(AnalyticsEvent.userLogout);

      final sharedPreferencesService = _ref!.read(
        sharedPreferencesServiceProvider,
      );
      final isLoggedIn = await sharedPreferencesService.isLoggedIn();

      // Only handle if user was previously logged in
      if (isLoggedIn) {
        // This will be handled by manual logout or handleUnauthorized
        mlog.i('Signed out event - session cleared');
      }
    } catch (e, st) {
      mlog.e('Error handling signed out state: $e\n$st');
    }
  }

  Future<void> _handleTokenRefreshed(Session? session) async {
    if (_ref == null || session == null) return;

    try {
      mlog.i('🔄 Token refreshed');

      final sharedPreferencesService = _ref!.read(
        sharedPreferencesServiceProvider,
      );

      // Update stored tokens
      await sharedPreferencesService.setAccessToken(session.accessToken);
      if (session.refreshToken != null) {
        await sharedPreferencesService.setRefreshToken(session.refreshToken!);
      }

      mlog.i('Refreshed tokens saved to storage');
    } catch (e, st) {
      mlog.e('Error handling token refresh: $e\n$st');
    }
  }

  /// Manually check and restore session from storage
  Future<bool> restoreSession() async {
    if (_ref == null) {
      mlog.e('❌ Ref is null, cannot restore session');
      return false;
    }

    try {
      final sharedPreferencesService = _ref!.read(
        sharedPreferencesServiceProvider,
      );
      final accessToken = await sharedPreferencesService.getAccessToken();
      final refreshToken = await sharedPreferencesService.getRefreshToken();

      if (accessToken == null || refreshToken == null) {
        mlog.i('No stored tokens found');
        return false;
      }

      // Check if current session is valid
      final currentSession = Supabase.instance.client.auth.currentSession;
      if (currentSession != null && currentSession.accessToken == accessToken) {
        mlog.i('Valid session already exists');
        return true;
      }

      // Try to refresh the session
      mlog.i('Attempting to restore session with refresh token');
      final response = await Supabase.instance.client.auth.setSession(
        refreshToken,
      );

      if (response.session != null) {
        mlog.i('✅ Session restored successfully');
        return true;
      } else {
        mlog.w('⚠️ Session restoration failed');
        return false;
      }
    } catch (e, st) {
      mlog.e('Error restoring session: $e\n$st');
      return false;
    }
  }

  void dispose() {
    _authSubscription?.cancel();
    _authSubscription = null;
    _ref = null;
    _isInitialized = false;
    mlog.i('AuthStateService disposed');
  }
}

/// Provider for auth state service
final authStateServiceProvider = Provider<AuthStateService>((ref) {
  final service = AuthStateService();
  service.initialize(ref);

  ref.onDispose(() {
    service.dispose();
  });

  return service;
});
