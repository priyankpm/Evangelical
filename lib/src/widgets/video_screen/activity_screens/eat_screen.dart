import 'dart:async';
import 'dart:developer';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flick_video_player/flick_video_player.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:showcaseview/showcaseview.dart';
import 'package:visibility_detector/visibility_detector.dart';
import 'package:whiskers_flutter_app/src/models/activity_model.dart';
import 'package:whiskers_flutter_app/src/styles/utils/app_styles.dart';
import 'package:whiskers_flutter_app/src/util/app_image_helper.dart';
import 'package:whiskers_flutter_app/src/util/app_showcase.dart';

import '../../../common_utility/common_utility.dart';
import '../../../enum/pet_activity_enum.dart';
import '../../../models/food_state_model.dart';
import '../../../provider.dart'
    show
        foodViewModelProvider,
        sharedPreferencesServiceProvider,
        showcaseFlowProvider,
        videoScreenActivityProvider;
import '../../../provider/providers.dart';
import '../../../util/app_haptic_feedback.dart';
import '../../../viewmodel/video/gif_controller.dart';
import '../../common_widgets/custom_carousel.dart';
import '../animation_player/data_manager.dart';

final Map<int, String> _defaultImages = {
  0: livingRoomImage,
  1: bedRoom,
  2: kitchenImage,
};

class EatScreen extends ConsumerStatefulWidget {
  const EatScreen({
    required this.flickManager,
    required this.dataManager,
    required this.pauseOnTap,
    super.key,
  });

  final FlickManager flickManager;
  final AnimationPlayerDataManager dataManager;
  final bool pauseOnTap;

  @override
  ConsumerState<EatScreen> createState() => _EatScreenState();
}

