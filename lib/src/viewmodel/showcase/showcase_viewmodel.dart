import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:whiskers_flutter_app/src/provider.dart';
import 'package:whiskers_flutter_app/src/services/SharedPreferencesService.dart';
import 'package:whiskers_flutter_app/src/viewmodel/showcase/showcase_state.dart';

class ShowcaseFlowNotifier extends StateNotifier<ShowcaseFlowState> {
  ShowcaseFlowNotifier(this.ref) : super(ShowcaseFlowState()) {
    _initialize();
  }

  final Ref ref;
  final SharedPreferencesService _prefsService = SharedPreferencesService();

  Future<void> _initialize() async {
    final lastFlow = await _prefsService.getLastOpenFlow() ?? '';
    ShowcaseStage initialStage = _determineInitialStage(lastFlow);
    if (lastFlow == 'stage-7') {
      state = state.copyWith(
        lastFlow: lastFlow,
        currentStage: initialStage,
        chatButtonShown: true,
        chatScreenShown: true,
        reminderButtonShown: true,
        scheduleScreenShown: true,
        eatButtonShown: true,
        eatScreenShown: true,
        sleepButtonShown: true,
        sleepScreenShown: true,
        sheepGameShown: true,
        memoryButtonShown: true,
        memoryScreenShown: true,
        // micButtonShown: true,
        petInteractionShown: true,
      );
      log("Initialized at stage-7 - all showcases marked as shown");
    } else {
      state = state.copyWith(lastFlow: lastFlow, currentStage: initialStage);
      log("Showcase initialized - lastFlow: $lastFlow, stage: $initialStage");
    }
  }

  ShowcaseStage _determineInitialStage(String lastFlow) {
    if (lastFlow.isEmpty || lastFlow == 'flow-1' || lastFlow == 'stage-1') {
      return ShowcaseStage.chatButton;
    } else if (lastFlow == 'stage-2') {
      return ShowcaseStage.reminderButton;
    } else if (lastFlow == 'stage-3') {
      return ShowcaseStage.eatButton;
    } else if (lastFlow == 'stage-4') {
      return ShowcaseStage.sleepButton;
    } else if (lastFlow == 'stage-5') {
      return ShowcaseStage.memoryButton;
    } else if (lastFlow == 'stage-6') {
      // return ShowcaseStage.micButton;
      return ShowcaseStage.petInteraction;
    } else if (lastFlow == 'stage-7') {
      return ShowcaseStage.completed;
    }
    return ShowcaseStage.none;
  }

  void setShowcaseRunning(bool isRunning) {
    log("Setting showcase running: $isRunning");
    state = state.copyWith(isShowcaseRunning: isRunning);
  }

  Future<void> completeChatButtonShowcase() async {
    if (!state.isShowcaseRunning) {
      log("Skipping chat button showcase completion - showcase not running");
      return;
    }

    if (!state.chatButtonShown) {
      log("Completing chat button showcase");
      state = state.copyWith(
        chatButtonShown: true,
        isShowcaseRunning: false,
        lastFlow: 'flow-1',
      );
      await _prefsService.setLastOpenFlow('flow-1');
    }
  }

  Future<void> completeChatScreenShowcase(BuildContext context) async {
    if (!state.isShowcaseRunning) {
      log("Skipping chat screen showcase completion - showcase not running");
      return;
    }

    if (!state.chatScreenShown) {
      log("Completing chat screen showcase");
      state = state.copyWith(chatScreenShown: true, isShowcaseRunning: false);

      await updateFlow('stage-2');
      await ref
          .read(personalityProvider.notifier)
          .updateStage(context, "stage-2");
    }
  }

  Future<void> completeReminderButtonShowcase() async {
    if (!state.isShowcaseRunning) {
      log(
        "Skipping reminder button showcase completion - showcase not running",
      );
      return;
    }

    if (!state.reminderButtonShown) {
      log("Completing reminder button showcase");
      state = state.copyWith(
        reminderButtonShown: true,
        isShowcaseRunning: false,
      );
    }
  }

