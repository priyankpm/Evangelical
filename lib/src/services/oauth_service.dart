import 'dart:io';

import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:whiskers_flutter_app/src/common_utility/package_version_util.dart';
import 'package:whiskers_flutter_app/src/logger/log_handler.dart';

/// OAuth provider types supported by the app
enum OAuthProviderType { google, apple, facebook }

/// OAuth client configuration for different packages and platforms
class OAuthConfig {
  // Web client ID (used as server client ID for Android)
  static const String webClientId =
      '60323021536-i851hm354gl0fqishpvs4g2rv8jf2re0.apps.googleusercontent.com';

  // Android client IDs by package name
  static const Map<String, String> androidClientIds = {
    'com.whiskersaipet.whiskersapp':
        '60323021536-l3i8ktnuu8gg1c0k0qolja0gqh3dh46l.apps.googleusercontent.com',
    'com.whiskersaipet.evangelical':
        '60323021536-9hfnui8d48ah83ltccvpvlk4624d12b8.apps.googleusercontent.com',
  };

  // iOS client IDs by bundle ID
  static const Map<String, String> iosClientIds = {
    'com.whiskersaipet.whiskersapp':
        '60323021536-cad2fkk3ejirf20hml656l1u19r9luf1.apps.googleusercontent.com',
    'com.whiskersaipet.evangelical':
        '60323021536-ulfgj14ekr65lbsg4nao7q7fui9mgcd7.apps.googleusercontent.com',
  };

  /// Get the appropriate client ID for the current platform and package
  static String? getClientId() {
    final packageName = PackageVersionUtil().packageName;

    if (Platform.isAndroid) {
      return androidClientIds[packageName];
    } else if (Platform.isIOS) {
      return iosClientIds[packageName];
    }
    return null;
  }

  /// Get server client ID (web client ID used for token exchange)
  static String get serverClientId => webClientId;
}

/// Result of OAuth authentication containing user info from provider
class OAuthResult {
  final String idToken;
  final String? accessToken;
  final String? email;
  final String? displayName;
  final String? photoUrl;
  final OAuthProviderType provider;

  const OAuthResult({
    required this.idToken,
    this.accessToken,
    this.email,
    this.displayName,
    this.photoUrl,
    required this.provider,
  });
}

/// Exception for OAuth-related errors
class OAuthException implements Exception {
  final String message;
  final String? code;
  final dynamic originalError;

  const OAuthException(this.message, {this.code, this.originalError});

  @override
  String toString() =>
      'OAuthException: $message${code != null ? ' ($code)' : ''}';

  /// User cancelled the sign-in flow
  bool get isCancelled => code == 'cancelled' || code == 'sign_in_cancelled';

  /// Network or connectivity issue
  bool get isNetworkError => code == 'network_error';
}

/// Service to handle OAuth authentication with various providers
class OAuthService {
  static final OAuthService _instance = OAuthService._();
  factory OAuthService() => _instance;
  OAuthService._();

  bool _isInitialized = false;
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;

  /// Flag to suppress auth state navigation during OAuth profile completion.
  /// When true, AuthStateService should NOT navigate on signedIn events.
  static bool isOAuthFlowInProgress = false;

  /// Initialize the OAuth service - call once at app startup
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      final clientId = OAuthConfig.getClientId();
      final serverClientId = OAuthConfig.serverClientId;

      mlog.i('🔐 Initializing OAuthService');
      mlog.d('   Package: ${PackageVersionUtil().packageName}');
      mlog.d('   Platform: ${Platform.operatingSystem}');
      mlog.d(
        '   ClientId: ${clientId != null ? '${clientId.substring(0, 20)}...' : 'null'}',
      );

      await _googleSignIn.initialize(
        clientId: Platform.isIOS ? clientId : clientId, // iOS needs clientId
        serverClientId: serverClientId, // Android uses serverClientId
      );

