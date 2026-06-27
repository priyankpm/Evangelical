import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:whiskers_flutter_app/src/logger/log_handler.dart';

/// Singleton class to manage FCM token and synchronize with Supabase
class FCMManager {
  static final FCMManager _instance = FCMManager._internal();

  late FirebaseMessaging _firebaseMessaging;
  bool _initialized = false;

  FCMManager._internal();

  factory FCMManager() {
    return _instance;
  }

  /// Initialize FCM and start listening to token changes
  Future<void> initialize() async {
    if (_initialized) {
      mlog.i('[FCMManager] FCMManager already initialized');
      return;
    }

    try {
      _firebaseMessaging = FirebaseMessaging.instance;

      // Request user permission for notifications
      await _firebaseMessaging.requestPermission(
        alert: true,
        announcement: true,
        badge: true,
        sound: true,
      );

      // Get and save initial FCM token
      final token = await _firebaseMessaging.getToken();
      if (token != null) {
        await _saveTokenToSupabase(token);
        mlog.i(
          '[FCMManager] Initial FCM token obtained and saved: ${token.substring(0, 20)}...',
        );
      } else {
        mlog.w('[FCMManager] Failed to obtain initial FCM token');
      }

      // Listen to token refresh events
      _firebaseMessaging.onTokenRefresh.listen(
        (newToken) async {
          mlog.i(
            '[FCMManager] FCM token refreshed: ${newToken.substring(0, 20)}...',
          );
          await _saveTokenToSupabase(newToken);
        },
        onError: (error) {
          mlog.e('[FCMManager] Error listening to FCM token refresh: $error');
        },
        onDone: () {
          mlog.i('[FCMManager] FCM token refresh stream closed');
        },
      );

      _initialized = true;
      mlog.i('[FCMManager] FCMManager initialized successfully');
    } catch (e) {
      mlog.e('[FCMManager] Error initializing FCMManager: $e');
      rethrow;
    }
  }

  /// Save FCM token to Supabase User table
  Future<void> _saveTokenToSupabase(String token) async {
    try {
      final supabase = Supabase.instance.client;
      final userId = supabase.auth.currentUser?.id;

      if (userId == null) {
        mlog.w(
          '[FCMManager] No authenticated user found, cannot save FCM token',
        );
        return;
      }

      await supabase
          .from('User')
          .update({'DeviceToken': token})
          .eq('UserID', userId);

      mlog.i('[FCMManager] FCM token saved to Supabase for user: $userId');
    } catch (e) {
      mlog.e('[FCMManager] Error saving FCM token to Supabase: $e');
      // Don't rethrow - this shouldn't block app initialization
    }
  }

  /// Get current FCM token
  Future<String?> getToken() async {
    try {
      return await _firebaseMessaging.getToken();
    } catch (e) {
      mlog.e('[FCMManager] Error getting FCM token: $e');
      return null;
    }
  }

  /// Check if FCMManager is initialized
  bool get isInitialized => _initialized;
}
