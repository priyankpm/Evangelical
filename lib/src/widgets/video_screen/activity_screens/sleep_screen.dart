import 'dart:async';
import 'dart:developer';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flick_video_player/flick_video_player.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:showcaseview/showcaseview.dart';
import 'package:visibility_detector/visibility_detector.dart';
import 'package:whiskers_flutter_app/src/enum/pet_activity_enum.dart';
import 'package:whiskers_flutter_app/src/models/activity_model.dart';
import 'package:whiskers_flutter_app/src/provider.dart';
import 'package:whiskers_flutter_app/src/provider/providers.dart';
import 'package:whiskers_flutter_app/src/provider/session_provider.dart';
import 'package:whiskers_flutter_app/src/util/app_image_helper.dart';
import 'package:whiskers_flutter_app/src/util/app_showcase.dart';
import 'package:whiskers_flutter_app/src/viewmodel/data_sync/media_storage.dart';
import 'package:whiskers_flutter_app/src/widgets/common_widgets/thought_bubble.dart';

import '../../../models/count_sheep_model.dart';
import '../../../styles/utils/common_constants.dart';
import '../../../viewmodel/video/gif_controller.dart';
import '../animation_player/data_manager.dart';

const String _defaultBackground =bedRoom;

bool _isProcessingTap = false;

class SleepScreen extends ConsumerStatefulWidget {
  const SleepScreen({
    required this.flickManager,
    required this.dataManager,
    required this.pauseOnTap,
    this.sleepBubbleOverlap = 0.3,
    super.key,
  });

  final FlickManager flickManager;
  final AnimationPlayerDataManager dataManager;
  final bool pauseOnTap;
  // How much the sleep bubble may intrude into the pet image area.
  // Range: 0.0 (no overlap) .. 1.0 (can overlap entire pet area)
  final double sleepBubbleOverlap;

  @override
  ConsumerState<SleepScreen> createState() => _SleepScreenState();
}

class _SleepScreenState extends ConsumerState<SleepScreen> {
  String? _previousPetState;
  bool _isInitialLoad = true;

  // Showcase keys
  final GlobalKey _petAreaKey = GlobalKey();
  bool _sleepScreenShowcaseShown = false;
  String sleepTime = '';
  // Alternating message functionality
  Timer? _messageAlternatingTimer;
  bool _showDynamicMessage = true; // Start with dynamic message
  String? _sleepThoughtBubble;

