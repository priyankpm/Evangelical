import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:whiskers_flutter_app/src/common_utility/deep_link_handler.dart';
import 'package:whiskers_flutter_app/src/services/auth_state_service.dart';
import 'package:whiskers_flutter_app/src/view/no_internet_screen.dart';
import 'package:whiskers_flutter_app/src/widgets/splash_screen/splash_screen.dart';

import '../../common_utility/common_utility.dart';
import '../../logger/log_handler.dart';
import '../../provider.dart';
import '../../styles/resources.dart';
import '../../util/app_router.dart';
import '../../util/navigation_manager.dart';

class AppRoot extends ConsumerStatefulWidget {
  const AppRoot({super.key}) : super();

  @override
  ConsumerState<AppRoot> createState() => _AppRootState();
}

class _AppRootState extends ConsumerState<AppRoot>
    with LifecycleStateListener, WidgetsBindingObserver {
  late final NavigationService _navigationService;
  late final AppRouter _appRouter;
  late final Resources _res;
  late final Logger _logger;
  late ILifecycleState iLifecycleState;

  @override
  void initState() {
    super.initState();
    _navigationService = ref.read(navigationServiceProvider);
    _appRouter = ref.read(appRouterProvider);
    _logger = ref.read(loggerProvider);

    NavigationManager.instance.setupNavigationRoutes(_appRouter);
    routeObserver = ref.read(routeObserverProvider);
    _res = ref.read(resourceProvider);
    iLifecycleState = LifecycleStateImpl();
    iLifecycleState.register(this);

    // Initialize auth state listener
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Initialize auth state service
      ref.read(authStateServiceProvider);
      _logger.i('✅ Auth state service initialized');

      precacheImage(AssetImage(dogPngLogo), context);
      ref.read(connectivityProvider.notifier).listen();
    });
  }

  @override
  Widget build(BuildContext context) {
    // Update deep link handler with context
    DeepLinkLogger().updateContext(context, ref);

    // Define your fixed logical size and DPR
    final Size _ = Size(_res.appPixels.dp360, _res.appPixels.dp360 * 2);

    // Calculate the scaling factor
    final FlutterView window = View.of(context);
    // Override MediaQuery with fixed values
    final MediaQueryData mediaQuery = MediaQueryData.fromView(window);

    return MediaQuery(
      data: mediaQuery,
      child: WillPopScope(
        onWillPop: () async {
          if (_navigationService.navigatorKey.currentState?.canPop() ?? false) {
            _navigationService.goBack();
            return false;
          }
          return true;
        },
        child: MaterialApp(
          title: '$appName App',
          theme: _res.themes.appTheme,
          debugShowCheckedModeBanner: false,
          navigatorObservers: <NavigatorObserver>[routeObserver],
          navigatorKey: _navigationService.navigatorKey,
          onGenerateRoute: _appRouter.generateRoute,
          builder: (_, Widget? wid) {
            if (wid != null) {
              // Always wrap wid in ScrollConfiguration and MediaQuery
              final wrappedWid = ScrollConfiguration(
                behavior: AppScrollBehaviour(),
                child: MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: TextScaler.noScaling,
                    devicePixelRatio: 2.0,
                  ),
                  child: wid,
                ),
              );

              // Move connectivity watch inside builder to avoid rebuilding the whole app
              return Consumer(
                builder: (context, ref, child) {
                  final connectivityState = ref.watch(connectivityProvider);
                  final hasInternet = connectivityState.isConnected ?? false;
                  final isInitialized =
                      connectivityState.isInitialised ?? false;

                  if (isInitialized && !hasInternet) {
                    debugPrint('📡 No Internet - Showing NoInternetScreen');
                    return Stack(children: [child!, const NoInternetScreen()]);
                  }
                  return child!;
                },
                child: wrappedWid,
              );
            }

            return const SizedBox.shrink();
          },
          home: SplashScreen(),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _logger.i('Disposing AppRoot');
    // Cancel connectivity listener
    ref.read(connectivityProvider.notifier).cancel();
    super.dispose();
  }
}

class AppScrollBehaviour extends ScrollBehavior {
  const AppScrollBehaviour();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    return const ClampingScrollPhysics();
  }
}
