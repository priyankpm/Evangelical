import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:whiskers_flutter_app/src/common_utility/common_utility.dart';
import 'package:whiskers_flutter_app/src/common_utility/route_paths.dart';
import 'package:whiskers_flutter_app/src/provider.dart';

/// Helper class to manage internet connectivity navigation
class ConnectivityHelper {
  ConnectivityHelper._();

  /// Checks internet connection and navigates to No Internet screen if disconnected
  /// 
  /// Returns true if connected, false if disconnected
  static bool checkAndNavigate(BuildContext context, WidgetRef ref) {
    final connectivityState = ref.read(connectivityProvider);
    final isConnected = connectivityState.isConnected ?? false;

    if (!isConnected) {
      _navigateToNoInternet(context, ref);
      return false;
    }

    return true;
  }

  /// Checks if internet is connected without navigation
  /// 
  /// Returns true if connected, false if disconnected
  static bool isConnected(WidgetRef ref) {
    final connectivityState = ref.read(connectivityProvider);
    return connectivityState.isConnected ?? false;
  }

  /// Navigates to No Internet screen
  static void navigateToNoInternet(BuildContext context, WidgetRef ref) {
    _navigateToNoInternet(context, ref);
  }

  /// Private method to handle navigation to No Internet screen
  static void _navigateToNoInternet(BuildContext context, WidgetRef ref) {
    final navigationService = ref.read(navigationServiceProvider);

    // Prevent duplicate navigation
    final currentRoute = navigationService.getCurrentRoute();
    if (currentRoute != RoutePaths.noInternetScreen) {
      navigationService.pushNamed(RoutePaths.noInternetScreen);
    }
  }

  /// Watches connectivity and automatically navigates when internet is lost
  static void watchAndNavigate(BuildContext context, WidgetRef ref) {
    ref.listen(connectivityProvider, (previous, next) {
      final wasConnected = previous?.isConnected ?? false;
      final isConnected = next.isConnected ?? false;

      // Only navigate if connection was lost
      if (wasConnected && !isConnected) {
        _navigateToNoInternet(context, ref);
      }
    });
  }
}