  // Memory Cloud
  Timer? _memoryCloudTimer;
  int _currentMemoryIndex = 0;
  double _currentAspectRatio = 16.0 / 9.0; // Default aspect ratio
  bool _isTransitioning = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      ref.read(videoControllerProvider.notifier).updateCurrentScreen('sleep');
      final prefsService = ref.read(sharedPreferencesServiceProvider);
      await prefsService.getSleepTime().then(
        (value) => setState(() => sleepTime = value ?? ''),
      );
      await _loadSleepThoughtBubble();
      _startMessageAlternatingTimer();
      _initializeMemoryFrames();
      _checkAndShowSleepScreenShowcase();
    });
  }

  @override
  void dispose() {
    _messageAlternatingTimer?.cancel();
    _messageAlternatingTimer = null;
    _memoryCloudTimer?.cancel();
    super.dispose();
  }

  /// Load thought bubble message from storage
  Future<void> _loadSleepThoughtBubble() async {
    try {
      final bubble = await MediaStorage.getPetThoughtBubble();
      if (mounted) {
        setState(() {
          _sleepThoughtBubble = bubble?.message;
        });
      }
    } catch (e) {
      log('Error loading sleep thought bubble: $e');
    }
  }

  /// Start alternating between dynamic and static messages every 2 minutes
  void _startMessageAlternatingTimer() {
    _messageAlternatingTimer = Timer.periodic(const Duration(minutes: 2), (
      timer,
    ) {
      if (mounted) {
        setState(() {
          _showDynamicMessage = !_showDynamicMessage;
        });
      }
    });
  }

  Future<void> _checkAndShowSleepScreenShowcase() async {
    final showcaseManager = ref.read(showcaseFlowProvider.notifier);

    if (showcaseManager.shouldShowSleepScreenShowcase() &&
        !_sleepScreenShowcaseShown) {
      await Future.delayed(const Duration(milliseconds: 500));

      if (mounted) {
        _sleepScreenShowcaseShown = true;
        showcaseManager.setShowcaseRunning(true);
        ShowcaseView.get().startShowCase([_petAreaKey]);
      }
    }
  }

  Future<void> _initializeMemoryFrames() async {
    print("🖼️ Initializing memory frames for sleep screen...");

    try {
      await ref.read(memoryFrameProvider.notifier).init();
      _forceLoadMemoryFrames();

      setState(() {
        _isInitialLoad = false;
      });

      print("✅ Memory frames initialized successfully");
    } catch (e) {
      print("❌ Error initializing memory frames: $e");
      setState(() {
        _isInitialLoad = false;
      });
    }
  }

  void _startMemoryCloudTimer(int photoCount) {
    _memoryCloudTimer?.cancel();
    if (photoCount > 1) {
      _memoryCloudTimer = Timer.periodic(const Duration(seconds: 4), (timer) {
        if (mounted) {
          _handleImageTransition(photoCount);
        }
      });
    }
  }

  Future<void> _handleImageTransition(int photoCount) async {
    if (_isTransitioning) return;

    setState(() {
      _isTransitioning = true;
    });

    // Short delay before transitioning
    await Future.delayed(const Duration(milliseconds: 100));

    if (!mounted) return;

    setState(() {
      _currentMemoryIndex = (_currentMemoryIndex + 1) % photoCount;
      _isTransitioning = false;
    });
  }

  Future<double> _getImageAspectRatio(String imagePath) async {
    try {
      final ImageProvider imageProvider = imagePath.startsWith('assets/')
          ? AssetImage(imagePath) as ImageProvider
          : FileImage(File(imagePath));

      final imageStream = imageProvider.resolve(const ImageConfiguration());
      final completer = Completer<ui.Image>();

      late ImageStreamListener listener;
      listener = ImageStreamListener((ImageInfo info, bool _) {
        completer.complete(info.image);
        imageStream.removeListener(listener);
      });

      imageStream.addListener(listener);
      final image = await completer.future.timeout(
        const Duration(seconds: 2),
        onTimeout: () => throw TimeoutException('Image load timeout'),
      );

      final aspectRatio = image.width / image.height;
      return aspectRatio.clamp(0.5, 2.0); // Reasonable bounds
    } catch (e) {
      print('Error getting image aspect ratio: $e');
      return 16.0 / 9.0; // Default fallback
    }
  }

  void _updateAspectRatioForCurrentImage(List<String> imagePaths) async {
    if (imagePaths.isEmpty || _currentMemoryIndex >= imagePaths.length) return;

    final aspectRatio = await _getImageAspectRatio(
      imagePaths[_currentMemoryIndex % imagePaths.length],
    );

    if (mounted && (_currentAspectRatio - aspectRatio).abs() > 0.01) {
      setState(() {
        _currentAspectRatio = aspectRatio;
      });
    }
  }

  void _forceLoadMemoryFrames() {
    print("🖼️ Force loading memory frames...");
    final currentFrames = ref.read(memoryFrameProvider);
    ref.read(memoryFrameProvider.notifier).notifyChanges([...currentFrames]);
  }

  void _handlePetTap() async {
    print("🐾 Pet tap handler invoked");
    if (_isProcessingTap) return;
    _isProcessingTap = true;

    // Complete showcase if active
    final showcaseState = ref.read(showcaseFlowProvider);
    if (showcaseState.isShowcaseRunning && _sleepScreenShowcaseShown) {
      try {
        log("Pet tapped during sleep showcase - completing");
        ShowcaseView.get().dismiss();
        await ref
            .read(showcaseFlowProvider.notifier)
            .completeSleepScreenShowcase(context);
        log("Sleep screen showcase completed");
        _sleepScreenShowcaseShown = false;
        await Future.delayed(const Duration(milliseconds: 150));
      } catch (e) {
        log("Error dismissing showcase: $e");
      }
    }

    final videoNotifier = ref.read(videoControllerProvider.notifier);
    final videoController = ref.read(videoControllerProvider);
    final currentPetState = videoController.currentState;

    print("🐾 === PET TAP DETECTED ===");
    print("🐾 Current state: $currentPetState");
    print("🐾 Screen: sleep");

    print(
      "🐾 ==================condition======${currentPetState == stateSleeping}",
    );
    if (currentPetState == stateSleeping) {
      print("🐾 Waking up pet...");
      ref.read(sessionProvider.notifier).setInteractedOnSleep();
      final isCountSheepOpen =
          ref.read(countSheepProvider).showCountSheepScreen == true;
      if (isCountSheepOpen) {
        ref
            .read(countSheepProvider.notifier)
            .notifyChanges(
              CountSheepModel(showCountSheepScreen: false, sheepCount: 0),
            );
      }

      videoNotifier.wakeUpFromSleep();
      print("✅ Wake up command sent to VideoController");
    } else if (currentPetState == stateIdle) {
      print("🐏 Starting count sheep...");
      ref.read(sessionProvider.notifier).setInteractedOnSleep();

      final isCountSheepOpen =
          ref.read(countSheepProvider).showCountSheepScreen == true;
      if (!isCountSheepOpen) {
        print("🐏 Starting count sheep Enter......");

        ref
            .read(countSheepProvider.notifier)
            .notifyChanges(
              CountSheepModel(showCountSheepScreen: true, sheepCount: 0),
            );
      }

      print("✅ Count sheep started");
    }

    Future.delayed(const Duration(milliseconds: 1000), () {
      _isProcessingTap = false;
    });
  }

  String _getBedRoomImage() {
    final backgroundState = ref.read(useBackgroundImageProvider);
    if (backgroundState.isNotEmpty && backgroundState.imageExistsAt(1)) {
      final kitchenPath = backgroundState.getImageAt(1)!;
      if (!kitchenPath.startsWith('assets/')) {
        final file = File(kitchenPath);
        if (file.existsSync()) {
          return kitchenPath;
        }
      } else {
        return kitchenPath;
      }
    }
    return _defaultBackground;
  }

  List<String> _getMemoryPhotos(WidgetRef ref) {
    final memoryFrameModel = ref.watch(memoryFrameProvider);
    print("🖼️ Memory frames count: ${memoryFrameModel.length}");

    if (memoryFrameModel.isEmpty) {
      print("❌ No memory frames found or provider returned null");
      return [];
    }

    final photos = memoryFrameModel
        .map((e) => e.imagePath)
        .where((p) => p.isNotEmpty)
        .toList();

    print("🖼️ Valid memory photos: ${photos.length}");

    for (int i = 0; i < photos.length; i++) {
      print("🖼️ Memory $i: ${photos[i]}");
    }

    return photos;
  }

  Widget _buildSafeImage(
    String? imagePath, {
    double? width,
    double? height,
    BoxFit fit = BoxFit.cover,
  }) {
    if (imagePath == null || imagePath.isEmpty) {
      return Container(
        color: const Color(0xFFF5E1C0),
        width: width,
        height: height,
      );
    }

    final fileName = imagePath.split('/').last;
    print("🖼️ Loading image: $fileName (Full path: $imagePath)");

    return AppImageHelper.buildImage(imagePath, boxFit: fit);
  }

  bool isWithinOneHourWindow(String? timeLocal) {
    if (timeLocal == null || timeLocal.trim().isEmpty) {
      return false;
    }
    final now = DateTime.now();
    try {
      final timePart = timeLocal.split('+').first;
      final parts = timePart.split(':');
      if (parts.length < 2) return false;
      final hour = int.parse(parts[0]);
      final minute = int.parse(parts[1]);
      final second = parts.length > 2 ? int.parse(parts[2]) : 0;
      final localTargetTime = DateTime(
        now.year,
        now.month,
        now.day,
        hour,
        minute,
        second,
      );
      final startTime = localTargetTime.subtract(const Duration(hours: 1));
      final endOfDay = DateTime(
        localTargetTime.year,
        localTargetTime.month,
        localTargetTime.day,
        23,
        59,
        59,
      );
      return now.isAfter(startTime) && now.isBefore(endOfDay);
    } catch (e) {
      debugPrint("❌ Failed to parse local time: $timeLocal");
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final videoController = ref.watch(videoControllerProvider);

    final currentPetState = videoController.currentState;
    final memoryPhotos = _getMemoryPhotos(ref);
    final hasMemoryPhotos = memoryPhotos.isNotEmpty;

    final isPetSleeping = currentPetState == stateSleeping;
    final isPetIdle = currentPetState == stateIdle;
    final isTablet = MediaQuery.of(context).size.shortestSide >= 600;
    final mediaHeight = MediaQuery.of(context).size.height;
    final mediaWidth = MediaQuery.of(context).size.width;
    // Reserve a fixed pet area height so the memory cloud never overlaps the pet
    final double petAreaHeight = isTablet
        ? mediaHeight * 0.5
        : mediaHeight * 0.45;
    final showSleepWidget = isWithinOneHourWindow(sleepTime);
    if (_previousPetState != currentPetState) {
      print("🔄 === PET STATE CHANGED IN SLEEP SCREEN ===");
      print("🔄 From: $_previousPetState");
      print("🔄 To: $currentPetState");
      print("Sleep Bubble Overlap: ${widget.sleepBubbleOverlap}");
      print("🔄 Screen: sleep");
      print("🔄 sleepTime============$showSleepWidget");
      print(
        "🔄 ===============${videoController.currentGifPath}========================",
      );

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            _previousPetState = currentPetState;
          });
        }
      });
    }

    print("🔄 sleepTime============$showSleepWidget");

    return VisibilityDetector(
      key: Key('sleep_screen_$currentPetState'),
      onVisibilityChanged: (visibility) {
        final control = widget.flickManager.flickControlManager!;
        if (visibility.visibleFraction == 0) {
          control.autoPause();
        } else if (visibility.visibleFraction == 1) {
          control.autoResume();
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _forceLoadMemoryFrames();
            _checkAndShowSleepScreenShowcase();
          });
        }
      },
      child: Container(
        color: const Color(0xFFF5E1C0),
        child: Stack(
          children: [
            Positioned.fill(child: _buildSafeImage(_getBedRoomImage())),

            if (isPetSleeping)
              Positioned.fill(
                child: Stack(
                  children: [
                    BackdropFilter(
                      filter: ui.ImageFilter.blur(sigmaX: 3.0, sigmaY: 3.0),
                      child: Container(color: Colors.black.withValues(alpha: 0.5)),
                    ),
                    // const TwinklingStars(),
                  ],
                ),
              ),

            if (isPetIdle &&
                showSleepWidget &&
                !ref.watch(sessionProvider).hasInteractedOnSleep)
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                // Allow configurable overlap into the pet image area. A value
                // of 0.5 means the bubble may extend downwards into half the
                // pet area. When overlapping, bubble stays under the pet image
                // because pet image is drawn later in the Stack.
                bottom:
                    (petAreaHeight *
                            (1.0 - widget.sleepBubbleOverlap.clamp(0.0, 1.0)))
                        .clamp(0.0, petAreaHeight),
                child: GestureDetector(
                  onTap: () {
                    _handlePetTap();
                  },
                  child: Container(
                    height: double.infinity,
                    alignment: Alignment.center,
                    child: CloudWithText(
                      padding:
                          _showDynamicMessage && _sleepThoughtBubble != null
                              ? 24
                              : 10,
                      text: _showDynamicMessage && _sleepThoughtBubble != null
                          ? _sleepThoughtBubble!
                          : 'Tap to Sleep',
                    ),
                  ),
                ),
              )
            else if (!isPetSleeping && !ref.watch(sessionProvider).hasInteractedOnSleep)
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                bottom:
                    (petAreaHeight *
                            (1.0 - widget.sleepBubbleOverlap.clamp(0.0, 1.0)))
                        .clamp(0.0, petAreaHeight),
                child: GestureDetector(
                  onTap: () {
                    _handlePetTap();
                  },
                  child: Container(
                    height: double.infinity,
                    alignment: Alignment.center,
                    child: CloudWithText(padding: 10, text: 'Tap to Sleep'),
                  ),
                ),
              ),

            if (isPetSleeping && hasMemoryPhotos && !_isInitialLoad)
              Builder(
                builder: (context) {
                  List<String> imagePathsToUse = [];
                  if (memoryPhotos.isNotEmpty) {
                    if (memoryPhotos.length == 1) {
                      imagePathsToUse = memoryPhotos;
                    } else {
                      for (final item in memoryPhotos) {
                        if (item.startsWith('assets/')) {
                          imagePathsToUse.add(item);
                        } else {
                          try {
                            final file = File(item);
                            if (file.existsSync()) {
                              imagePathsToUse.add(item);
                            } else {
                              log('Image file does not exist: $item');
                            }
                          } catch (e) {
                            log('Error checking image file: $item - $e');
                          }
                        }
                      }
                    }
                  }

                  if (imagePathsToUse.isNotEmpty && _memoryCloudTimer == null) {
                    // Safe initialization: ensure timer starts only once if needed
                    _startMemoryCloudTimer(imagePathsToUse.length);
                    _updateAspectRatioForCurrentImage(imagePathsToUse);
                  }

                  // Update aspect ratio when index changes
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (imagePathsToUse.isNotEmpty) {
                      _updateAspectRatioForCurrentImage(imagePathsToUse);
                    }
                  });

                  return imagePathsToUse.isEmpty
                      ? Container(color: Colors.transparent)
                      : Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          // Allow the memory cloud to overlap into the pet image area.
                          // sleepBubbleOverlap: 0.0 = no overlap, 1.0 = can overlap entire pet area.
                          bottom:
                              (petAreaHeight *
                                      (1.0 -
                                          widget.sleepBubbleOverlap.clamp(
                                            0.0,
                                            1.0,
                                          )))
                                  .clamp(0.0, petAreaHeight),
                          child: GestureDetector(
                            onTap: () {
                              ref
                                  .read(videoScreenActivityProvider.notifier)
                                  .notifyChanges(
                                    ActivityModel(
                                      petCurrentState:
                                          PetActivityEnum.memoryWall,
                                      previousPetState: PetActivityEnum.sleep,
                                    ),
                                  );
                            },
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                final double availableHeight =
                                    constraints.maxHeight;
                                final double availableWidth =
                                    constraints.maxWidth;
                                final double maxWidth = mediaWidth * 0.85;
                                final double maxHeight = availableHeight * 0.9;

                                // Calculate container dimensions based on current aspect ratio
                                double containerWidth;
                                double containerHeight;

                                if (_currentAspectRatio >= 1.0) {
                                  // Landscape or square
                                  containerWidth = maxWidth.clamp(
                                    0.0,
                                    availableWidth,
                                  );
                                  containerHeight =
                                      containerWidth / _currentAspectRatio;

                                  if (containerHeight > maxHeight) {
                                    containerHeight = maxHeight;
                                    containerWidth =
                                        containerHeight * _currentAspectRatio;
                                  }
                                } else {
                                  // Portrait
                                  containerHeight = maxHeight;
                                  containerWidth =
                                      containerHeight * _currentAspectRatio;

                                  if (containerWidth > maxWidth) {
                                    containerWidth = maxWidth.clamp(
                                      0.0,
                                      availableWidth,
                                    );
                                    containerHeight =
                                        containerWidth / _currentAspectRatio;
                                  }
                                }

                                final double bubbleBase =
                                    (containerWidth < containerHeight
                                    ? containerWidth
                                    : containerHeight);

                                return Center(
                                  child: Stack(
                                    clipBehavior: Clip.none,
                                    alignment: Alignment.center,
                                    children: [
                                      Positioned(
                                        bottom: -15,
                                        right: bubbleBase * 0.12,
                                        child: SizedBox(
                                          width: 45,
                                          height: 38,
                                          child: Image.asset(
                                            'assets/Icons/sleep-hook.png',
                                            fit: BoxFit.contain,
                                          ),
                                        ),
                                      ),
                                      AnimatedContainer(
                                        duration: const Duration(
                                          milliseconds: 600,
                                        ),
                                        curve: Curves.easeInOutCubic,
                                        height: containerHeight,
                                        width: containerWidth,
                                        child: ClipPath(
                                          clipper: DreamyCloudClipper(),
                                          child: Container(
                                            color: const Color(0xFFF5E1C0),
                                            child: AnimatedSwitcher(
                                              duration: const Duration(
                                                milliseconds: 800,
                                              ),
                                              switchInCurve: Curves.easeInOut,
                                              switchOutCurve: Curves.easeInOut,
                                              transitionBuilder:
                                                  (child, animation) {
                                                    return FadeTransition(
                                                      opacity: animation,
                                                      child: child,
                                                    );
                                                  },
                                              child: KeyedSubtree(
                                                key: ValueKey<int>(
                                                  _currentMemoryIndex,
                                                ),
                                                child: _buildSafeImage(
                                                  imagePathsToUse[_currentMemoryIndex %
                                                      imagePathsToUse.length],
                                                  fit: BoxFit.cover,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
                        );
                },
              ),

            if (_isInitialLoad && isPetSleeping)
              const Positioned(
                top: 40,
                left: 0,
                right: 0,
                child: Center(
                  child: CircularProgressIndicator(color: Colors.white),
                ),
              ),

            // Pet image with showcase
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: AppShowcase.commonShowcase(
                context: context,
                ref: ref,
                disableBarrierInteraction: true,
                showcaseKey: _petAreaKey,
                title: 'Click to Sleep Your Pet',
                description:
                    'Tap on your pet to help them fall asleep. This will open a fun sheep counting game!',
                targetBorderRadius: BorderRadius.circular(20),
                targetShapeBorder: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                child: GestureDetector(
                  onTap: () {
                    print('=====tap-1=====');
                    _handlePetTap();
                  },
                  child: MouseRegion(
                    cursor: (isPetSleeping || isPetIdle)
                        ? SystemMouseCursors.click
                        : SystemMouseCursors.basic,
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        alignment: Alignment.center,
                        child: Container(
                          decoration: BoxDecoration(
                            // border: Border.all(color: Colors.red, width: 3),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          clipBehavior: Clip.hardEdge,
                          child: SizedBox(
                            height: petAreaHeight - 12,
                            width: double.infinity,
                            child: _buildSafeImage(
                              videoController.currentState == stateIdle
                                  ? ref
                                        .read(videoControllerProvider.notifier)
                                        .randomTiredImage()
                                  : videoController.currentGifPath,
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class DreamyCloudClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final w = size.width;
    final h = size.height;

    // Cloud bubble parameters - creates visible bumpy cloud edges
    final double inset = (w < h ? w : h) * 0.06;
    final double bumpDepth = (w < h ? w : h) * 0.04;

    // Work area with inset so bumps are visible
    final double left = inset;
    final double top = inset;
    final double right = w - inset;
    final double bottom = h - inset;
    final double innerW = right - left;
    final double innerH = bottom - top;

    final path = Path();

    // Start at top-left after corner
    path.moveTo(left + innerW * 0.15, top);

    // Top edge - 3 bumps
    path.quadraticBezierTo(
      left + innerW * 0.25,
      top - bumpDepth,
      left + innerW * 0.35,
      top,
    );
    path.quadraticBezierTo(
      left + innerW * 0.5,
      top - bumpDepth * 1.2,
      left + innerW * 0.65,
      top,
    );
    path.quadraticBezierTo(
      left + innerW * 0.75,
      top - bumpDepth,
      left + innerW * 0.85,
      top,
    );

    // Top-right corner bump
    path.quadraticBezierTo(
      right + bumpDepth * 0.5,
      top - bumpDepth * 0.5,
      right,
      top + innerH * 0.15,
    );

    // Right edge - 2 bumps
    path.quadraticBezierTo(
      right + bumpDepth,
      top + innerH * 0.35,
      right,
      top + innerH * 0.5,
    );
    path.quadraticBezierTo(
      right + bumpDepth,
      top + innerH * 0.65,
      right,
      top + innerH * 0.85,
    );

    // Bottom-right corner bump
    path.quadraticBezierTo(
      right + bumpDepth * 0.5,
      bottom + bumpDepth * 0.5,
      left + innerW * 0.85,
      bottom,
    );

    // Bottom edge - 3 bumps
    path.quadraticBezierTo(
      left + innerW * 0.75,
      bottom + bumpDepth,
      left + innerW * 0.65,
      bottom,
    );
    path.quadraticBezierTo(
      left + innerW * 0.5,
      bottom + bumpDepth * 1.2,
      left + innerW * 0.35,
      bottom,
    );
    path.quadraticBezierTo(
      left + innerW * 0.25,
      bottom + bumpDepth,
      left + innerW * 0.15,
      bottom,
    );

    // Bottom-left corner bump
    path.quadraticBezierTo(
      left - bumpDepth * 0.5,
      bottom + bumpDepth * 0.5,
      left,
      top + innerH * 0.85,
    );

    // Left edge - 2 bumps
    path.quadraticBezierTo(
      left - bumpDepth,
      top + innerH * 0.65,
      left,
      top + innerH * 0.5,
    );
    path.quadraticBezierTo(
      left - bumpDepth,
      top + innerH * 0.35,
      left,
      top + innerH * 0.15,
    );

    // Top-left corner bump - close the path
    path.quadraticBezierTo(
      left - bumpDepth * 0.5,
      top - bumpDepth * 0.5,
      left + innerW * 0.15,
      top,
    );

    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
