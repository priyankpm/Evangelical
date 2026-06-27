import 'dart:async';
import 'dart:developer';
import 'dart:io';

import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:whiskers_flutter_app/src/common_utility/auth_helper.dart';
import 'package:whiskers_flutter_app/src/common_utility/deep_link_handler.dart';
import 'package:whiskers_flutter_app/src/exceptions/server_error_exception.dart';
import 'package:whiskers_flutter_app/src/models/data_sync_result.dart';
import 'package:whiskers_flutter_app/src/provider/providers.dart';
import 'package:whiskers_flutter_app/src/styles/utils/app_styles.dart';
import 'package:whiskers_flutter_app/src/viewmodel/data_sync/media_storage.dart';
import 'package:whiskers_flutter_app/src/widgets/common_widgets/New/continue_button.dart';
import 'package:whiskers_flutter_app/src/widgets/common_widgets/dashed_border.dart';
import 'package:whiskers_flutter_app/src/widgets/data_sync/loading_screen.dart';

import '../../common_utility/route_paths.dart';
import '../../provider.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  SplashScreenState createState() => SplashScreenState();
}

class SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  bool _isSyncing = false;
  String token = "";

  Timer? dataSyncTimer;
  bool isStage1Complete = false;
  bool isAppInForeground = true;
  String statusMessage = "";

  int totalMediaCount = 0;
  int downloadedMediaCount = 0;
  bool showProgress = false;

  // Server error handling
  bool hasServerError = false;
  String? serverErrorMessage;

  late AnimationController _percentageController;
  late Animation<double> _percentageAnimation;
  int _displayedPercentage = 0;

  int get completionPercentage {
    if (totalMediaCount == 0) return 0;
    return ((downloadedMediaCount / totalMediaCount) * 100).round();
  }
  String petType = '';

  @override
  void initState() {
    super.initState();
    _percentageController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    WidgetsBinding.instance.addPostFrameCallback((timeStamp) async {
      final sharedPreferencesService = ref.read(
        sharedPreferencesServiceProvider,
      );
      petType = await sharedPreferencesService.getPetType() ?? 'cat';
    });

    _percentageAnimation =
        Tween<double>(begin: 0, end: 0).animate(
          CurvedAnimation(
            parent: _percentageController,
            curve: Curves.easeOutCubic,
          ),
        )..addListener(() {
          if (mounted) {
            setState(() {
              _displayedPercentage = _percentageAnimation.value.round();
            });
          }
        });

    WidgetsBinding.instance.addPostFrameCallback((timeStamp) async {
      final logger = ref.read(loggerProvider);
      final sharedPreferencesService = ref.read(
        sharedPreferencesServiceProvider,
      );

      // First, try to restore session from stored tokens
      logger.i('🔄 Attempting to restore session');
      final sessionRestored = await AuthHelper.restoreSession(ref);

      if (sessionRestored) {
        logger.i('✅ Session restored, proceeding with data sync');
        // Set token so UI shows progress
        token = await sharedPreferencesService.getAccessToken() ?? "restored";
        if (mounted) {
          setState(() {});
          await _dataSync();
          clearCustomBg();
        }
      } else {
        // No valid session, check for access token
        token = await sharedPreferencesService.getAccessToken() ?? "";

        if (token.isEmpty) {
          // Check if deep link auth is in progress - wait for it
          if (DeepLinkLogger.isDeepLinkAuthInProgress) {
            logger.i('⏳ Deep link auth in progress, waiting...');
            // Wait for auth to complete (will trigger signedIn event)
            return;
          }

          logger.i('No token found, navigating to login');
          await Future.delayed(const Duration(seconds: 2));
          if (mounted) {
            ref.read(splashViewModelProvider).pushCreateAccountScreen();
          }
        } else {
          // Has token but session restoration failed - try data sync anyway
          logger.w(
            'Token exists but session restore failed, attempting data sync',
          );
          if (mounted) {
            await _dataSync();
            clearCustomBg();
          }
        }
      }
    });
  }

  Future<void> clearCustomBg() async {
    if (!mounted) return;
    try {
      final backgroundNotifier = ref.read(useBackgroundImageProvider.notifier);
      final customBgService = ref.read(customBackgroundServiceProvider);
      final customBgPath = await backgroundNotifier.getCustomBackgroundPath();

      print("customBgPath ::::: >>>>> $customBgPath");

      if (customBgPath == null) {
        throw Exception('No custom background found');
      }
      await customBgService.removeCustomBackgroundByPath(customBgPath);
      await backgroundNotifier.loadBackgroundImagesFromStorage(ref);
      backgroundNotifier.jumpToIndex(0);
      final file = File(customBgPath);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e) {
      log('Error deleting custom background: $e');
    }
  }

  @override
  void dispose() {
    dataSyncTimer?.cancel();
    dataSyncTimer = null;
    _percentageController.dispose();
    super.dispose();
  }

  void _animatePercentage(int newPercentage) {
    if (!mounted) return;

    final currentValue = _percentageAnimation.value;

    if ((newPercentage - currentValue).abs() < 1) return;

    _percentageAnimation =
        Tween<double>(
          begin: currentValue,
          end: newPercentage.toDouble(),
        ).animate(
          CurvedAnimation(
            parent: _percentageController,
            curve: Curves.easeOutCubic,
          ),
        );
    _percentageController.forward(from: 0);
  }

  Future<bool> _checkStage1CompleteOrNot() async {
    try {
      final onboardingData = await MediaStorage.getOnboardingStage();

      if (onboardingData == null) {
        log('No onboarding stage data found');
        return false;
      }

      log('Checking onboarding stage: AppStatus=${onboardingData.appStatus}');

      final stage1 = onboardingData.mediaStatus.firstWhere(
        (item) => item.stage == 'stage-1',
        orElse: () => MediaStatusItem(stage: '', progress: ''),
      );

      log('Stage-1 progress: ${stage1.progress}');

      if (stage1.progress.toLowerCase() == 'complete') {
        log('Stage-1 is complete!');
        return true;
      } else if (stage1.progress.toLowerCase() == 'incomplete') {
        log('Stage-1 is incomplete');
        if (mounted) {
          setState(() {
            statusMessage =
                "We're getting your pet ready,\nplease check back in 10 mins.";
            showProgress = false;
          });
        }
        return false;
      }

      return false;
    } catch (e) {
      log('Error checking stage-1 status: $e');
      return false;
    }
  }

  void _startPeriodicDataSync() {
    if (isStage1Complete) {
      log('Stage-1 already complete, skipping periodic sync timer');
      _navigateToNextScreen();
      return;
    }

    _checkAndSyncData();
    dataSyncTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (!isStage1Complete && mounted && isAppInForeground) {
        log('Periodic check triggered - checking stage-1 status');
        _checkAndSyncData();
      } else if (isStage1Complete) {
        log('Stage-1 complete, canceling timer');
        timer.cancel();
        _navigateToNextScreen();
      }
    });
  }

  Future<void> _checkAndSyncData() async {
    try {
      final exists = await _checkStage1CompleteOrNot();

      if (exists) {
        log('✅ Server reports Stage-1 complete. Stopping polling.');
        isStage1Complete = true;
        dataSyncTimer?.cancel();
        dataSyncTimer = null;
        await _navigateToNextScreen();
        return;
      }

      await ref.read(mediaViewModelProvider.notifier).init();
      final syncService = ref.read(dataSyncServiceProvider);
      final result = await syncService.syncData(
        context,
        ref,
        isMediaNotAvailable: true,
      );

      if (result != null) {
        final existsAfterSync = await _checkStage1CompleteOrNot();

        if (existsAfterSync) {
          log(
            '✅ Server reports Stage-1 complete after sync. Stopping polling.',
          );
          isStage1Complete = true;
          dataSyncTimer?.cancel();
          dataSyncTimer = null;
          if (mounted) {
            setState(() {});
          }
          await _navigateToNextScreen();
        } else {
          showProgress = true;
          statusMessage =
              "We're getting your pet ready,\nplease check back in 10 mins.";
          log('Stage-1 not yet complete, current polling will continue');
          setState(() {});
        }
      }
    } on ServerErrorException catch (e) {
      log('Server error in periodic data sync: $e');
      dataSyncTimer?.cancel();
      if (mounted) {
        setState(() {
          hasServerError = true;
          serverErrorMessage = e.message;
          showProgress = false;
        });
      }
    } catch (e) {
      log('Error in periodic data sync: $e');
    }
  }

  Future<void> _dataSync() async {
    if (_isSyncing) return;

    setState(() {
      _isSyncing = true;
      hasServerError = false;
      serverErrorMessage = null;
    });

    try {
      await ref.read(mediaViewModelProvider.notifier).init();
      final syncService = ref.read(dataSyncServiceProvider);

      final result = await syncService.syncData(
        context,
        ref,
        onDownloadProgress: (downloaded, total) {
          if (mounted) {
            final newPercentage = ((downloaded / total) * 100).round();
            setState(() {
              downloadedMediaCount = downloaded;
              totalMediaCount = total;
              if (total > 0) {
                showProgress = true;
                statusMessage = "Syncing your pet...";
                _animatePercentage(newPercentage);
              }
            });
          }
        },
      );

      if (result != null) {
        final exists = await _checkStage1CompleteOrNot();

        if (exists) {
          log('✅ Server reports Stage-1 complete in _dataSync.');
          isStage1Complete = true;
          dataSyncTimer?.cancel();
          dataSyncTimer = null;

          if (result.media.isNotEmpty) {
            debugPrint(
              'Sync successful: ${result.media.length} media items received',
            );

            if (mounted) {
              setState(() {
                if (totalMediaCount == 0) {
                  totalMediaCount = result.media.length;
                  downloadedMediaCount = result.media.length;
                  _animatePercentage(100);
                }
                showProgress = true;
                statusMessage = "Checking your pet...";
              });
            }

            await ref.read(mediaViewModelProvider.notifier).refresh();
            await Future.delayed(const Duration(milliseconds: 800));
          } else {
            debugPrint('Stage-1 complete but no new media to sync');
            if (mounted) {
              setState(() {
                showProgress = false;
                statusMessage = "";
              });
            }
          }

          await _navigateToNextScreen();
        } else if (!isStage1Complete) {
          log('Stage-1 not complete, starting periodic polling');
          _startPeriodicDataSync();
        } else {
          log(
            'Stage-1 complete but assets not ready, waiting for retry/manual action',
          );
          // We don't restart the periodic timer here because Stage-1 is complete
          await _navigateToNextScreen();
        }
      }
    } on ServerErrorException catch (e) {
      log('Server error during sync: $e');
      if (mounted) {
        setState(() {
          hasServerError = true;
          serverErrorMessage = e.message;
          showProgress = false;
        });
      }
    } catch (e) {
      debugPrint('Error during sync: $e');
      _startPeriodicDataSync();
    } finally {
      if (mounted) {
        setState(() {
          _isSyncing = false;
        });
      }
    }
  }

  Future<void> _navigateToNextScreen() async {
    if (!mounted) return;

    final syncService = ref.read(dataSyncServiceProvider);
    final assetsReady = await syncService.areAllAssetsReady();

    if (isStage1Complete && assetsReady) {
      log(
        '🚀 All systems go: Stage 1 complete and assets verified. Navigating to home.',
      );
      ref
          .read(navigationServiceProvider)
          .pushNamedAndRemoveUntil(RoutePaths.videoScreen);
    } else if (isStage1Complete && !assetsReady) {
      log('⚠️ Stage 1 complete but assets not verified. Re-triggering sync.');
      await _dataSync();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          SizedBox(
            width: double.infinity,
            height: double.infinity,
            child: Image.asset(
              // 'assets/splash/splash_bg.png',
              'assets/splash/splash_bg_1.png',
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
            ),
          ),
          Positioned(
            right: 0,
            left: 0,
            top: MediaQuery.of(context).size.height * 0.12,
            child: Column(
              children: [
                Center(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 30, left: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Center(
                          child: Image.asset(
                            "assets/splash/logo.png",
                            width: 400,
                          ),
                        ),
                        SizedBox(height: 5),

                        AutoSizeText(
                          "Evangelical",
                          maxLines: 1,
                          style: AppTextStyle().commonTextStyle(
                            fontSize: 30,
                            textColor: Color(0xff052022),
                            appFontStyle: AppFontStyle.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (token.isNotEmpty) ...[
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 500),
                    switchInCurve: Curves.easeInOut,
                    switchOutCurve: Curves.easeInOut,
                    transitionBuilder:
                        (Widget child, Animation<double> animation) {
                          return FadeTransition(
                            opacity: animation,
                            child: SlideTransition(
                              position: Tween<Offset>(
                                begin: const Offset(0, 0.1),
                                end: Offset.zero,
                              ).animate(animation),
                              child: child,
                            ),
                          );
                        },
                    child: hasServerError
                        ? _buildServerErrorContent()
                        : showProgress && totalMediaCount > 0
                        ? _buildProgressContent()
                        : !isStage1Complete && statusMessage.isNotEmpty
                        ? _buildStatusContent()
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressContent() {
    return Column(
      key: const ValueKey('progress'),
      children: [
        const SizedBox(height: 24),
        Text(
          "Checking your pet, $_displayedPercentage% complete",
          key: ValueKey<int>(_displayedPercentage),
          textAlign: TextAlign.center,
          style: AppTextStyle().commonTextStyle(
            fontSize: 16,
            appFontStyle: AppFontStyle.medium,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          "Please do not close the app.",
          textAlign: TextAlign.center,
          style: AppTextStyle().commonTextStyle(
            fontSize: 14,
            appFontStyle: AppFontStyle.regular,
          ),
        ),
        SizedBox(height: MediaQuery.of(context).size.height * 0.02),
        CatLoader(progress: _displayedPercentage / 100,petType: petType,),
      ],
    );
  }

  Widget _buildStatusContent() {
    return Column(
      key: const ValueKey('status'),
      children: [
        const SizedBox(height: 24),
        Text(
          statusMessage,
          textAlign: TextAlign.center,
          style: AppTextStyle().commonTextStyle(
            fontSize: 16,
            appFontStyle: AppFontStyle.medium,
          ),
        ),
        // const SizedBox(height: 12),
        // Text(
        //   "Please do not close the app.",
        //   textAlign: TextAlign.center,
        //   style: AppTextStyle().commonTextStyle(
        //     fontSize: 14,
        //     appFontStyle: AppFontStyle.regular,
        //   ),
        // ),
        SizedBox(height: MediaQuery.of(context).size.height * 0.02),
         IntrinsicWidth(child: CatLoader(petType: petType,)),
      ],
    );
  }

  Widget _buildServerErrorContent() {
    return Column(
      key: const ValueKey('server_error'),
      children: [
        const SizedBox(height: 24),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Text(
            serverErrorMessage ??
                'The server is slow. Please try again after some time.',
            textAlign: TextAlign.center,
            style: AppTextStyle().commonTextStyle(
              fontSize: 18,
              appFontStyle: AppFontStyle.medium,
            ),
          ),
        ),
        SizedBox(height: MediaQuery.of(context).size.height * 0.025),

        CommonButton(label: "Try Again", onTap: _isSyncing ? null : _dataSync),
      ],
    );
  }
}