class _EatScreenState extends ConsumerState<EatScreen>
    with SingleTickerProviderStateMixin {
  final ValueNotifier<DateTime?> lastFoodDropTimeNotifier =
      ValueNotifier<DateTime?>(null);
  final ValueNotifier<int?> selectedFoodIndexNotifier = ValueNotifier<int?>(
    null,
  );
  final ValueNotifier<bool> isEatingNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<double> eatingProgressNotifier = ValueNotifier<double>(
    0.0,
  );

  late AnimationController _scaleAnimationController;
  late Animation<double> _scaleAnimation;

  bool _isInitialized = false;
  Offset? _targetCenter;
  double _currentTargetScale = 1.0;

  final GlobalKey _dragAndFeedKey = GlobalKey();
  bool _showcaseShown = false;

  // bool _isEating = false;
  // DateTime? _lastFoodDropTime;

  @override
  void initState() {
    super.initState();
    _scaleAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );

    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _scaleAnimationController,
        curve: Curves.easeInOut,
      ),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _initializeScreen();
      _calculateTargetCenter();
      await _checkAndShowEatScreenShowcase();

      final sharedPreferencesService = ref.read(
        sharedPreferencesServiceProvider,
      );
      final token = await sharedPreferencesService.getAccessToken();
      print("TOKEN ::: $token");
    });
  }

  Future<void> _checkAndShowEatScreenShowcase() async {
    final showcaseManager = ref.read(showcaseFlowProvider.notifier);
    final foodStates = ref.read(foodViewModelProvider);

    if (showcaseManager.shouldShowEatScreenShowcase() &&
        foodStates.isNotEmpty &&
        !_showcaseShown) {
      final videoNotifier = ref.read(videoControllerProvider.notifier);
      videoNotifier.wakeUpFromSleep();
      selectedFoodIndexNotifier.value = 0;

      await Future.delayed(const Duration(milliseconds: 500));
      if (mounted) {
        _showcaseShown = true;
        showcaseManager.setShowcaseRunning(true);
        ShowcaseView.get().startShowCase([_dragAndFeedKey]);
      }
    }
  }

  void _calculateTargetCenter() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final RenderBox? box = context.findRenderObject() as RenderBox?;
      if (box != null) {
        final screenHeight = MediaQuery.of(context).size.height;
        final screenWidth = MediaQuery.of(context).size.width;
        final tableAreaHeight = _calculateTableAreaHeight(
          MediaQuery.of(context).size,
        );
        _targetCenter = Offset(
          screenWidth / 2,
          screenHeight - tableAreaHeight - 100,
        );
      }
    });
  }

  Future<void> _initializeScreen() async {
    if (!_isInitialized) {
      ref.read(videoControllerProvider.notifier).updateCurrentScreen('eat');
      await ref.read(foodViewModelProvider.notifier).init();
      _isInitialized = true;
    }
  }

  String _getKitchenImage() {
    final backgroundState = ref.read(useBackgroundImageProvider);

    if (backgroundState.isNotEmpty && backgroundState.imageExistsAt(2)) {
      final kitchenPath = backgroundState.getImageAt(2)!;
      if (!kitchenPath.startsWith('assets/')) {
        final file = File(kitchenPath);
        if (file.existsSync()) {
          return kitchenPath;
        }
      } else {
        return kitchenPath;
      }
    }
    return _defaultImages[2]!;
  }

  void _updateDragScale(Offset dragPosition) {
    if (_targetCenter == null) return;

    final distance = (dragPosition - _targetCenter!).distance;

    const maxDistance = 500.0;
    const minDistance = 50.0;
    const minScale = 0.3;
    const maxScale = 1.0;

    double targetScale;
    if (distance >= maxDistance) {
      targetScale = maxScale;
    } else if (distance <= minDistance) {
      targetScale = minScale;
    } else {
      final ratio = (maxDistance - distance) / (maxDistance - minDistance);
      targetScale = maxScale - (ratio * (maxScale - minScale));
    }

    targetScale = targetScale.clamp(minScale, maxScale);

    if ((targetScale - _currentTargetScale).abs() > 0.01) {
      _currentTargetScale = targetScale;

      final newTween = Tween<double>(
        begin: _scaleAnimation.value,
        end: targetScale,
      );

      _scaleAnimation = newTween.animate(
        CurvedAnimation(
          parent: _scaleAnimationController,
          curve: Curves.easeOut,
        ),
      );
      _scaleAnimationController.forward(from: 0.0);
    }
  }

  void _resetScale() {
    _currentTargetScale = 1.0;
    final newTween = Tween<double>(begin: _scaleAnimation.value, end: 1.0);
    _scaleAnimation = newTween.animate(
      CurvedAnimation(parent: _scaleAnimationController, curve: Curves.easeOut),
    );
    _scaleAnimationController.forward(from: 0.0);
  }

  Future<void> _handleFoodDrop(FoodStateModel droppedModel) async {
    if (droppedModel.isHidden || droppedModel.remainingPortions <= 0) return;
    final showcaseState = ref.read(showcaseFlowProvider);
    if (showcaseState.isShowcaseRunning && _showcaseShown) {
      try {
        log("Food dropped during showcase - completing");
        ShowcaseView.get().dismiss();
        await ref
            .read(showcaseFlowProvider.notifier)
            .completeEatScreenShowcase(context);
        log("Eat screen showcase completed");
        _showcaseShown = false;
        await Future.delayed(const Duration(milliseconds: 150));
      } catch (e) {
        log("Error dismissing showcase: $e");
      }
    }

    HapticFeedback.hapticFeedback();
    _resetScale();
    await ref
        .read(foodViewModelProvider.notifier)
        .consumePortion(droppedModel.foodIndex);
    final updatedState = ref
        .read(foodViewModelProvider.notifier)
        .getFoodStateByIndex(droppedModel.foodIndex);
    if (updatedState != null && updatedState.remainingPortions <= 0) {
      selectedFoodIndexNotifier.value = null;
    }
    final now = DateTime.now();
    lastFoodDropTimeNotifier.value = now;
    ref.read(videoControllerProvider.notifier).handleFoodDrop();
    isEatingNotifier.value = true;
  }

  /*  Future<void> _handleFoodDrop(FoodStateModel droppedModel) async {
    if (droppedModel.isHidden || droppedModel.remainingPortions <= 0) return;

    final showcaseState = ref.read(showcaseFlowProvider);
    if (showcaseState.isShowcaseRunning && _showcaseShown) {
      try {
        log("Food dropped during showcase - completing");
        ShowcaseView.get().dismiss();
        await ref
            .read(showcaseFlowProvider.notifier)
            .completeEatScreenShowcase(context);
        log("Eat screen showcase completed");
        _showcaseShown = false;
        await Future.delayed(const Duration(milliseconds: 150));
      } catch (e) {
        log("Error dismissing showcase: $e");
      }
    }

    _isEating = true;
    final currentDropTime = DateTime.now();
    _lastFoodDropTime = currentDropTime;

    HapticFeedback.hapticFeedback();
    _resetScale();

    await ref
        .read(foodViewModelProvider.notifier)
        .consumePortion(droppedModel.foodIndex);

    final updatedState = ref
        .read(foodViewModelProvider.notifier)
        .getFoodStateByIndex(droppedModel.foodIndex);
    if (updatedState != null && updatedState.remainingPortions <= 0) {
      selectedFoodIndexNotifier.value = null;
    }

    final now = DateTime.now();
    lastFoodDropTimeNotifier.value = now;
    ref.read(videoControllerProvider.notifier).handleFoodDrop();
    _eatingTimer?.cancel();

    try {
      final currentGifPath = ref.read(videoControllerProvider).currentGifPath;
      final durationMs = await _getGifDuration(currentGifPath);

      log("Eating animation duration: $durationMs ms");

      _eatingTimer = Timer(Duration(milliseconds: durationMs), () {
        if (mounted) {
          if (_lastFoodDropTime == currentDropTime) {
            if (lastFoodDropTimeNotifier.value != null &&
                DateTime.now().difference(lastFoodDropTimeNotifier.value!) >=
                    Duration(milliseconds: durationMs)) {
              ref
                  .read(videoControllerProvider.notifier)
                  .updatePetState(PetState.idle);
              _isEating = false;
              log('✅ Eating complete - pet returned to idle');
            }
          } else {
            log('⏭️ Skipping timer callback - newer food drop detected');
          }
        }
      });
    } catch (e) {
      log("Error getting GIF duration: $e");
      _eatingTimer = Timer(const Duration(seconds: 5), () {
        if (mounted) {
          if (_lastFoodDropTime == currentDropTime) {
            ref
                .read(videoControllerProvider.notifier)
                .updatePetState(PetState.idle);
            _isEating = false;
            log('✅ Eating complete (fallback) - pet returned to idle');
          } else {
            log('⏭️ Skipping fallback timer - newer food drop detected');
          }
        }
      });
    }
  }

  Future<int> _getGifDuration(String gifPath) async {
    return 5000;
  }*/

  @override
  Widget build(BuildContext context) {
    final videoController = ref.watch(videoControllerProvider);
    // Stop eating when video controller transitions away from eating state
    if (isEatingNotifier.value && videoController.currentState != stateEating) {
      isEatingNotifier.value = false;
    }
    final foodStates = ref.watch(foodViewModelProvider);
    final screenSize = MediaQuery.of(context).size;
    final tableAreaHeight = _calculateTableAreaHeight(screenSize);
    final isTablet = MediaQuery.of(context).size.shortestSide >= 600;

    return VisibilityDetector(
      key: ObjectKey(widget.flickManager),
      onVisibilityChanged: (visibility) {
        if (visibility.visibleFraction == 0) {
          widget.flickManager.flickControlManager!.autoPause();
        } else if (visibility.visibleFraction == 1) {
          widget.flickManager.flickControlManager!.autoResume();
        }
      },
      child: Stack(
        children: [
          Positioned.fill(
            child: _getKitchenImage().startsWith('assets/')
                ? Image.asset(_getKitchenImage(), fit: BoxFit.cover)
                : Image.file(File(_getKitchenImage()), fit: BoxFit.cover),
          ),

          Positioned.fill(
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 0.0, sigmaY: 0.0),
              child: Container(color: Colors.transparent),
            ),
          ),
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: ValueListenableBuilder<int?>(
              valueListenable: selectedFoodIndexNotifier,
              builder: (context, selectedIndex, _) {
                final bool hasSelectedFood =
                    selectedIndex != null &&
                    selectedIndex < foodStates.length &&
                    !foodStates[selectedIndex].isHidden &&
                    foodStates[selectedIndex].remainingPortions > 0;

                return ValueListenableBuilder<bool>(
                  valueListenable: isEatingNotifier,
                  builder: (context, isEating, _) {
                    final bool shouldShowFood =
                        hasSelectedFood ||
                        (isEating &&
                            selectedIndex != null &&
                            selectedIndex < foodStates.length &&
                            !foodStates[selectedIndex].isHidden);

                    return AppShowcase.commonShowcase(
                      context: context,
                      ref: ref,
                      showcaseKey: _dragAndFeedKey,
                      title: 'Select, Drag & Feed',
                      description:
                          'Tap a food, drag it to pet’s mouth, and drop to feed. Watch them enjoy it!',
                      targetShapeBorder: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      targetBorderRadius: BorderRadius.circular(20),
                      disableBarrierInteraction: true,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (videoController.currentState != stateSleeping)
                            DragTarget<FoodStateModel>(
                              onWillAcceptWithDetails: (details) {
                                if (videoController.currentState ==
                                    stateEating) {
                                  return false;
                                }
                                return !details.data.isHidden &&
                                    details.data.remainingPortions > 0;
                              },
                              onMove: (details) {
                                // Start eating immediately when food enters the area
                                if (videoController.currentState !=
                                    stateEating) {
                                  ref
                                      .read(videoControllerProvider.notifier)
                                      .handleFoodDrop();
                                }
                              },
                              onLeave: (foodState) {
                                _resetScale();
                              },
                              onAcceptWithDetails: (details) {
                                _handleFoodDrop(details.data);
                              },
                              builder: (context, candidateData, rejectedData) {
                                final availableHeight =
                                    screenSize.height - tableAreaHeight;

                                return IntrinsicHeight(
                                  child: Container(
                                    constraints: BoxConstraints(
                                      maxHeight: availableHeight,
                                      maxWidth: screenSize.width,
                                    ),
                                    child: isTablet
                                        ? SizedBox(
                                            height:
                                                MediaQuery.of(
                                                  context,
                                                ).size.height *
                                                0.45,
                                            child: Center(
                                              child: AnimatedSwitcher(
                                                duration: const Duration(
                                                  milliseconds: 150,
                                                ),
                                                switchInCurve: Curves.easeIn,
                                                switchOutCurve: Curves.easeOut,
                                                transitionBuilder:
                                                    (
                                                      Widget child,
                                                      Animation<double>
                                                      animation,
                                                    ) {
                                                      return FadeTransition(
                                                        opacity: animation,
                                                        child: child,
                                                      );
                                                    },
                                                child: KeyedSubtree(
                                                  key: ValueKey(
                                                    'eat_pet_${videoController.currentGifPath}_${videoController.currentState}',
                                                  ),
                                                  child:
                                                      AppImageHelper.buildImage(
                                                        videoController
                                                            .currentGifPath,
                                                        boxFit: BoxFit.contain,
                                                      ),
                                                ),
                                              ),
                                            ),
                                          )
                                        : SizedBox(
                                            height:
                                                MediaQuery.of(
                                                  context,
                                                ).size.height *
                                                0.4,
                                            child: Center(
                                              child: AnimatedSwitcher(
                                                duration: const Duration(
                                                  milliseconds: 150,
                                                ),
                                                switchInCurve: Curves.easeIn,
                                                switchOutCurve: Curves.easeOut,
                                                transitionBuilder:
                                                    (
                                                      Widget child,
                                                      Animation<double>
                                                      animation,
                                                    ) {
                                                      return FadeTransition(
                                                        opacity: animation,
                                                        child: child,
                                                      );
                                                    },
                                                child: KeyedSubtree(
                                                  key: ValueKey(
                                                    'eat_pet_${videoController.currentGifPath}_${videoController.currentState}',
                                                  ),
                                                  child:
                                                      AppImageHelper.buildImage(
                                                        videoController
                                                            .currentGifPath,
                                                        boxFit: BoxFit.contain,
                                                      ),
                                                ),
                                              ),
                                            ),
                                          ),
                                  ),
                                );
                              },
                            ),

                          SizedBox(
                            height: tableAreaHeight,
                            child: Stack(
                              clipBehavior: Clip.none,
                              alignment: Alignment.center,
                              children: [
                                Positioned.fill(
                                  child: Image.asset(
                                    tableJpgPhoto,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) {
                                      return Container(
                                        color: Colors.brown[300],
                                      );
                                    },
                                  ),
                                ),
                                Positioned(
                                  bottom:
                                      MediaQuery.of(context).size.height *
                                      0.008,
                                  left: 0,
                                  right: 0,
                                  child: _buildFoodCarousel(foodStates),
                                ),

                                if (shouldShowFood)
                                  Positioned(
                                    bottom:
                                        MediaQuery.of(context).size.height *
                                        0.165,
                                    child: _buildFoodItemBig(
                                      foodStates[selectedIndex],
                                      showProgress: isEating,
                                    ),
                                  ),
                                if (videoController.currentState ==
                                    stateSleeping)
                                  Positioned(
                                    bottom:
                                        MediaQuery.of(context).size.height *
                                        0.185,
                                    child: IntrinsicWidth(
                                      child: GestureDetector(
                                        onTap: () {
                                          ref
                                              .read(
                                                videoScreenActivityProvider
                                                    .notifier,
                                              )
                                              .notifyChanges(
                                                ActivityModel(
                                                  petCurrentState:
                                                      PetActivityEnum.sleep,
                                                  previousPetState:
                                                      PetActivityEnum.eat,
                                                ),
                                              );
                                        },
                                        child: Container(
                                          margin: EdgeInsets.symmetric(
                                            vertical: 20,
                                          ),
                                          padding: EdgeInsets.symmetric(
                                            vertical: 10,
                                            horizontal: 15,
                                          ),
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              colors: [
                                                Color(0XFFE1C9A7),
                                                Color(0xFFC8A07A),
                                              ],
                                              begin: Alignment.topLeft,
                                              end: Alignment.bottomRight,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              20,
                                            ),
                                          ),
                                          child: Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.center,
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Text(
                                                'Wake up the pet to eat.',
                                                style: AppTextStyle()
                                                    .commonTextStyle(
                                                      textColor: Colors.black,
                                                      fontSize: 16,
                                                    ),
                                              ),
                                              Icon(Icons.navigate_next),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  double _calculateScaleFactor(Size size) {
    const baseWidth = 390.0;
    const baseHeight = 844.0;
    final widthScale = size.width / baseWidth;
    final heightScale = size.height / baseHeight;
    final scale = widthScale < heightScale ? widthScale : heightScale;
    return scale.clamp(0.7, 1.2);
  }

  double _calculateTableAreaHeight(Size size) {
    const baseTableHeight = 230.0;
    final scale = _calculateScaleFactor(size);
    final scaled = baseTableHeight * scale;
    final minHeight = size.height * 0.20;
    final maxHeight = size.height * 0.34;
    return scaled.clamp(minHeight, maxHeight);
  }

  Widget _buildFoodCarousel(List<FoodStateModel> foodStates) {
    final visibleFoodStates = foodStates
        .where((state) => !state.isHidden && state.remainingPortions > 0)
        .toList();

    if (visibleFoodStates.isEmpty) {
      return Center(
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.black54,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Text(
            'All food consumed! Come back tomorrow',
            style: TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      );
    }

    return CustomCarousel<FoodStateModel>(
      items: visibleFoodStates,
      height: 90,
      isHorizontal: true,
      itemBuilder: (context, foodState, index) {
        final originalIndex = foodStates.indexOf(foodState);

        return GestureDetector(
          onTap: () {
            final videoController = ref.watch(videoControllerProvider);

            if (videoController.currentState != stateSleeping) {
              if (!foodState.isHidden && foodState.remainingPortions > 0) {
                selectedFoodIndexNotifier.value = originalIndex;
              }
            } else {
              if (!mounted) return;

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    "Your pet is sleeping. Please awake your pet first!",
                  ),
                  backgroundColor: Colors.orange,
                  duration: const Duration(seconds: 3),
                ),
              );
            }
          },
          child: Stack(
            alignment: Alignment.center,
            children: [
              Image.asset(
                foodState.imagePath,
                fit: BoxFit.contain,
                width: MediaQuery.of(context).size.height * 0.095,
                height: MediaQuery.of(context).size.height * 0.095,
              ),
              Positioned(
                top: 5,
                right: 5,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${foodState.remainingPortions}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFoodItemBig(
    FoodStateModel foodState, {
    bool showProgress = false,
  }) {
    return Draggable<FoodStateModel>(
      maxSimultaneousDrags: showProgress ? 0 : 1,
      data: foodState,
      onDragUpdate: (details) {
        _updateDragScale(details.globalPosition);
      },
      onDragEnd: (details) {
        _resetScale();
      },
      onDraggableCanceled: (velocity, offset) {
        _resetScale();
      },
      feedback: AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: Material(
              color: Colors.transparent,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: MediaQuery.of(context).size.height * 0.16,
                    height: MediaQuery.of(context).size.height * 0.16,
                    child: Image.asset(
                      foodState.imagePath,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          color: Colors.grey[300],
                          child: const Icon(Icons.food_bank),
                        );
                      },
                    ),
                  ),
                  if (foodState.remainingPortions > 0)
                    Positioned(
                      top: 10,
                      right: 10,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${foodState.remainingPortions} ${foodState.remainingPortions == 1 ? 'bite' : 'bites'} left',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
      childWhenDragging: Opacity(
        opacity: 0.3,
        child: Container(
          width: MediaQuery.of(context).size.height * 0.16,
          height: MediaQuery.of(context).size.height * 0.16,
          color: Colors.transparent,
          child: Image.asset(
            foodState.imagePath,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              return Container(
                color: Colors.grey[300],
                child: const Icon(Icons.food_bank, size: 80),
              );
            },
          ),
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: MediaQuery.of(context).size.height * 0.16,
            height: MediaQuery.of(context).size.height * 0.16,
            color: Colors.transparent,
            child: showProgress
                ? ColorFiltered(
                    colorFilter: const ColorFilter.matrix([
                      0.299,
                      0.587,
                      0.114,
                      0,
                      0,
                      0.299,
                      0.587,
                      0.114,
                      0,
                      0,
                      0.299,
                      0.587,
                      0.114,
                      0,
                      0,
                      0,
                      0,
                      0,
                      1,
                      0,
                    ]),
                    child: Image.asset(
                      foodState.imagePath,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          color: Colors.grey[300],
                          child: const Icon(Icons.food_bank, size: 80),
                        );
                      },
                    ),
                  )
                : Image.asset(
                    foodState.imagePath,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        color: Colors.grey[300],
                        child: const Icon(Icons.food_bank, size: 80),
                      );
                    },
                  ),
          ),
          if (showProgress)
            Positioned(
              top: 6,
              left: 0,
              right: 0,
              child: Center(
                child: ValueListenableBuilder<double>(
                  valueListenable: eatingProgressNotifier,
                  builder: (context, progress, _) {
                    return SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        value: progress,
                        strokeWidth: 3,
                        backgroundColor: Colors.transparent,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          ui.Color.fromARGB(255, 0, 81, 255),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          if (foodState.remainingPortions < (foodState.foodIndex > 2 ? 80 : 3))
            Positioned(
              bottom: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.black87,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.restaurant, color: Colors.white, size: 16),
                    const SizedBox(width: 4),
                    Text(
                      '${foodState.remainingPortions} ${foodState.remainingPortions == 1 ? 'bite' : 'bites'} left',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _scaleAnimationController.dispose();
    lastFoodDropTimeNotifier.dispose();
    selectedFoodIndexNotifier.dispose();
    isEatingNotifier.dispose();
    eatingProgressNotifier.dispose();
    super.dispose();
  }
}
