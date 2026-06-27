import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:whiskers_flutter_app/src/view/UploadHouseScreen.dart';
import 'package:whiskers_flutter_app/src/view/pet_type_screen.dart';
import 'package:whiskers_flutter_app/src/widgets/splash_screen/splash_screen.dart';

import '../common_utility/common_utility.dart';

bool isSplashLoaded = false;
late final RouteObserver<PageRoute<dynamic>> routeObserver;

/// A class representing the app router.
class AppRouter {
  /// A map containing route names and their corresponding widget builders.
  Map<String, WidgetBuilder> routeMap = <String, WidgetBuilder>{};
  static String? _lastRoute = '/';

  static String? get lastRoute => _lastRoute;

  Route<dynamic> generateRoute(RouteSettings settings) {
    _lastRoute = settings.name;

    final name = settings.name;
    final builder = name != null ? routeMap[name] : null;
    print('Opening $name');

    // Cold start: always show splash screen (routeMap may not be populated yet)
    if (!isSplashLoaded) {
      isSplashLoaded = true;
      print('Opening $name');
      return PageRouteBuilder<dynamic>(
        settings: RouteSettings(name: RoutePaths.splashScreen),
        pageBuilder: (context, _, __) => const SplashScreen(),
        transitionsBuilder: (_, a, __, c) =>
            FadeTransition(opacity: a, child: c),
      );
    }

    if (name == null || builder == null) {
      return CupertinoPageRoute(builder: (_) => const SplashScreen());
    }

    return name == RoutePaths.splashScreen
        ? MaterialPageRoute(
            builder: builder,
            settings: settings,
            fullscreenDialog: true,
          )
        : CupertinoPageRoute(builder: builder, settings: settings);
  }
}
