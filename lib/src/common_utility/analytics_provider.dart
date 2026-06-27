import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';
import 'package:whiskers_flutter_app/src/logger/log_handler.dart';

enum AnalyticsEvent {
  appOpen,
  userSignUp,
  userLogin,
  userLogout,
  profileComplete,
  tutorial_stage_1,
  tutorial_stage_2,
  tutorial_stage_3,
  tutorial_stage_4,
  tutorial_stage_5,
  tutorial_stage_6,
  tutorial_stage_7,
  tutorial_complete,
}

class AnalyticsProvider {
  static final AnalyticsProvider _instance = AnalyticsProvider._internal();
  static FirebaseAnalytics? _analytics;
  static const String _tag = '[AnalyticsProvider]';
  static final List<Map<String, dynamic>> eventLog = [];

  factory AnalyticsProvider() => _instance;

  AnalyticsProvider._internal();

  static FirebaseAnalytics get analytics {
    if (_analytics == null) {
      throw StateError('AnalyticsProvider not initialized. Call init() first.');
    }
    return _analytics!;
  }

  static void init() {
    _analytics = FirebaseAnalytics.instance;

    if (kDebugMode) {
      mlog.i('$_tag Analytics disabled in debug mode');
      _analytics!.setAnalyticsCollectionEnabled(false);
    } else {
      mlog.i('$_tag Analytics enabled');
      _analytics!.setAnalyticsCollectionEnabled(true);
    }

    _analytics!.setConsent(
      adStorageConsentGranted: false,
      analyticsStorageConsentGranted: true,
      adPersonalizationSignalsConsentGranted: false,
      adUserDataConsentGranted: false,
    );

    mlog.i('$_tag Analytics initialized');
    _analytics!.setSessionTimeoutDuration(const Duration(minutes: 15));
    _analytics!.logAppOpen();
  }

  static void setUserId(String userId) {
    if (userId.isEmpty) {
      mlog.w('$_tag user id is empty');
      return;
    }

    mlog.i('$_tag setting user id: $userId');
    _analytics?.setUserProperty(name: 'user_id', value: userId);
  }

  static void setUserProperty(String name, String value) {
    mlog.i('$_tag setting user property: $name = $value');
    _analytics?.setUserProperty(name: name, value: value);
  }

  static void setUserNotificationPermissionAnalytics(String permissionData) {
    _analytics?.setUserProperty(
      name: 'notifications_status',
      value: permissionData,
    );
  }

  static void push(
    AnalyticsEvent event, {
    Map<String, Object> params = const {},
  }) {
    mlog.i('$_tag Pushing event: ${event.name}');
    try {
      _analytics?.logEvent(name: event.name, parameters: params);
      _pushToEventLog(event.name, params);
    } catch (e) {
      mlog.e('$_tag Error pushing event: $e');
    }
  }

  static void _pushToEventLog(
    String eventName,
    Map<String, dynamic> eventParams,
  ) {
    if (kDebugMode) {
      eventLog.add({
        'event': eventName,
        'params': eventParams,
        'timestamp': DateTime.now().toIso8601String(),
      });
    }
  }

  static void clearEventLog() {
    eventLog.clear();
  }

  /// Helper to track tutorial/onboarding stages
  static void trackTutorialStage(int stageNumber, {String? stageName}) {
    final event = _getTutorialEvent(stageNumber);
    if (event != null) {
      push(
        event,
        params: {
          'stage_number': stageNumber,
          if (stageName != null) 'stage_name': stageName,
        },
      );
    }
  }

  static AnalyticsEvent? _getTutorialEvent(int stage) {
    switch (stage) {
      case 1:
        return AnalyticsEvent.tutorial_stage_1;
      case 2:
        return AnalyticsEvent.tutorial_stage_2;
      case 3:
        return AnalyticsEvent.tutorial_stage_3;
      case 4:
        return AnalyticsEvent.tutorial_stage_4;
      case 5:
        return AnalyticsEvent.tutorial_stage_5;
      case 6:
        return AnalyticsEvent.tutorial_stage_6;
      case 7:
        return AnalyticsEvent.tutorial_stage_7;
      default:
        return null;
    }
  }

  /// Track tutorial completion
  static void trackTutorialComplete() {
    push(AnalyticsEvent.tutorial_complete);
  }
}