      _isInitialized = true;
      mlog.i('✅ OAuthService initialized');
    } catch (e, st) {
      mlog.e('❌ Failed to initialize OAuthService: $e\n$st');
      rethrow;
    }
  }

  /// Sign in with Google and return OAuth result
  Future<OAuthResult> signInWithGoogle() async {
    if (!_isInitialized) {
      await initialize();
    }

    try {
      mlog.i('🔐 Starting Google Sign-In...');

      // Check if platform supports Google Sign-In
      if (!_googleSignIn.supportsAuthenticate()) {
        throw const OAuthException(
          'Google Sign-In is not supported on this platform',
          code: 'unsupported_platform',
        );
      }

      // Authenticate with Google
      final googleUser = await _googleSignIn.authenticate();

      // Get authentication tokens
      final auth = googleUser.authentication;
      final idToken = auth.idToken;

      if (idToken == null) {
        throw const OAuthException(
          'Failed to get ID token from Google',
          code: 'missing_id_token',
        );
      }

      mlog.i('✅ Google Sign-In successful: ${googleUser.email}');

      // Get access token from authorization client
      final authorization = await googleUser.authorizationClient
          .authorizationForScopes(['email', 'profile', 'openid']);

      return OAuthResult(
        idToken: idToken,
        accessToken: authorization?.accessToken,
        email: googleUser.email,
        displayName: googleUser.displayName,
        photoUrl: googleUser.photoUrl,
        provider: OAuthProviderType.google,
      );
    } on GoogleSignInException catch (e) {
      final errorMessage = switch (e.code) {
        GoogleSignInExceptionCode.canceled => null, // User cancelled
        _ => e.description ?? 'Google Sign-In failed',
      };

      if (errorMessage == null) {
        mlog.i('ℹ️ Google Sign-In cancelled by user');
        throw const OAuthException('Sign-in cancelled', code: 'cancelled');
      }

      mlog.e('❌ Google Sign-In error: ${e.code} - ${e.description}');
      throw OAuthException(
        errorMessage,
        code: e.code.toString(),
        originalError: e,
      );
    } catch (e, st) {
      mlog.e('❌ Google Sign-In error: $e\n$st');

      if (e is OAuthException) rethrow;

      throw OAuthException('Failed to sign in with Google', originalError: e);
    }
  }

  /// Sign in with OAuth provider and authenticate with Supabase
  /// Returns true if this is a new user (needs additional info), false if existing
  Future<({AuthResponse response, bool isNewUser, OAuthResult oauthResult})>
  signInWithProvider(OAuthProviderType provider) async {
    OAuthResult oauthResult;

    switch (provider) {
      case OAuthProviderType.google:
        oauthResult = await signInWithGoogle();
        break;
      case OAuthProviderType.apple:
        // TODO: Implement Apple Sign-In
        throw const OAuthException('Apple Sign-In not yet implemented');
      case OAuthProviderType.facebook:
        // TODO: Implement Facebook Sign-In
        throw const OAuthException('Facebook Sign-In not yet implemented');
    }

    // Authenticate with Supabase using the ID token
    try {
      mlog.i('🔐 Authenticating with Supabase...');

      final response = await Supabase.instance.client.auth.signInWithIdToken(
        provider: _getSupabaseProvider(provider),
        idToken: oauthResult.idToken,
        accessToken: oauthResult.accessToken,
      );

      if (response.user == null) {
        throw const OAuthException('Failed to authenticate with server');
      }

      mlog.i('✅ Supabase auth successful: ${response.user!.id}');

      // Check if this is a new user (needs profile completion)
      final userData = response.user!.userMetadata;
      final isNewUser = _isNewUser(userData);

      mlog.d('   Is new user: $isNewUser');
      mlog.d('   User metadata: $userData');

      return (
        response: response,
        isNewUser: isNewUser,
        oauthResult: oauthResult,
      );
    } on AuthException catch (e) {
      mlog.e('❌ Supabase auth error: ${e.message}');
      throw OAuthException(e.message, code: e.statusCode, originalError: e);
    }
  }

  /// Check if user needs to complete profile (new user from OAuth)
  bool _isNewUser(Map<String, dynamic>? metadata) {
    if (metadata == null) return true;

    // Check if required profile fields are present
    final hasGender = metadata['gender'] != null;
    final hasBirthday = metadata['birthday'] != null;

    return !hasGender || !hasBirthday;
  }

  /// Convert our provider type to Supabase provider
  OAuthProvider _getSupabaseProvider(OAuthProviderType type) {
    switch (type) {
      case OAuthProviderType.google:
        return OAuthProvider.google;
      case OAuthProviderType.apple:
        return OAuthProvider.apple;
      case OAuthProviderType.facebook:
        return OAuthProvider.facebook;
    }
  }

  /// Update user profile with additional info
  Future<void> updateUserProfile({
    String? fullName,
    String? gender,
    DateTime? birthday,
  }) async {
    try {
      mlog.i('📝 Updating user profile...');

      final updates = <String, dynamic>{};
      if (fullName != null) updates['full_name'] = fullName;
      if (gender != null) updates['gender'] = gender;
      if (birthday != null) updates['birthday'] = birthday.toIso8601String();

      if (updates.isEmpty) {
        mlog.w('No profile updates to apply');
        return;
      }

      await Supabase.instance.client.auth.updateUser(
        UserAttributes(data: updates),
      );

      mlog.i('✅ Profile updated successfully');
    } catch (e, st) {
      mlog.e('❌ Failed to update profile: $e\n$st');
      rethrow;
    }
  }

  /// Sign out from OAuth provider
  Future<void> signOut() async {
    try {
      await _googleSignIn.disconnect();
      mlog.i('✅ Signed out from OAuth provider');
    } catch (e) {
      mlog.w('Failed to disconnect from OAuth provider: $e');
    }
  }
}
