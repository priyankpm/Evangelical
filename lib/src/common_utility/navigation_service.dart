import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'route_paths.dart';


class NavigationService {
  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  Future<void> exitApp({bool? animated}) async {
    await SystemChannels.platform.invokeMethod<void>(
      'SystemNavigator.pop',
      animated,
    );
  }

  Future<dynamic> pushNamed(String? routeName, {Object? arguments}) async {
    routeName ??= '';

    return navigatorKey.currentState!.pushNamed<dynamic>(
      routeName,
      arguments: arguments,
    );
  }

  Future<dynamic> push(Route<dynamic> route) async {
    return navigatorKey.currentState!.push<dynamic>(route);
  }

  Future<dynamic> pushReplacementNamed(String routeName, {Object? args}) async {
    return navigatorKey.currentState!.pushReplacementNamed<dynamic, dynamic>(
      routeName,
      arguments: args,
    );
  }

  Future<dynamic> pushNamedAndRemoveUntil(
    String routeName, {
    Object? args,
  }) async {
    return navigatorKey.currentState!.pushNamedAndRemoveUntil<dynamic>(
      routeName,
      (Route<dynamic> route) => false,
      arguments: args,
    );
  }

  Future<dynamic> pushNamedAndRemoveUntilWithPredicate(
    String routeName,
    RoutePredicate predicate, {
    Object? args,
  }) async {
    return navigatorKey.currentState!.pushNamedAndRemoveUntil<dynamic>(
      routeName,
      predicate,
      arguments: args,
    );
  }

  Future<dynamic> pushNamedAndRemoveUntilWithPopRoutes(
    String routeName,
    List<String>? popRoutes, {
    Object? args,
  }) async {
    return navigatorKey.currentState!.pushNamedAndRemoveUntil<dynamic>(
      routeName,
      (Route<dynamic> route) {
        if (popRoutes != null && popRoutes.contains(route.settings.name)) {
          return false;
        }

        return true;
      },
      arguments: args,
    );
  }

  Future<bool> maybePop([Object? args]) async {
    return navigatorKey.currentState!.maybePop<Object>(args);
  }

  bool canPop() => navigatorKey.currentState!.canPop();

  void goBack({dynamic result}) {
    navigatorKey.currentState!.pop<dynamic>(result);
  }

  void popUntil({required String name}) {
    navigatorKey.currentState!.popUntil(ModalRoute.withName(name));
  }

  void popUntilWithPredicate(RoutePredicate predicate) {
    navigatorKey.currentState!.popUntil(predicate);
  }

  String getCurrentRoute() {
    String? currentPath;
    navigatorKey.currentState?.popUntil((Route<dynamic> route) {
      print('[ROUTE] route found = ${route.settings.name}');
      currentPath = route.settings.name;

      return true;
    });

    return currentPath ?? '';
  }

  Future<void> popUntilWithPopRoutes(List<String>? popRoutes) async {
    print('[ROUTE] pop until with PopRoutes , popRoutes = $popRoutes');
    navigatorKey.currentState!.popUntil((Route<dynamic> route) {
      if (popRoutes != null && popRoutes.contains(route.settings.name)) {
        print('[ROUTE PATHS] pop true');

        return false;
      }
      print('[ROUTE PATHS] pop false');

      return true;
    });
  }

  String? getPreviousOnboardingRoute(String currentState) {
    final onboardingFlow = {
      'on-1': null,
      'on-2': '/petNameScreen',
      'on-3': '/petBirthdayScreen',
      'on-4': '/pet-gender',
      'on-5': '/petImageUploadScreen',
      'on-6': '/uploadHouseImagesScreen',
      'on-7': '/portraitConfirmScreen',
      'on-8': RoutePaths.describeYourSelfScreen,
    };
    return onboardingFlow[currentState];
  }

  String? getOnboardingRoute(String state) {
    final onboardingRoutes = {
      'on-1': '/petNameScreen',
      'on-2': '/petBirthdayScreen',
      'on-3': '/pet-gender',
      'on-4': '/petImageUploadScreen',
      'on-5': '/uploadHouseImagesScreen',
      'on-6': '/portraitConfirmScreen',
      'on-7': RoutePaths.describeYourSelfScreen,
      'on-8': RoutePaths.onboardingPetPersonalityScreen,
    };
    return onboardingRoutes[state];
  }

  Future<void> navigateToPreviousOnboardingScreen(String currentState) async {
    final previousRoute = getPreviousOnboardingRoute(currentState);
    if (previousRoute != null) {
      await pushReplacementNamed(previousRoute, args: true);
    } else {
      await pushReplacementNamed('/selectPetScreen', args: true);
    }
  }

  Future<void> handleOnboardingSystemBack(
    BuildContext context,
    String currentState,
  ) async {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      await navigateToPreviousOnboardingScreen(currentState);
    }
  }
}
