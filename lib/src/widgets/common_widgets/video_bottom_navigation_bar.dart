import 'dart:developer';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:showcaseview/showcaseview.dart';
import 'package:whiskers_flutter_app/src/enum/pet_activity_enum.dart';
import 'package:whiskers_flutter_app/src/provider.dart';
import 'package:whiskers_flutter_app/src/styles/resources.dart';
import 'package:whiskers_flutter_app/src/styles/utils/app_styles.dart';
import 'package:whiskers_flutter_app/src/viewmodel/showcase/showcase_viewmodel.dart';

import '../../models/video_bottom_bar_model.dart';

class VideoBottomNavigationBar extends ConsumerStatefulWidget {
  final List<VideoBottomBarModel> models;
  const VideoBottomNavigationBar({super.key, required this.models});

  @override
  VideoBottomNavigationBarState createState() =>
      VideoBottomNavigationBarState();
}

class VideoBottomNavigationBarState
    extends ConsumerState<VideoBottomNavigationBar> {
  String _lastCheckedFlow = '';
  PetActivityEnum? _lastActivity;

  @override
  void initState() {
    super.initState();
    _checkShowcases();
  }

  @override
  void didUpdateWidget(VideoBottomNavigationBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _checkShowcases();
  }

  // NEW: Monitor when we return to the video screen
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final currentActivity = ref
        .read(videoScreenActivityProvider)
        .petCurrentState;

    // If we just returned to uploadImage (main screen), reset the check
    if (_lastActivity != PetActivityEnum.uploadImage &&
        currentActivity == PetActivityEnum.uploadImage) {
      log("Returned to main screen - allowing showcase recheck");
      _lastCheckedFlow = ''; // Reset to allow recheck
    }

    _lastActivity = currentActivity;
  }

  Future<void> _checkShowcases() async {
    await Future.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;

    final showcaseManager = ref.read(showcaseFlowProvider.notifier);
    final showcaseState = ref.read(showcaseFlowProvider);

    // Only prevent duplicate if we're on the same flow AND showcase is not running
    if (showcaseState.lastFlow == _lastCheckedFlow &&
        !showcaseState.isShowcaseRunning) {
      return;
    }

    _lastCheckedFlow = showcaseState.lastFlow;

    log(
      "VideoBottomNavigationBar checking showcases - lastFlow: ${showcaseState.lastFlow}",
    );

    // Chat Button Showcase
    if (showcaseManager.shouldShowChatButtonShowcase()) {
      if (mounted) {
        showcaseManager.setShowcaseRunning(true);
        final chatModel = widget.models.firstWhere(
          (m) => m.petActivityEnum == PetActivityEnum.chat,
        );
        if (chatModel.showcaseKey != null) {
          log("Starting chat button showcase");
          ShowcaseView.get().startShowCase([chatModel.showcaseKey!]);
        }
      }
      return;
    }

    // Eat Button Showcase
    if (showcaseManager.shouldShowEatButtonShowcase()) {
      log(
        "Should show eat button showcase - lastFlow: ${showcaseState.lastFlow}",
      );
      if (mounted) {
        showcaseManager.setShowcaseRunning(true);
        final eatModel = widget.models.firstWhere(
          (m) => m.petActivityEnum == PetActivityEnum.eat,
          orElse: () => widget.models.first,
        );
        if (eatModel.showcaseKey != null) {
          log("Starting eat button showcase");
          ShowcaseView.get().startShowCase([eatModel.showcaseKey!]);
        }
      }
      return;
    }

    // Sleep Button Showcase - with 4 second delay after eat screen completion
    if (showcaseManager.shouldShowSleepButtonShowcase()) {
      log("Should show sleep button showcase - waiting 4 seconds");
      await Future.delayed(const Duration(seconds: 4));
      if (!mounted) return;

      showcaseManager.setShowcaseRunning(true);
      final sleepModel = widget.models.firstWhere(
        (m) => m.petActivityEnum == PetActivityEnum.sleep,
        orElse: () => widget.models.first,
      );
      if (sleepModel.showcaseKey != null) {
        log("Starting sleep button showcase");
        ShowcaseView.get().startShowCase([sleepModel.showcaseKey!]);
      }
      return;
    }

    // Memory Button Showcase - with 3 second delay after sheep game completion
    if (showcaseManager.shouldShowMemoryButtonShowcase()) {
      log("Should show memory button showcase - waiting 3 seconds");
      await Future.delayed(const Duration(seconds: 3));
      if (!mounted) return;

      showcaseManager.setShowcaseRunning(true);
      final memoryModel = widget.models.firstWhere(
        (m) => m.petActivityEnum == PetActivityEnum.memoryWall,
        orElse: () => widget.models.first,
      );
      if (memoryModel.showcaseKey != null) {
        log("Starting memory button showcase");
        ShowcaseView.get().startShowCase([memoryModel.showcaseKey!]);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final Resources resources = ref.read(resourceProvider);
    final PetActivityEnum currentPetActivityEnum =
        ref.watch(videoScreenActivityProvider).petCurrentState ??
        PetActivityEnum.none;

    // IMPORTANT: Watch showcase state to trigger rebuilds
    ref.watch(showcaseFlowProvider);

    return Container(
      color: resources.themes.appbarColor,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.only(left: 0),
          child: Container(
            height: 72,
            color: resources.themes.appbarColor,
            padding: const EdgeInsets.only(top: 15),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: List.generate(
                widget.models.length,
                (int index) => getActivityWidget(
                  context,
                  widget.models[index],
                  currentPetActivityEnum,
                  resources,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget getActivityWidget(
    BuildContext context,
    VideoBottomBarModel model,
    PetActivityEnum currentPetActivityEnum,
    Resources resources,
  ) {
    final showcaseState = ref.watch(showcaseFlowProvider);
    final showcaseManager = ref.read(showcaseFlowProvider.notifier);
    final bool isItemSelected = model.petActivityEnum == currentPetActivityEnum;

    Widget buttonWidget = GestureDetector(
      onTap: () async {
        // Handle chat button showcase completion
        if (model.showcaseKey != null &&
            showcaseState.isShowcaseRunning &&
            model.petActivityEnum == PetActivityEnum.chat) {
          try {
            log("Chat button tapped during showcase - completing");
            ShowcaseView.get().dismiss();
            await showcaseManager.completeChatButtonShowcase();
            log("Chat button showcase completed");
            await Future.delayed(const Duration(milliseconds: 150));
          } catch (e) {
            log("Error dismissing showcase: $e");
          }
        }

        // Handle eat button showcase completion
        if (model.showcaseKey != null &&
            showcaseState.isShowcaseRunning &&
            model.petActivityEnum == PetActivityEnum.eat) {
          try {
            log("Eat button tapped during showcase - completing");
            ShowcaseView.get().dismiss();
            await showcaseManager.completeEatButtonShowcase();
            log("Eat button showcase completed");
            await Future.delayed(const Duration(milliseconds: 150));
          } catch (e) {
            log("Error dismissing showcase: $e");
          }
        }

        // Handle sleep button showcase completion
        if (model.showcaseKey != null &&
            showcaseState.isShowcaseRunning &&
            model.petActivityEnum == PetActivityEnum.sleep) {
          try {
            log("Sleep button tapped during showcase - completing");
            ShowcaseView.get().dismiss();
            await showcaseManager.completeSleepButtonShowcase();
            log("Sleep button showcase completed");
            await Future.delayed(const Duration(milliseconds: 150));
          } catch (e) {
            log("Error dismissing showcase: $e");
          }
        }

        // Handle memory button showcase completion
        if (model.showcaseKey != null &&
            showcaseState.isShowcaseRunning &&
            model.petActivityEnum == PetActivityEnum.memoryWall) {
          try {
            log("Memory button tapped during showcase - completing");
            ShowcaseView.get().dismiss();
            await showcaseManager.completeMemoryButtonShowcase();
            log("Memory button showcase completed");
            await Future.delayed(const Duration(milliseconds: 150));
          } catch (e) {
            log("Error dismissing showcase: $e");
          }
        }

        if (mounted) {
          model.callback();
        }
      },
      child: SizedBox(
        height: 25,
        width: 25,
        child: SvgPicture.asset(
          model.path,
          colorFilter: ColorFilter.mode(
            isItemSelected
                ? resources.themes.bottomBarVideoColor
                : resources.themes.blackPure,
            BlendMode.srcIn,
          ),
        ),
      ),
    );

    // Chat button showcase
    if (model.showcaseKey != null &&
        model.petActivityEnum == PetActivityEnum.chat &&
        showcaseManager.shouldShowChatButtonShowcase()) {
      return commonShowcase(
        model: model,
        showcaseManager: showcaseManager,
        context: context,
        buttonWidget: buttonWidget,
        key: model.showcaseKey!,
        subtitle: 'Tap here to start a conversation with your pet!',
        title: 'Chat with Your Pet',
        onNext: () async {
          log("Chat button Next tapped - completing showcase");
          ShowcaseView.get().dismiss();
          await showcaseManager.completeChatButtonShowcase();
          ShowcaseView.get().next();
          await Future.delayed(const Duration(milliseconds: 150));
          if (mounted) {
            model.callback();
          }
        },
      );
    }

    // Eat button showcase
    if (model.showcaseKey != null &&
        model.petActivityEnum == PetActivityEnum.eat &&
        showcaseManager.shouldShowEatButtonShowcase()) {
      log("Rendering eat button showcase widget");

      return commonShowcase(
        model: model,
        showcaseManager: showcaseManager,
        context: context,
        buttonWidget: buttonWidget,
        key: model.showcaseKey!,
        subtitle:
            'Tap here to feed your pet! Let\'s give them something delicious to eat.',
        title: 'Feed Your Pet',
        onNext: () async {
          log("Eat button Next tapped - completing showcase");
          ShowcaseView.get().dismiss();
          await showcaseManager.completeEatButtonShowcase();
          ShowcaseView.get().next();
          await Future.delayed(const Duration(milliseconds: 150));
          if (mounted) {
            model.callback();
          }
        },
      );
    }

    // Sleep button showcase
    if (model.showcaseKey != null &&
        model.petActivityEnum == PetActivityEnum.sleep &&
        showcaseManager.shouldShowSleepButtonShowcase()) {
      log("Rendering sleep button showcase widget");

      return commonShowcase(
        model: model,
        showcaseManager: showcaseManager,
        context: context,
        buttonWidget: buttonWidget,
        key: model.showcaseKey!,
        subtitle: 'Tap here to help your pet sleep! Time for some rest.',
        title: 'Put Pet to Sleep',
        onNext: () async {
          log("Sleep button Next tapped - completing showcase");
          ShowcaseView.get().dismiss();
          await showcaseManager.completeSleepButtonShowcase();
          ShowcaseView.get().next();
          await Future.delayed(const Duration(milliseconds: 150));
          if (mounted) {
            model.callback();
          }
        },
      );
    }

    // Memory button showcase
    if (model.showcaseKey != null &&
        model.petActivityEnum == PetActivityEnum.memoryWall &&
        showcaseManager.shouldShowMemoryButtonShowcase()) {
      log("Rendering memory button showcase widget");
      return commonShowcase(
        model: model,
        showcaseManager: showcaseManager,
        context: context,
        buttonWidget: buttonWidget,
        key: model.showcaseKey!,
        subtitle: 'Tap here to view and add precious memories with your pet!',
        title: 'Memory Wall',
        onNext: () async {
          log("Memory button Next tapped - completing showcase");
          ShowcaseView.get().dismiss();
          await showcaseManager.completeMemoryButtonShowcase();
          ShowcaseView.get().next();
          await Future.delayed(const Duration(milliseconds: 150));
          if (mounted) {
            model.callback();
          }
        },
      );
    }

    return buttonWidget;
  }

  Widget commonShowcase({
    required VideoBottomBarModel model,
    required ShowcaseFlowNotifier showcaseManager,
    required BuildContext context,
    required Widget buttonWidget,
    required String title,
    required String subtitle,
    required GlobalKey<State<StatefulWidget>> key,
    VoidCallback? onNext,
  }) {
    return Showcase.withWidget(
      key: key,
      targetShapeBorder: const CircleBorder(),
      targetBorderRadius: const BorderRadius.all(Radius.circular(50)),
      overlayColor: CupertinoColors.black,
      overlayOpacity: 0.85,
      disableDefaultTargetGestures: true,
      disableMovingAnimation: true,
      disableBarrierInteraction: true,
      container: Container(
        margin: const EdgeInsets.symmetric(horizontal: 10),
        padding: const EdgeInsets.symmetric(horizontal: 12,vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFFFD288),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: AppTextStyle().commonTextStyle(
                    fontSize: 14,
                    appFontStyle: AppFontStyle.bold,
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    GestureDetector(
                      onTap: () {
                        ShowcaseView.get().dismiss();
                        showcaseManager.skipAllShowcases(context);
                      },
                      child: Text(
                        "Skip",
                        style: AppTextStyle().commonTextStyle(
                          fontSize: 14,
                          appFontStyle: AppFontStyle.bold,
                        ),
                      ),
                    ),
                    if (onNext != null) ...[
                      const SizedBox(width: 14),
                      GestureDetector(
                        onTap: onNext,
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.black),
                            borderRadius: BorderRadius.circular(5),
                            gradient: LinearGradient(
                              colors: [Color(0x80FFD288), Color(0x80B15600)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                          ),
                          child: Text(
                            "Next",
                            style: AppTextStyle().commonTextStyle(
                              fontSize: 13,
                              appFontStyle: AppFontStyle.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              subtitle,
              style: AppTextStyle().commonTextStyle(
                fontSize: 13,
                appFontStyle: AppFontStyle.medium,
              ),
            ),
          ],
        ),
      ),
      child: buttonWidget,
    );
  }
}