  Future<void> completeScheduleScreenShowcase(context) async {
    if (!state.isShowcaseRunning) {
      log(
        "Skipping schedule screen showcase completion - showcase not running",
      );
      return;
    }

    if (!state.scheduleScreenShown) {
      log("Completing schedule screen showcase");
      state = state.copyWith(
        scheduleScreenShown: true,
        isShowcaseRunning: false,
      );
    }
  }

  Future<void> completeEatButtonShowcase() async {
    if (!state.isShowcaseRunning) {
      log("Skipping eat button showcase completion - showcase not running");
      return;
    }

    if (!state.eatButtonShown) {
      log("Completing eat button showcase");
      state = state.copyWith(eatButtonShown: true, isShowcaseRunning: false);
    }
  }

  Future<void> completeEatScreenShowcase(BuildContext context) async {
    if (!state.isShowcaseRunning) {
      log("Skipping eat screen showcase completion - showcase not running");
      return;
    }

    if (!state.eatScreenShown) {
      log("Completing eat screen showcase");
      state = state.copyWith(eatScreenShown: true, isShowcaseRunning: false);

      await updateFlow('stage-4');
      await ref
          .read(personalityProvider.notifier)
          .updateStage(context, "stage-4");
    }
  }

  Future<void> completeSleepButtonShowcase() async {
    if (!state.isShowcaseRunning) {
      log("Skipping sleep button showcase completion - showcase not running");
      return;
    }

    if (!state.sleepButtonShown) {
      log("Completing sleep button showcase");
      state = state.copyWith(sleepButtonShown: true, isShowcaseRunning: false);
    }
  }

  Future<void> completeSleepScreenShowcase(BuildContext context) async {
    if (!state.isShowcaseRunning) {
      log("Skipping sleep screen showcase completion - showcase not running");
      return;
    }

    if (!state.sleepScreenShown) {
      log("Completing sleep screen showcase");
      state = state.copyWith(sleepScreenShown: true, isShowcaseRunning: false);
    }
  }

  Future<void> completeSheepGameShowcase(BuildContext context) async {
    if (!state.isShowcaseRunning) {
      log("Skipping sheep game showcase completion - showcase not running");
      return;
    }

    if (!state.sheepGameShown) {
      log("Completing sheep game showcase");
      state = state.copyWith(sheepGameShown: true, isShowcaseRunning: false);

      await updateFlow('stage-5');
      await ref
          .read(personalityProvider.notifier)
          .updateStage(context, "stage-5");
    }
  }

  Future<void> completeMemoryButtonShowcase() async {
    if (!state.isShowcaseRunning) {
      log("Skipping memory button showcase completion - showcase not running");
      return;
    }

    if (!state.memoryButtonShown) {
      log("Completing memory button showcase");
      state = state.copyWith(memoryButtonShown: true, isShowcaseRunning: false);
    }
  }

  Future<void> completeMemoryScreenShowcase(BuildContext context) async {
    if (!state.isShowcaseRunning) {
      log("Skipping memory screen showcase completion - showcase not running");
      return;
    }

    if (!state.memoryScreenShown) {
      log("Completing memory screen showcase - navigating to home");
      state = state.copyWith(memoryScreenShown: true, isShowcaseRunning: false);

      await updateFlow('stage-6');
      await ref
          .read(personalityProvider.notifier)
          .updateStage(context, "stage-6");

      // ref.read(videoScreenActivityProvider.notifier).notifyChanges(
      //   ActivityModel(
      //     petCurrentState: PetActivityEnum.uploadImage,
      //     previousPetState: PetActivityEnum.none,
      //   ),
      // );
    }
  }

  // Future<void> completeMicButtonShowcase() async {
  //   if (!state.isShowcaseRunning) {
  //     log("Skipping mic button showcase completion - showcase not running");
  //     return;
  //   }

  //   if (!state.micButtonShown) {
  //     log("Completing mic button showcase");
  //     state = state.copyWith(micButtonShown: true, isShowcaseRunning: false);
  //   }
  // }

