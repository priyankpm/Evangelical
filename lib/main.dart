import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_downloader/flutter_downloader.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:hive/hive.dart';
import 'package:hive_flutter/adapters.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:stack_trace/stack_trace.dart' as stack_trace;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:whiskers_flutter_app/firebase_options.dart';
import 'package:whiskers_flutter_app/src/common_utility/analytics_provider.dart';
import 'package:whiskers_flutter_app/src/common_utility/deep_link_handler.dart';
import 'package:whiskers_flutter_app/src/common_utility/package_version_util.dart';
import 'package:whiskers_flutter_app/src/logger/log_handler.dart';
import 'package:whiskers_flutter_app/src/services/oauth_service.dart';
import 'package:whiskers_flutter_app/src/services/reminder_notification_service.dart';
import 'package:whiskers_flutter_app/src/viewmodel/data_sync/media_storage.dart';
import 'package:whiskers_flutter_app/src/widgets/splash_screen/app_root.dart';
import 'package:whiskers_flutter_app/src/common_utility/common_utility.dart';
import 'package:whiskers_flutter_app/src/services/fcm_manager.dart';

import 'src/viewmodel/data_sync/media_download_service.dart';

/// Entry point of the app.
void main() async {
  await setup();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  runApp(const ProviderScope(child: AppRoot()));
  // Note: Deep link handler initialization moved to AppRoot to access Ref
  await postSetup();
}

/// Will do the initial setup of the app.
Future<void> setup() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Deep link handler will be fully initialized in AppRoot with context/ref
  DeepLinkLogger().start();

  // Initialize timezone data
  SvgAssetLoader loader = SvgAssetLoader(whiskerSplashLogo);
  Supabase supabase = await Supabase.initialize(
    url: 'https://api.whiskers-dev.onesol.in',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyAgCiAgICAicm9sZSI6ICJhbm9uIiwKICAgICJpc3MiOiAic3VwYWJhc2UtZGVtbyIsCiAgICAiaWF0IjogMTY0MTc2OTIwMCwKICAgICJleHAiOiAxNzk5NTM1NjAwCn0.dc_X5iR_VP_qT0zsiyj_I_OZ2T9FtRU2BBNWN8Bu4GE',
  );
  mlog.i('Initialized Supabase client: ${Supabase.instance.client}');
  await Hive.initFlutter();
  await MediaStorage.cleanupInvalidMedia();
  SvgAssetLoader whiskerSplashLogoSVG = SvgAssetLoader(whiskerSplashLogo);
  await svg.cache.putIfAbsent(
    loader.cacheKey(null),
    () => loader.loadBytes(null),
  );
  await svg.cache.putIfAbsent(whiskerSplashLogo, () => loader.loadBytes(null));
  await svg.cache.putIfAbsent(
    whiskerSplashLogoSVG,
    () => loader.loadBytes(null),
  );
  await svg.cache.putIfAbsent(
    loader.cacheKey(null),
    () => loader.loadBytes(null),
  );

  FlutterError.demangleStackTrace = (StackTrace stack) {
    if (stack is stack_trace.Trace) {
      return stack.vmTrace;
    }
    if (stack is stack_trace.Chain) {
      return stack.toTrace().vmTrace;
    }

    return stack;
  };
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Initialize Firebase Analytics
  AnalyticsProvider.init();
}

Future<void> postSetup() async {
  // Initialize notification service
  await ReminderNotificationService.initialize();

  // Initialize FCM Manager for push notifications
  try {
    await FCMManager().initialize();
    mlog.i('FCM Manager initialized');
  } catch (e) {
    mlog.e('Failed to initialize FCM Manager: $e');
    // Non-fatal - app should continue even if FCM fails
  }

  // Initialize package version util (needed for OAuth client ID selection)
  await PackageVersionUtil().init();

  // Initialize OAuth service
  try {
    await OAuthService().initialize();
    mlog.i('OAuth service initialized');
  } catch (e) {
    mlog.e('Failed to initialize OAuth service: $e');
    // Non-fatal - OAuth just won't work
  }

  // Subscribe to all events (initial link and further)
  // final sub = appLinks.uriLinkStream.listen((uri) {
  //   debugPrint('🔗 Deep link opened: $uri');
  // });
}
