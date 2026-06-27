import 'dart:async';
import 'dart:developer';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:whiskers_flutter_app/src/exceptions/server_error_exception.dart';
import 'package:whiskers_flutter_app/src/models/data_sync_result.dart';
import 'package:whiskers_flutter_app/src/styles/utils/app_styles.dart';
import 'package:whiskers_flutter_app/src/viewmodel/data_sync/media_storage.dart';
import 'package:whiskers_flutter_app/src/widgets/common_widgets/New/continue_button.dart';
import '../../common_utility/common_utility.dart';
import '../../provider.dart';
import '../../styles/resources.dart';

class LoadingScreen extends ConsumerStatefulWidget {
  const LoadingScreen({super.key});

  @override
  LoadingScreenState createState() => LoadingScreenState();
}

class LoadingScreenState extends ConsumerState<LoadingScreen>
    with SingleTickerProviderStateMixin {
  bool _isSyncing = false;
  Timer? dataSyncTimer;
  bool isNeutralToNeutralDownloaded = false;
  bool isAppInForeground = true;
  bool isMediaCompleted = false;
  String petType = '';
  // Download progress tracking
  int totalMediaCount = 0;
  int downloadedMediaCount = 0;
  bool showDownloadProgress = false;
  String statusMessage =
      "Your images are currently being\nevaluated. Please wait a few minutes.";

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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((timeStamp) async {
      final sharedPreferencesService = ref.read(
        sharedPreferencesServiceProvider,
      );
      petType = await sharedPreferencesService.getPetType() ?? 'cat';
    });
    _percentageController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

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

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _onSkipPressed();
    });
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
    if ((newPercentage - currentValue).abs() < 0.5) return;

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
      final stage1 = onboardingData?.mediaStatus.firstWhere(
        (item) => item.stage == 'stage-1',
        orElse: () => MediaStatusItem(stage: '', progress: ''),
      );

      if (stage1?.progress.toLowerCase() == 'complete') {
        return true;
      } else if (stage1?.progress.toLowerCase() == 'incomplete') {
        if (mounted) {
          setState(() {
            statusMessage =
                "We're getting your pet ready,\nplease check back in 10 mins.";
            showDownloadProgress = false;
          });
        }
        return false;
      }

      return false;
    } catch (e) {
      return false;
    }
  }

  void _startPeriodicDataSync() {
    if (isNeutralToNeutralDownloaded) {
      log('Stage-1 already complete, skipping periodic sync timer');
      _navigateToNextScreen();
      return;
    }

    _checkAndSyncData();
    dataSyncTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (!isNeutralToNeutralDownloaded && mounted && isAppInForeground) {
        log('Periodic sync check - attempt at ${DateTime.now()}');
        _checkAndSyncData();
      } else if (isNeutralToNeutralDownloaded) {
        log('Stage-1 complete, stopping periodic sync');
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
        isNeutralToNeutralDownloaded = true;
        dataSyncTimer?.cancel();
        dataSyncTimer = null;
        await _navigateToNextScreen();
        return;
      }

      final syncService = ref.read(dataSyncServiceProvider);
      final result = await syncService.syncData(context, ref);

      if (result != null) {
        if (result.media.isNotEmpty) {
          debugPrint(
            'Sync successful: ${result.media.length} media items received',
          );
          await ref.read(mediaViewModelProvider.notifier).refresh();
        }

        final existsAfterSync = await _checkStage1CompleteOrNot();

        if (existsAfterSync) {
          log(
            '✅ Server reports Stage-1 complete after sync. Stopping polling.',
          );
          isNeutralToNeutralDownloaded = true;
          dataSyncTimer?.cancel();
          dataSyncTimer = null;
          if (mounted) {
            setState(() {});
          }
          await _navigateToNextScreen();
        } else {
          statusMessage =
              "We're getting your pet ready,\nplease check back in 10 mins.";
          showDownloadProgress = false;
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
          showDownloadProgress = false;
        });
      }
    } catch (e) {
      log('Error in periodic data sync: $e');
    }
  }

  Future<void> _onSkipPressed() async {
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
              // Show progress only when downloading
              if (total > 0) {
                showDownloadProgress = true;
                statusMessage = "Checking your pet...";
                _animatePercentage(newPercentage);
              }
            });
          }
        },
      );
      if (result != null) {
        final exists = await _checkStage1CompleteOrNot();

        if (exists) {
          log('✅ Server reports Stage-1 complete in _onSkipPressed.');
          isNeutralToNeutralDownloaded = true;
          dataSyncTimer?.cancel();
          dataSyncTimer = null;

          // Update UI based on media availability
          if (result.media.isNotEmpty) {
            debugPrint(
              'Sync successful: ${result.media.length} media items received',
            );

            if (mounted) {
              setState(() {
                // Ensure we have the total count
                if (totalMediaCount == 0) {
                  totalMediaCount = result.media.length;
                  downloadedMediaCount = result.media.length;
                  _animatePercentage(100);
                }
                showDownloadProgress = true;
                statusMessage = "Checking your pet...";
              });
            }

            await ref.read(mediaViewModelProvider.notifier).refresh();
          } else {
            // Stage-1 complete but no media - don't show anything
            debugPrint('Stage-1 complete but no new media to sync');
            if (mounted) {
              setState(() {
                showDownloadProgress = false;
                statusMessage = "";
              });
            }
          }

          await _navigateToNextScreen();
        } else if (!isNeutralToNeutralDownloaded) {
          log('Stage-1 not complete, starting periodic polling');
          _startPeriodicDataSync();
        } else {
          log(
            'Stage-1 complete but assets not ready, waiting for retry/manual action',
          );
          // We don't restart the periodic timer here because Stage-1 is complete
          await _navigateToNextScreen();
        }
      } else if (!isNeutralToNeutralDownloaded) {
        _startPeriodicDataSync();
      }
    } on ServerErrorException catch (e) {
      log('Server error during sync: $e');
      if (mounted) {
        setState(() {
          hasServerError = true;
          serverErrorMessage = e.message;
          showDownloadProgress = false;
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

    if (isNeutralToNeutralDownloaded && assetsReady) {
      log(
        '🚀 All systems go: Stage 1 complete and assets verified. Navigating to home.',
      );
      ref
          .read(navigationServiceProvider)
          .pushNamedAndRemoveUntil(RoutePaths.videoScreen);
    } else if (isNeutralToNeutralDownloaded && !assetsReady) {
      log('⚠️ Stage 1 complete but assets not verified. Re-triggering sync.');
      await _onSkipPressed();
    }
  }

  @override
  Widget build(BuildContext context) {
    final Resources _ = ref.read(resourceProvider);

    return Scaffold(
      body: Stack(
        children: [
          SizedBox(
            width: double.infinity,
            height: double.infinity,
            child: Image.asset(
              splashBg,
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
                      : showDownloadProgress && totalMediaCount > 0
                      ? _buildProgressContent()
                      : !isNeutralToNeutralDownloaded &&
                            statusMessage.isNotEmpty
                      ? _buildStatusContent()
                      : const SizedBox.shrink(),
                ),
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
          "Syncing your pet, $_displayedPercentage% complete",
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
        CatLoader(progress: _displayedPercentage / 100, petType: petType),
      ],
    );
  }

  Widget _buildStatusContent() {
    return Column(
      key: const ValueKey('status'),
      children: [
        const SizedBox(height: 24),
        Column(
          children: [
            Text(
              statusMessage,
              textAlign: TextAlign.center,
              style: AppTextStyle().commonTextStyle(
                fontSize: 15,
                appFontStyle: AppFontStyle.medium,
              ),
            ),
            // const SizedBox(height: 8),
            // Text(
            //   "Please do not close the app.",
            //   textAlign: TextAlign.center,
            //   style: AppTextStyle().commonTextStyle(
            //     fontSize: 14,
            //     appFontStyle: AppFontStyle.regular,
            //   ),
            // ),
          ],
        ),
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
        CommonButton(
          label: "Try Again",
          onTap: _isSyncing ? null : _onSkipPressed,
        ),
      ],
    );
  }
}

class CatLoader extends StatefulWidget {
  final double? progress;
  final String petType;
  const CatLoader({super.key, this.progress, required this.petType});

  @override
  State<CatLoader> createState() => _CatLoaderState();
}

class _CatLoaderState extends State<CatLoader>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  double _currentProgress = 0.0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );

    if (widget.progress == null) {
      _controller.repeat();
      _animation = CurvedAnimation(parent: _controller, curve: Curves.linear);
    } else {
      _currentProgress = widget.progress!;
      _animation =
          Tween<double>(begin: 0.0, end: widget.progress!).animate(
            CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
          )..addListener(() {
            if (mounted) {
              _currentProgress = _animation.value;
            }
          });
      _controller.forward();
    }
  }

  @override
  void didUpdateWidget(CatLoader oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.progress != null) {
      if (widget.progress != oldWidget.progress) {
        final double startProgress = _currentProgress;
        final double endProgress = widget.progress!;
        if ((endProgress - startProgress).abs() > 0.005) {
          _controller.stop();
          _controller.duration = const Duration(milliseconds: 600);
          _animation =
              Tween<double>(begin: startProgress, end: endProgress).animate(
                CurvedAnimation(
                  parent: _controller,
                  curve: Curves.easeOutCubic,
                ),
              )..addListener(() {
                if (mounted) {
                  _currentProgress = _animation.value;
                }
              });
          _controller.forward(from: 0);
        }
      }
    } else if (oldWidget.progress != null) {
      _controller.duration = const Duration(seconds: 4);
      _animation = CurvedAnimation(parent: _controller, curve: Curves.linear);
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double barWidth = MediaQuery.of(context).size.width * 0.7;

    return Align(
      alignment: Alignment.bottomCenter,
      child: SizedBox(
        width: barWidth,
        height: 60,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.centerLeft,
          children: [
            Container(
              width: barWidth,
              height: 20,
              decoration: BoxDecoration(
                color: const Color(0xFFFFCC80).withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(30),
              ),
            ),

            // Progress fill
            AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                double displayProgress = widget.progress == null
                    ? _animation.value
                    : _currentProgress;

                return Container(
                  width: (barWidth - 4) * displayProgress,
                  height: 20,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xFFFFCC80).withValues(alpha: 0.6),
                        const Color(0xFFFFCC80).withValues(alpha: 0.5),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(30),
                  ),
                );
              },
            ),

            // Paw prints
            AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                double displayProgress = widget.progress == null
                    ? _animation.value
                    : _currentProgress;

                double progressWidth = (barWidth - 60) * displayProgress;
                int pawCount = (progressWidth / 30).floor();
                return Stack(
                  children: List.generate(pawCount, (index) {
                    double opacity = 1.0 - (index / (pawCount + 5));
                    opacity = opacity.clamp(0.25, 1.0);
                    return Positioned(
                      left: index * 30 + 10,
                      top: 24,
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 200),
                        opacity: opacity,
                        child: Transform.scale(
                          scale: 0.9 + (opacity * 0.1),
                          child: Image.asset(pawImage, height: 12),
                        ),
                      ),
                    );
                  }),
                );
              },
            ),

            AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                double displayProgress = widget.progress == null
                    ? _animation.value
                    : _currentProgress;
                return ClipRect(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: EdgeInsets.only(
                        bottom: 18,
                        left: ((barWidth - 60) * displayProgress).clamp(
                          0.0,
                          barWidth - 60,
                        ),
                      ),
                      child: Image.asset(
                        widget.petType.toString().toLowerCase().contains("cat")
                            ? "assets/splash/cat_walk.png"
                            : walkDog,
                        height: 32,
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