  Future<void> completePetInteractionShowcase(BuildContext context) async {
    if (!state.isShowcaseRunning) {
      log(
        "Skipping pet interaction showcase completion - showcase not running",
      );
      return;
    }

    if (!state.petInteractionShown) {
      log("Completing pet interaction showcase - FINAL STAGE");
      state = state.copyWith(
        petInteractionShown: true,
        isShowcaseRunning: false,
        chatButtonShown: true,
        chatScreenShown: true,
        reminderButtonShown: true,
        scheduleScreenShown: true,
        eatButtonShown: true,
        eatScreenShown: true,
        sleepButtonShown: true,
        sleepScreenShown: true,
        sheepGameShown: true,
        memoryButtonShown: true,
        memoryScreenShown: true,
        // micButtonShown: true,
      );

      await updateFlow('stage-7');
      await ref
          .read(personalityProvider.notifier)
          .updateStage(context, "stage-7");

      log("Showcase flow COMPLETED! All stages finished.");
    }
  }

  Future<void> updateFlow(String newFlow) async {
    log("Updating flow to: $newFlow");
    await _prefsService.setLastOpenFlow(newFlow);
    state = state.copyWith(lastFlow: newFlow);

    final newStage = _determineInitialStage(newFlow);
    if (newStage != state.currentStage) {
      state = state.copyWith(currentStage: newStage);
    }
  }

  bool shouldShowChatButtonShowcase() {
    final should = state.shouldShowChatButton && !state.chatButtonShown;
    return should;
  }

  bool shouldShowChatScreenShowcase() {
    final should = state.shouldShowChatScreen && !state.chatScreenShown;
    return should;
  }

  bool shouldShowReminderButtonShowcase() {
    final should = state.shouldShowReminderButton && !state.reminderButtonShown;
    return should;
  }

  bool shouldShowScheduleScreenShowcase() {
    final should = state.shouldShowScheduleScreen && !state.scheduleScreenShown;
    return should;
  }

  bool shouldShowEatButtonShowcase() {
    final should = state.shouldShowEatButton && !state.eatButtonShown;
    return should;
  }

  bool shouldShowEatScreenShowcase() {
    final should = state.shouldShowEatScreen && !state.eatScreenShown;
    return should;
  }

  bool shouldShowSleepButtonShowcase() {
    final should = state.shouldShowSleepButton && !state.sleepButtonShown;
    return should;
  }

  bool shouldShowSleepScreenShowcase() {
    final should = state.shouldShowSleepScreen && !state.sleepScreenShown;
    return should;
  }

  bool shouldShowSheepGameShowcase() {
    final should = state.shouldShowSheepGame && !state.sheepGameShown;
    return should;
  }

  bool shouldShowMemoryButtonShowcase() {
    final should = state.shouldShowMemoryButton && !state.memoryButtonShown;
    return should;
  }

  bool shouldShowMemoryScreenShowcase() {
    final should = state.shouldShowMemoryScreen && !state.memoryScreenShown;
    return should;
  }

  // bool shouldShowMicButtonShowcase() {
  //   final should = state.shouldShowMicButton && !state.micButtonShown;
  //   return should;
  // }

  bool shouldShowPetInteractionShowcase() {
    final should = state.shouldShowPetInteraction && !state.petInteractionShown;
    return should;
  }

  Future<void> skipAllShowcases(BuildContext context) async {
    state = state.copyWith(
      chatButtonShown: true,
      chatScreenShown: true,
      reminderButtonShown: true,
      scheduleScreenShown: true,
      eatButtonShown: true,
      eatScreenShown: true,
      sleepButtonShown: true,
      sleepScreenShown: true,
      sheepGameShown: true,
      memoryButtonShown: true,
      memoryScreenShown: true,
      // micButtonShown: true,
      petInteractionShown: true,
      isShowcaseRunning: false,
    );

    await updateFlow('stage-7');
    await ref
        .read(personalityProvider.notifier)
        .updateStage(context, "stage-7");

    log("Showcase flow SKIPPED -> moved directly to stage-7");
  }
}