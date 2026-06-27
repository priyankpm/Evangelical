enum ShowcaseStage {
  none,
  chatButton,
  chatScreen,
  reminderButton,
  scheduleScreen,
  eatButton,
  eatScreen,
  sleepButton,
  sleepScreen,
  sheepGame,
  memoryButton,
  memoryScreen,
  // micButton,
  petInteraction,
  completed,
}

class ShowcaseFlowState {
  final ShowcaseStage currentStage;
  final bool isShowcaseRunning;
  final String lastFlow;
  final bool chatButtonShown;
  final bool chatScreenShown;
  final bool reminderButtonShown;
  final bool scheduleScreenShown;
  final bool eatButtonShown;
  final bool eatScreenShown;
  final bool sleepButtonShown;
  final bool sleepScreenShown;
  final bool sheepGameShown;
  final bool memoryButtonShown;
  final bool memoryScreenShown;
  // final bool micButtonShown;
  final bool petInteractionShown;

  ShowcaseFlowState({
    this.currentStage = ShowcaseStage.none,
    this.isShowcaseRunning = false,
    this.lastFlow = '',
    this.chatButtonShown = false,
    this.chatScreenShown = false,
    this.reminderButtonShown = false,
    this.scheduleScreenShown = false,
    this.eatButtonShown = false,
    this.eatScreenShown = false,
    this.sleepButtonShown = false,
    this.sleepScreenShown = false,
    this.sheepGameShown = false,
    this.memoryButtonShown = false,
    this.memoryScreenShown = false,
    // this.micButtonShown = false,
    this.petInteractionShown = false,
  });

  ShowcaseFlowState copyWith({
    ShowcaseStage? currentStage,
    bool? isShowcaseRunning,
    String? lastFlow,
    bool? chatButtonShown,
    bool? chatScreenShown,
    bool? reminderButtonShown,
    bool? scheduleScreenShown,
    bool? eatButtonShown,
    bool? eatScreenShown,
    bool? sleepButtonShown,
    bool? sleepScreenShown,
    bool? sheepGameShown,
    bool? memoryButtonShown,
    bool? memoryScreenShown,
    // bool? micButtonShown,
    bool? petInteractionShown,
  }) {
    return ShowcaseFlowState(
      currentStage: currentStage ?? this.currentStage,
      isShowcaseRunning: isShowcaseRunning ?? this.isShowcaseRunning,
      lastFlow: lastFlow ?? this.lastFlow,
      chatButtonShown: chatButtonShown ?? this.chatButtonShown,
      chatScreenShown: chatScreenShown ?? this.chatScreenShown,
      reminderButtonShown: reminderButtonShown ?? this.reminderButtonShown,
      scheduleScreenShown: scheduleScreenShown ?? this.scheduleScreenShown,
      eatButtonShown: eatButtonShown ?? this.eatButtonShown,
      eatScreenShown: eatScreenShown ?? this.eatScreenShown,
      sleepButtonShown: sleepButtonShown ?? this.sleepButtonShown,
      sleepScreenShown: sleepScreenShown ?? this.sleepScreenShown,
      sheepGameShown: sheepGameShown ?? this.sheepGameShown,
      memoryButtonShown: memoryButtonShown ?? this.memoryButtonShown,
      memoryScreenShown: memoryScreenShown ?? this.memoryScreenShown,
      // micButtonShown: micButtonShown ?? this.micButtonShown,
      petInteractionShown: petInteractionShown ?? this.petInteractionShown,
    );
  }

  bool get _isShowcaseCompleted {
    return lastFlow == 'stage-7' || isCompleted;
  }
  bool get shouldShowChatButton {
    if (_isShowcaseCompleted) return false;
    return (lastFlow.isEmpty || lastFlow == 'flow-1' || lastFlow == 'stage-1') &&
        !chatButtonShown &&
        !isShowcaseRunning;
  }

  bool get shouldShowChatScreen {
    if (_isShowcaseCompleted) return false;
    return lastFlow == 'flow-1' && !chatScreenShown && !isShowcaseRunning;
  }

  bool get shouldShowReminderButton {
    if (_isShowcaseCompleted) return false;
    return lastFlow == 'stage-2' && !reminderButtonShown && !isShowcaseRunning;
  }

  bool get shouldShowScheduleScreen {
    if (_isShowcaseCompleted) return false;
    return lastFlow == 'stage-2' &&
        reminderButtonShown &&
        !scheduleScreenShown &&
        !isShowcaseRunning;
  }

  bool get shouldShowEatButton {
    if (_isShowcaseCompleted) return false;
    return lastFlow == 'stage-3' && !eatButtonShown && !isShowcaseRunning;
  }

  bool get shouldShowEatScreen {
    if (_isShowcaseCompleted) return false;
    return lastFlow == 'stage-3' &&
        eatButtonShown &&
        !eatScreenShown &&
        !isShowcaseRunning;
  }

  bool get shouldShowSleepButton {
    if (_isShowcaseCompleted) return false;
    return lastFlow == 'stage-4' && !sleepButtonShown && !isShowcaseRunning;
  }

  bool get shouldShowSleepScreen {
    if (_isShowcaseCompleted) return false;
    return lastFlow == 'stage-4' &&
        sleepButtonShown &&
        !sleepScreenShown &&
        !isShowcaseRunning;
  }

  bool get shouldShowSheepGame {
    if (_isShowcaseCompleted) return false;
    return lastFlow == 'stage-4' &&
        sleepScreenShown &&
        !sheepGameShown &&
        !isShowcaseRunning;
  }

  bool get shouldShowMemoryButton {
    if (_isShowcaseCompleted) return false;
    return lastFlow == 'stage-5' && !memoryButtonShown && !isShowcaseRunning;
  }

  bool get shouldShowMemoryScreen {
    if (_isShowcaseCompleted) return false;
    return lastFlow == 'stage-5' &&
        memoryButtonShown &&
        !memoryScreenShown &&
        !isShowcaseRunning;
  }

  // bool get shouldShowMicButton {
  //   if (_isShowcaseCompleted) return false;
  //   return lastFlow == 'stage-6' && !micButtonShown && !isShowcaseRunning;
  // }

  bool get shouldShowPetInteraction {
    if (_isShowcaseCompleted) return false;
    return lastFlow == 'stage-6' &&
        // micButtonShown &&
        !petInteractionShown &&
        !isShowcaseRunning;
  }

  bool get isCompleted {
    return lastFlow == 'stage-7' ||
        (chatButtonShown &&
            chatScreenShown &&
            reminderButtonShown &&
            scheduleScreenShown &&
            eatButtonShown &&
            eatScreenShown &&
            sleepButtonShown &&
            sleepScreenShown &&
            sheepGameShown &&
            memoryButtonShown &&
            memoryScreenShown &&
            // micButtonShown &&
            petInteractionShown);
  }
}