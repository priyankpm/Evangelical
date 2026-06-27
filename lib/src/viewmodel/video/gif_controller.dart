import 'dart:async';
import 'dart:developer';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:whiskers_flutter_app/src/viewmodel/data_sync/media_storage.dart';

import '../../services/ActionTrackingService.dart';

// Enhanced Pet states handled dynamically via Strings
// Standard keys for core states
const String stateIdle = 'neutral-to-neutral';
const String stateEating = 'chewing-to-chewing';
const String stateSleeping = 'sleeping-to-sleeping';
const String stateHappy = 'happy-to-happy';
const String statePetting = 'petting-to-petting';
const String stateTired = 'tired-to-tired';
const String stateSad = 'sad-to-sad';
const String stateWindow = 'window-to-window';

// Video controller state
class VideoControllerState {
  final String currentState;
  final String previousState;
  final bool isPlaying;
  final String currentGifPath;
  final Map<String, DateTime> stateHistory;
  final Map<String, int> visitCount;
  final String currentScreen;
  final Map<String, String> dynamicMediaPaths;

  const VideoControllerState({
    required this.currentState,
    required this.previousState,
    required this.isPlaying,
    required this.currentGifPath,
    required this.stateHistory,
    required this.visitCount,
    required this.currentScreen,
    this.dynamicMediaPaths = const {},
  });

  VideoControllerState copyWith({
    String? currentState,
    String? previousState,
    bool? isPlaying,
    String? currentGifPath,
    Map<String, DateTime>? stateHistory,
    Map<String, int>? visitCount,
    String? currentScreen,
    Map<String, String>? dynamicMediaPaths,
  }) {
    return VideoControllerState(
      currentState: currentState ?? this.currentState,
      previousState: previousState ?? this.previousState,
      isPlaying: isPlaying ?? this.isPlaying,
      currentGifPath: currentGifPath ?? this.currentGifPath,
      stateHistory: stateHistory ?? this.stateHistory,
      visitCount: visitCount ?? this.visitCount,
      currentScreen: currentScreen ?? this.currentScreen,
      dynamicMediaPaths: dynamicMediaPaths ?? this.dynamicMediaPaths,
    );
  }
}

class VideoController extends StateNotifier<VideoControllerState> {
  Timer? _stateTimer;
  Timer? _eatingTimer;
  Timer? _neutralRotationTimer;
  DateTime? _lastFoodDropTime;
  final ActionTrackingService _actionTrackingService;
  bool _mounted = true;

  VideoController(this._actionTrackingService)
    : super(
        VideoControllerState(
          currentState: stateIdle,
          previousState: stateIdle,
          isPlaying: false,
          currentGifPath: "",
          stateHistory: {},
          visitCount: {},
          currentScreen: 'home',
          dynamicMediaPaths: {},
        ),
      ) {
    log('🎮 VideoController initialized');
    _initializeHistory();
    _loadSleepState();
    _initializeController();
    _startNeutralRotationTimer();
  }

  void _startNeutralRotationTimer() {
    _neutralRotationTimer?.cancel();
    _neutralRotationTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!_mounted) return;
      if (state.currentState == stateIdle) {
        log('🔄 Rotating to a random neutral GIF');
        _updateInitialGifPath();
      }
    });
  }

  Future<void> _initializeController() async {
    await _loadDynamicMedia();
    await getAllPortraitImage();
    _updateInitialGifPath();
  }

  void _initializeHistory() {
    final now = DateTime.now();
    final initialHistory = <String, DateTime>{};
    final initialCount = <String, int>{};

    // Initialize with standard states or leave empty as it's dynamic
    initialHistory[stateIdle] = now.subtract(const Duration(days: 1));
    initialCount[stateIdle] = 0;

    if (!_mounted) return;
    state = VideoControllerState(
      currentState: state.currentState,
      previousState: state.previousState,
      isPlaying: state.isPlaying,
      currentGifPath: state.currentGifPath,
      stateHistory: initialHistory,
      visitCount: initialCount,
      currentScreen: state.currentScreen,
      dynamicMediaPaths: state.dynamicMediaPaths,
    );

    log('📊 State history initialized');
  }

  Future<void> _loadSleepState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final sleepCompleted = prefs.getBool('sleep_completed') ?? false;
      final syncState = await MediaStorage.getSyncState();
      final wakeupTimeString = syncState.wakeupTime;
      final scheduledWakeTime = _parseWakeupTimestamp(wakeupTimeString);
      if (wakeupTimeString != null && wakeupTimeString.isNotEmpty) {
        log(
          '⏰ Wake-up time from sync: $wakeupTimeString → ${scheduledWakeTime?.toLocal()}',
        );
      }

      if (sleepCompleted) {
        final lastSleepTime = prefs.getInt('last_sleep_time') ?? 0;
        final lastSleep = DateTime.fromMillisecondsSinceEpoch(lastSleepTime);
        final now = DateTime.now();

        final shouldWakeFromSchedule =
            scheduledWakeTime != null &&
            scheduledWakeTime.isBefore(now) &&
            lastSleep.isBefore(scheduledWakeTime);

        if (!_mounted) return;
        if (shouldWakeFromSchedule) {
          log('☀️ Scheduled wake time passed - updating pet to idle state');
          state = state.copyWith(
            currentState: stateIdle,
            currentGifPath: _getRandomGifPathForState(stateIdle),
          );
        } else if (now.difference(lastSleep).inMinutes < 30) {
          log('💤 Restoring sleep state from storage');
          state = state.copyWith(
            currentState: stateSleeping,
            currentGifPath: _getRandomGifPathForState(stateSleeping),
          );
        } else {
          await _clearSleepCompletion();
          if (!_mounted) return;
          state = state.copyWith(
            currentState: stateIdle,
            currentGifPath: _getRandomGifPathForState(stateIdle),
          );
        }
      }
    } catch (e) {
      log('❌ Error loading sleep state: $e');
    }
  }

  Future<void> _loadDynamicMedia() async {
    try {
      final mediaMap = await MediaStorage.getMediaByActions();
      final pathMap = <String, String>{};

      for (var entry in mediaMap.entries) {
        if (entry.value.isDownloaded &&
            entry.value.downloadedAssetPath.isNotEmpty) {
          pathMap[entry.key] = entry.value.downloadedAssetPath;
        }
      }

      final portraits = await MediaStorage.getMediaByType('portrait');
      for (var portrait in portraits) {
        if (portrait.isDownloaded && portrait.downloadedAssetPath.isNotEmpty) {
          pathMap['portrait'] = portrait.downloadedAssetPath;
        }
      }

      if (!_mounted) return;
      state = state.copyWith(dynamicMediaPaths: pathMap);
      log('✅ Loaded ${pathMap.length} dynamic media files');
    } catch (e) {
      log('❌ Error loading dynamic media: $e');
    }
  }

  void _updateInitialGifPath() {
    if (!_mounted) return;
    state = state.copyWith(
      currentGifPath: _getRandomGifPathForState(state.currentState),
    );
  }

  String _getRandomGifPathForState(String petState) {
    return _getCachedRandomImageForState(petState);
  }

  String _getCachedRandomImageForState(String target) {
    if (!_mounted) return "";
    final dynamicPaths = state.dynamicMediaPaths;
    // final currentAction = state.currentState;

    // if (target == currentAction && state.currentGifPath.isNotEmpty) {
    debugPrint(
      'Same state detected, returning current GIF path: ${state.currentGifPath} ::: ${state.currentState}',
    );
    //   return state.currentGifPath;
    // }

    final filteredKeys = dynamicPaths.keys
        .where((key) => key.contains(target))
        .toList();

    if (filteredKeys.isEmpty) {
      final neutralPath = dynamicPaths[stateIdle];
      return neutralPath ?? "";
    }

    final random = math.Random();
    final randomIndex = random.nextInt(filteredKeys.length);
    debugPrint('randomIndex=====$target=====>>>>>$randomIndex');
    final imageKey = filteredKeys[randomIndex];
    final path = dynamicPaths[imageKey] ?? "";
    return path.isNotEmpty ? path : "";
  }

  String randomNaturalImage() => _getCachedRandomImageForState(stateIdle);

  String randomHappyImage() => _getCachedRandomImageForState(stateHappy);

  String randomEatingImage() => _getCachedRandomImageForState(stateIdle);

  String randomSleepingImage() => _getCachedRandomImageForState(stateSleeping);

  String randomPettingImage() => _getCachedRandomImageForState(statePetting);

  String randomWindowImage() => _getCachedRandomImageForState(stateWindow);

  String randomSadImage() => _getCachedRandomImageForState(stateSad);

  String randomTiredImage() => _getCachedRandomImageForState(stateTired);

  String portraitImage() {
    if (!_mounted) return "";
    final dynamicPaths = state.dynamicMediaPaths;
    final portraitPath = dynamicPaths['portrait'];
    if (portraitPath != null && portraitPath.isNotEmpty) {
      return portraitPath;
    }
    return randomNaturalImage();
  }

  String randomImage() {
    if (!_mounted) return "";
    String? cachedRandomImagePath;
    if (portraitPaths.isEmpty) {
      cachedRandomImagePath = portraitImage();
      return cachedRandomImagePath;
    }
    final random = math.Random();
    final randomIndex = random.nextInt(portraitPaths.length);
    String imagePath = portraitPaths[randomIndex];
    cachedRandomImagePath = imagePath;

    return cachedRandomImagePath;
  }

  String randomRewardBg() {
    List<String> imageList = [
      "assets/backgrounds/rewards.png",
      "assets/backgrounds/rewards2.png",
      "assets/backgrounds/rewards3.png",
      "assets/backgrounds/rewards4.png",
      "assets/backgrounds/rewards5.png",
      "assets/backgrounds/rewards6.png",
    ];
    final random = math.Random();
    final randomIndex = random.nextInt(imageList.length);
    String imagePath = imageList[randomIndex];
    return imagePath;
  }

  String _getActionNameForState(String state) {
    if (state == stateIdle) return 'wake-up';
    if (state == stateEating) return 'eat';
    if (state == stateSleeping) return 'sleep';
    if (state == statePetting) return 'pet';
    if (state == stateWindow) return 'window';
    if (state == stateTired) return 'tired';
    return 'chat'; // Default to chat for other states
  }

  List<String> portraitPaths = [];

  Future<void> getAllPortraitImage() async {
    if (!_mounted) return;
    final allMedia = await MediaStorage.getAllMedia();
    if (!_mounted) return;
    portraitPaths = allMedia
        .where(
          (media) =>
              media.action.contains('portrait') &&
              media.isDownloaded &&
              media.downloadedAssetPath.isNotEmpty,
        )
        .map((media) => media.downloadedAssetPath)
        .toList();

    if (portraitPaths.isEmpty && _mounted) {
      final portrait = portraitImage();
      if (portrait.isNotEmpty) {
        portraitPaths.add(portrait);
      }
    }
  }

  Future<void> _trackAction(String newState) async {
    if (!_mounted) return;
    try {
      final actionName = _getActionNameForState(newState);

      String petId = await MediaStorage.getPetId() ?? "";
      if (!_mounted) return;

      if (petId.isNotEmpty) {
        log('📡 Tracking action: $actionName for pet: $petId');
        log('📡 Internal state: $newState → API action: $actionName');

        await _actionTrackingService.trackPetAction(
          petId: petId,
          action: actionName,
          actionTime: DateTime.now(),
          additionalData: {
            'previous_state': _getActionNameForState(state.previousState),
            'screen': _mounted ? state.currentScreen : 'unknown',
            'state_duration': _calculateStateDuration(),
            'internal_state': newState.toString(),
            // Keep internal state for debugging
          },
        );
        if (!_mounted) return;

        print('✅ Action tracked successfully: $actionName');
      }
    } catch (e) {
      log('❌ Failed to track action: $e');
    }
  }

  int _calculateStateDuration() {
    if (!_mounted) return 0;
    final previousStateTime = state.stateHistory[state.previousState];
    if (previousStateTime != null) {
      return DateTime.now().difference(previousStateTime).inSeconds;
    }
    return 0;
  }

  Future<void> updatePetState(
    String newState, {
    bool immediate = true,
    bool trackAction = true,
  }) async {
    if (!_mounted) return;
    // if (_stateTimer != null) {
    //   if (_stateTimer!.isActive) {
    //     return;
    //   }
    // }

    if (state.currentState == newState) {
      return;
    }

    _stateTimer?.cancel();

    print("newState :::::::>>>>>> $newState");

    final updatedHistory = Map<String, DateTime>.from(state.stateHistory);
    final updatedCount = Map<String, int>.from(state.visitCount);

    updatedHistory[newState] = DateTime.now();
    updatedCount[newState] = (updatedCount[newState] ?? 0) + 1;

    state = state.copyWith(
      previousState: state.currentState,
      currentState: newState,
      currentGifPath: _getRandomGifPathForState(newState),
      isPlaying: true,
      stateHistory: updatedHistory,
      visitCount: updatedCount,
    );

    if (trackAction) {
      _trackAction(newState);
    }

    if (newState == stateEating) {
      log('🍽️ Eating state managed by dedicated eating timer');
      return;
    }
    if (newState != stateSleeping && newState != stateEating) {
      try {
        final gifPath = _getRandomGifPathForState(newState);
        final durationMs = await _getGifDuration(gifPath);
        if (!_mounted) return;
        log("durationMs: $durationMs");

        _stateTimer = Timer(Duration(milliseconds: durationMs), () {
          if (_mounted) _returnToIdle();
        });
      } catch (e) {
        log("Error getting GIF duration: $e");
        if (!_mounted) return;
        _stateTimer = Timer(const Duration(seconds: 5), () {
          if (_mounted) _returnToIdle();
        });
      }
    } else {
      log('⏰ No auto-return for $newState state');
    }
  }

  /// Get GIF duration using Flutter's built-in image codec
  Future<int> _getGifDuration(String gifPath) async {
    return 5000;
  }

  void _returnToIdle() {
    if (!_mounted) return;
    if (state.currentState != stateSleeping &&
        state.currentState != stateEating) {
      log('🔄 Auto-returning to idle state (wake-up)');
      state = state.copyWith(
        currentState: stateIdle,
        currentGifPath: _getRandomGifPathForState(stateIdle),
        isPlaying: false,
      );
      log('✅ Returned to idle state (wake-up)');
    } else {
      log('⏹️ Cannot return to idle - pet is ${state.currentState}');
    }
  }

  void updateCurrentScreen(String screenName) {
    if (!_mounted) return;
    log('📱 Screen changed: ${state.currentScreen} → $screenName');
    state = state.copyWith(currentScreen: screenName);
  }

  void handleAllShipsCounted() {
    if (!_mounted) return;
    log('🐑 All ships counted - putting pet to sleep');
    _storeSleepCompletion();
    updatePetState(stateSleeping, trackAction: true);
  }

  Future<void> _storeSleepCompletion() async {
    if (!_mounted) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!_mounted) return;
      await prefs.setBool('sleep_completed', true);
      await prefs.setInt(
        'last_sleep_time',
        DateTime.now().millisecondsSinceEpoch,
      );
      log('💾 Sleep completion stored in preferences');
    } catch (e) {
      log('❌ Error storing sleep completion: $e');
    }
  }

  void wakeUpFromSleep() {
    if (!_mounted) return;
    log('☀️ Waking up pet from sleep → idle (wake-up)');
    _clearSleepCompletion();
    updatePetState(stateIdle, trackAction: true);
  }

  Future<void> _clearSleepCompletion() async {
    if (!_mounted) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!_mounted) return;
      await prefs.remove('sleep_completed');
      await prefs.remove('last_sleep_time');
      log('💾 Sleep completion cleared from preferences');
    } catch (e) {
      log('❌ Error clearing sleep completion: $e');
    }
  }

  DateTime? _parseWakeupTimestamp(String? wakeupTime) {
    if (wakeupTime == null || wakeupTime.isEmpty) {
      return null;
    }

    final parsed = DateTime.tryParse(wakeupTime);
    if (parsed != null) {
      return parsed.toLocal();
    }

    final parts = wakeupTime.split(':');
    if (parts.length < 2) {
      return null;
    }

    final hours = int.tryParse(parts[0]);
    final minutes = int.tryParse(parts[1]);
    final seconds = parts.length > 2 ? int.tryParse(parts[2]) ?? 0 : 0;

    if (hours == null || minutes == null) {
      return null;
    }

    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day, hours, minutes, seconds);
  }

  void handlePetting() {
    if (!_mounted) return;
    updatePetState(statePetting, trackAction: true);
  }

  void handleListening() {
    if (!_mounted) return;
    updatePetState("listening", trackAction: true);
  }

  void handleTalking() {
    if (!_mounted) return;
    updatePetState("talking", trackAction: true);
  }

  void handleFoodDrop() {
    if (!_mounted) return;

    final currentDropTime = DateTime.now();
    _lastFoodDropTime = currentDropTime;
    _eatingTimer?.cancel();
    updatePetState(stateEating, trackAction: true);
    _startEatingTimer(currentDropTime);
  }

  void _startEatingTimer(DateTime dropTime) async {
    if (!_mounted) return;

    try {
      final currentGifPath = state.currentGifPath;
      final durationMs = await _getGifDuration(currentGifPath);
      log("🍽️ Eating animation duration: $durationMs ms");
      _eatingTimer = Timer(Duration(milliseconds: durationMs), () {
        if (!_mounted) return;
        if (_lastFoodDropTime == dropTime) {
          if (state.currentState == stateEating) {
            log('✅ Eating complete - returning pet to idle');
            updatePetState(stateIdle, trackAction: false);
          }
        } else {
          log('⏭️ Skipping timer callback - newer food drop detected');
        }
      });
    } catch (e) {
      log("Error getting eating GIF duration: $e");
      _eatingTimer = Timer(const Duration(seconds: 5), () {
        if (!_mounted) return;
        if (_lastFoodDropTime == dropTime &&
            state.currentState == stateEating) {
          log('✅ Eating complete (fallback) - returning pet to idle');
          updatePetState(stateIdle, trackAction: false);
        }
      });
    }
  }

  void makeHappy() {
    if (!_mounted) return;
    updatePetState(stateHappy, trackAction: true);
  }

  void makeSurprised() {
    if (!_mounted) return;
    updatePetState("surprised", trackAction: true);
  }

  void makeSad() {
    if (!_mounted) return;
    updatePetState(stateSad, trackAction: true);
  }

  void stopEating() {
    if (!_mounted) return;
    _eatingTimer?.cancel(); // ✅ Cancel eating timer
    if (state.currentState == stateEating) {
      updatePetState(stateIdle, trackAction: true);
    } else {
      log('🛑 Cannot stop eating - pet is not eating');
    }
  }

  Future<void> refreshDynamicMedia() async {
    await _loadDynamicMedia();
    if (!_mounted) return;
    final newPath = _getRandomGifPathForState(state.currentState);
    if (newPath.isNotEmpty) {
      state = state.copyWith(currentGifPath: newPath);
      log('🔄 Refreshed dynamic media for state: ${state.currentState}');
    }
  }

  String? getPortraitPath() {
    if (!_mounted) return null;
    final dynamicPaths = state.dynamicMediaPaths;
    final portraitPath = dynamicPaths['portrait'];
    if (portraitPath != null && portraitPath.isNotEmpty) {
      return portraitPath;
    }
    return null;
  }

  @override
  void dispose() {
    _mounted = false;
    _stateTimer?.cancel();
    _eatingTimer?.cancel();
    _neutralRotationTimer?.cancel();
    super.dispose();
  }
}

// Provider setup
final videoControllerProvider =
    StateNotifierProvider.autoDispose<VideoController, VideoControllerState>((
      ref,
    ) {
      final actionTrackingService = ref.read(actionTrackingServiceProvider);
      final controller = VideoController(actionTrackingService);

      ref.onDispose(
        () => log('VideoController provider disposed - clearing media state'),
      );

      return controller;
    });

// import 'dart:async';
// import 'dart:developer';
// import 'dart:math' as math;
// import 'package:flutter/material.dart';
// import 'package:hooks_riverpod/hooks_riverpod.dart';
// import 'package:shared_preferences/shared_preferences.dart';
// import 'package:whiskers_flutter_app/src/viewmodel/data_sync/media_storage.dart';
//
// import '../../services/ActionTrackingService.dart';
//
// // Enhanced Pet states handled dynamically via Strings
// // Standard keys for core states
// const String stateIdle = 'neutral-to-neutral';
// const String stateEating = 'chewing-to-chewing';
// const String stateSleeping = 'sleeping-to-sleeping';
// const String stateHappy = 'happy-to-happy';
// const String statePetting = 'petting-to-petting';
// const String stateTired = 'tired-to-tired';
// const String stateSad = 'sad-to-sad';
// const String stateWindow = 'window-to-window';
//
// // Video controller state
// class VideoControllerState {
//   final String currentState;
//   final String previousState;
//   final bool isPlaying;
//   final String currentGifPath;
//   final Map<String, DateTime> stateHistory;
//   final Map<String, int> visitCount;
//   final String currentScreen;
//   final Map<String, String> dynamicMediaPaths;
//
//   const VideoControllerState({
//     required this.currentState,
//     required this.previousState,
//     required this.isPlaying,
//     required this.currentGifPath,
//     required this.stateHistory,
//     required this.visitCount,
//     required this.currentScreen,
//     this.dynamicMediaPaths = const {},
//   });
//
//   VideoControllerState copyWith({
//     String? currentState,
//     String? previousState,
//     bool? isPlaying,
//     String? currentGifPath,
//     Map<String, DateTime>? stateHistory,
//     Map<String, int>? visitCount,
//     String? currentScreen,
//     Map<String, String>? dynamicMediaPaths,
//   }) {
//     return VideoControllerState(
//       currentState: currentState ?? this.currentState,
//       previousState: previousState ?? this.previousState,
//       isPlaying: isPlaying ?? this.isPlaying,
//       currentGifPath: currentGifPath ?? this.currentGifPath,
//       stateHistory: stateHistory ?? this.stateHistory,
//       visitCount: visitCount ?? this.visitCount,
//       currentScreen: currentScreen ?? this.currentScreen,
//       dynamicMediaPaths: dynamicMediaPaths ?? this.dynamicMediaPaths,
//     );
//   }
// }
//
// class VideoController extends StateNotifier<VideoControllerState> {
//   Timer? _stateTimer;
//   Timer? _eatingTimer;
//   DateTime? _lastFoodDropTime;
//   final ActionTrackingService _actionTrackingService;
//   bool _mounted = true;
//
//   VideoController(this._actionTrackingService)
//     : super(
//         VideoControllerState(
//           currentState: stateIdle,
//           previousState: stateIdle,
//           isPlaying: false,
//           currentGifPath: "",
//           stateHistory: {},
//           visitCount: {},
//           currentScreen: 'home',
//           dynamicMediaPaths: {},
//         ),
//       ) {
//     log('🎮 VideoController initialized');
//     _initializeHistory();
//     _loadSleepState();
//     _initializeController();
//   }
//
//   Future<void> _initializeController() async {
//     await _loadDynamicMedia();
//     await getAllPortraitImage();
//     _updateInitialGifPath();
//   }
//
//   void _initializeHistory() {
//     final now = DateTime.now();
//     final initialHistory = <String, DateTime>{};
//     final initialCount = <String, int>{};
//
//     // Initialize with standard states or leave empty as it's dynamic
//     initialHistory[stateIdle] = now.subtract(const Duration(days: 1));
//     initialCount[stateIdle] = 0;
//
//     if (!_mounted) return;
//     state = VideoControllerState(
//       currentState: state.currentState,
//       previousState: state.previousState,
//       isPlaying: state.isPlaying,
//       currentGifPath: state.currentGifPath,
//       stateHistory: initialHistory,
//       visitCount: initialCount,
//       currentScreen: state.currentScreen,
//       dynamicMediaPaths: state.dynamicMediaPaths,
//     );
//
//     log('📊 State history initialized');
//   }
//
//   Future<void> _loadSleepState() async {
//     try {
//       final prefs = await SharedPreferences.getInstance();
//       final sleepCompleted = prefs.getBool('sleep_completed') ?? false;
//       final syncState = await MediaStorage.getSyncState();
//       final wakeupTimeString = syncState.wakeupTime;
//       final scheduledWakeTime = _parseWakeupTimestamp(wakeupTimeString);
//       if (wakeupTimeString != null && wakeupTimeString.isNotEmpty) {
//         log(
//           '⏰ Wake-up time from sync: $wakeupTimeString → ${scheduledWakeTime?.toLocal()}',
//         );
//       }
//
//       if (sleepCompleted) {
//         final lastSleepTime = prefs.getInt('last_sleep_time') ?? 0;
//         final lastSleep = DateTime.fromMillisecondsSinceEpoch(lastSleepTime);
//         final now = DateTime.now();
//
//         final shouldWakeFromSchedule =
//             scheduledWakeTime != null &&
//             scheduledWakeTime.isBefore(now) &&
//             lastSleep.isBefore(scheduledWakeTime);
//
//         if (!_mounted) return;
//         if (shouldWakeFromSchedule) {
//           log('☀️ Scheduled wake time passed - updating pet to idle state');
//           state = state.copyWith(
//             currentState: stateIdle,
//             currentGifPath: _getRandomGifPathForState(stateIdle),
//           );
//         } else if (now.difference(lastSleep).inMinutes < 30) {
//           log('💤 Restoring sleep state from storage');
//           state = state.copyWith(
//             currentState: stateSleeping,
//             currentGifPath: _getRandomGifPathForState(stateSleeping),
//           );
//         } else {
//           await _clearSleepCompletion();
//           if (!_mounted) return;
//           state = state.copyWith(
//             currentState: stateIdle,
//             currentGifPath: _getRandomGifPathForState(stateIdle),
//           );
//         }
//       }
//     } catch (e) {
//       log('❌ Error loading sleep state: $e');
//     }
//   }
//
//   Future<void> _loadDynamicMedia() async {
//     try {
//       final mediaMap = await MediaStorage.getMediaByActions();
//       final pathMap = <String, String>{};
//
//       for (var entry in mediaMap.entries) {
//         if (entry.value.isDownloaded &&
//             entry.value.downloadedAssetPath.isNotEmpty) {
//           pathMap[entry.key] = entry.value.downloadedAssetPath;
//         }
//       }
//
//       final portraits = await MediaStorage.getMediaByType('portrait');
//       for (var portrait in portraits) {
//         if (portrait.isDownloaded && portrait.downloadedAssetPath.isNotEmpty) {
//           pathMap['portrait'] = portrait.downloadedAssetPath;
//         }
//       }
//
//       if (!_mounted) return;
//       state = state.copyWith(dynamicMediaPaths: pathMap);
//       log('✅ Loaded ${pathMap.length} dynamic media files');
//     } catch (e) {
//       log('❌ Error loading dynamic media: $e');
//     }
//   }
//
//   void _updateInitialGifPath() {
//     if (!_mounted) return;
//     state = state.copyWith(
//       currentGifPath: _getRandomGifPathForState(state.currentState),
//     );
//   }
//
//   String _getRandomGifPathForState(String petState) {
//     return _getCachedRandomImageForState(petState);
//   }
//
//   String _getCachedRandomImageForState(String target) {
//     if (!_mounted) return "";
//     final dynamicPaths = state.dynamicMediaPaths;
//     final currentAction = state.currentState;
//
//     if (target == currentAction && state.currentGifPath.isNotEmpty) {
//       debugPrint(
//         'Same state detected, returning current GIF path: ${state.currentGifPath}',
//       );
//       return state.currentGifPath;
//     }
//
//     final filteredKeys = dynamicPaths.keys
//         .where((key) => key.contains(target))
//         .toList();
//
//     if (filteredKeys.isEmpty) {
//       final neutralPath = dynamicPaths[stateIdle];
//       return neutralPath ?? "";
//     }
//
//     final random = math.Random();
//     final randomIndex = random.nextInt(filteredKeys.length);
//     debugPrint('randomIndex=====$target=====>>>>>$randomIndex');
//     final imageKey = filteredKeys[randomIndex];
//     final path = dynamicPaths[imageKey] ?? "";
//     return path.isNotEmpty ? path : "";
//   }
//
//   String randomNaturalImage() => _getCachedRandomImageForState(stateIdle);
//
//   String randomHappyImage() => _getCachedRandomImageForState(stateHappy);
//
//   String randomEatingImage() => _getCachedRandomImageForState(stateIdle);
//
//   String randomSleepingImage() => _getCachedRandomImageForState(stateSleeping);
//
//   String randomPettingImage() => _getCachedRandomImageForState(statePetting);
//
//   String randomWindowImage() => _getCachedRandomImageForState(stateWindow);
//
//   String randomSadImage() => _getCachedRandomImageForState(stateSad);
//
//   String randomTiredImage() => _getCachedRandomImageForState(stateTired);
//
//   String portraitImage() {
//     if (!_mounted) return "";
//     final dynamicPaths = state.dynamicMediaPaths;
//     final portraitPath = dynamicPaths['portrait'];
//     if (portraitPath != null && portraitPath.isNotEmpty) {
//       return portraitPath;
//     }
//     return randomNaturalImage();
//   }
//
//   String randomImage() {
//     if (!_mounted) return "";
//     String? cachedRandomImagePath;
//     if (portraitPaths.isEmpty) {
//       cachedRandomImagePath = portraitImage();
//       return cachedRandomImagePath;
//     }
//     final random = math.Random();
//     final randomIndex = random.nextInt(portraitPaths.length);
//     String imagePath = portraitPaths[randomIndex];
//     cachedRandomImagePath = imagePath;
//
//     return cachedRandomImagePath;
//   }
//
//   String randomRewardBg() {
//     List<String> imageList = [
//       "assets/backgrounds/rewards.png",
//       "assets/backgrounds/rewards2.png",
//       "assets/backgrounds/rewards3.png",
//       "assets/backgrounds/rewards4.png",
//       "assets/backgrounds/rewards5.png",
//       "assets/backgrounds/rewards6.png",
//     ];
//     final random = math.Random();
//     final randomIndex = random.nextInt(imageList.length);
//     String imagePath = imageList[randomIndex];
//     return imagePath;
//   }
//
//   String _getActionNameForState(String state) {
//     if (state == stateIdle) return 'wake-up';
//     if (state == stateEating) return 'eat';
//     if (state == stateSleeping) return 'sleep';
//     if (state == statePetting) return 'pet';
//     if (state == stateWindow) return 'window';
//     if (state == stateTired) return 'tired';
//     return 'chat'; // Default to chat for other states
//   }
//
//   List<String> portraitPaths = [];
//
//   Future<void> getAllPortraitImage() async {
//     if (!_mounted) return;
//     final allMedia = await MediaStorage.getAllMedia();
//     if (!_mounted) return;
//     portraitPaths = allMedia
//         .where(
//           (media) =>
//               media.action.contains('portrait') &&
//               media.isDownloaded &&
//               media.downloadedAssetPath.isNotEmpty,
//         )
//         .map((media) => media.downloadedAssetPath)
//         .toList();
//
//     if (portraitPaths.isEmpty && _mounted) {
//       final portrait = portraitImage();
//       if (portrait.isNotEmpty) {
//         portraitPaths.add(portrait);
//       }
//     }
//   }
//
//   Future<void> _trackAction(String newState) async {
//     if (!_mounted) return;
//     try {
//       final actionName = _getActionNameForState(newState);
//
//       String petId = await MediaStorage.getPetId() ?? "";
//       if (!_mounted) return;
//
//       if (petId.isNotEmpty) {
//         log('📡 Tracking action: $actionName for pet: $petId');
//         log('📡 Internal state: $newState → API action: $actionName');
//
//         await _actionTrackingService.trackPetAction(
//           petId: petId,
//           action: actionName,
//           actionTime: DateTime.now(),
//           additionalData: {
//             'previous_state': _getActionNameForState(state.previousState),
//             'screen': _mounted ? state.currentScreen : 'unknown',
//             'state_duration': _calculateStateDuration(),
//             'internal_state': newState.toString(),
//             // Keep internal state for debugging
//           },
//         );
//         if (!_mounted) return;
//
//         print('✅ Action tracked successfully: $actionName');
//       }
//     } catch (e) {
//       log('❌ Failed to track action: $e');
//     }
//   }
//
//   int _calculateStateDuration() {
//     if (!_mounted) return 0;
//     final previousStateTime = state.stateHistory[state.previousState];
//     if (previousStateTime != null) {
//       return DateTime.now().difference(previousStateTime).inSeconds;
//     }
//     return 0;
//   }
//
//   Future<void> updatePetState(
//     String newState, {
//     bool immediate = true,
//     bool trackAction = true,
//   }) async {
//     if (!_mounted) return;
//     // if (_stateTimer != null) {
//     //   if (_stateTimer!.isActive) {
//     //     return;
//     //   }
//     // }
//
//     if (state.currentState == newState) {
//       return;
//     }
//
//     _stateTimer?.cancel();
//
//     print("newState :::::::>>>>>> $newState");
//
//     final updatedHistory = Map<String, DateTime>.from(state.stateHistory);
//     final updatedCount = Map<String, int>.from(state.visitCount);
//
//     updatedHistory[newState] = DateTime.now();
//     updatedCount[newState] = (updatedCount[newState] ?? 0) + 1;
//
//     state = state.copyWith(
//       previousState: state.currentState,
//       currentState: newState,
//       currentGifPath: _getRandomGifPathForState(newState),
//       isPlaying: true,
//       stateHistory: updatedHistory,
//       visitCount: updatedCount,
//     );
//
//     if (trackAction) {
//       _trackAction(newState);
//     }
//
//     if (newState == stateEating) {
//       log('🍽️ Eating state managed by dedicated eating timer');
//       return;
//     }
//     if (newState != stateSleeping && newState != stateEating) {
//       try {
//         final gifPath = _getRandomGifPathForState(newState);
//         final durationMs = await _getGifDuration(gifPath);
//         if (!_mounted) return;
//         log("durationMs: $durationMs");
//
//         _stateTimer = Timer(Duration(milliseconds: durationMs), () {
//           if (_mounted) _returnToIdle();
//         });
//       } catch (e) {
//         log("Error getting GIF duration: $e");
//         if (!_mounted) return;
//         _stateTimer = Timer(const Duration(seconds: 5), () {
//           if (_mounted) _returnToIdle();
//         });
//       }
//     } else {
//       log('⏰ No auto-return for $newState state');
//     }
//   }
//
//   /// Get GIF duration using Flutter's built-in image codec
//   Future<int> _getGifDuration(String gifPath) async {
//     return 5000;
//   }
//
//   void _returnToIdle() {
//     if (!_mounted) return;
//     if (state.currentState != stateSleeping &&
//         state.currentState != stateEating) {
//       log('🔄 Auto-returning to idle state (wake-up)');
//       state = state.copyWith(
//         currentState: stateIdle,
//         currentGifPath: _getRandomGifPathForState(stateIdle),
//         isPlaying: false,
//       );
//       log('✅ Returned to idle state (wake-up)');
//     } else {
//       log('⏹️ Cannot return to idle - pet is ${state.currentState}');
//     }
//   }
//
//   void updateCurrentScreen(String screenName) {
//     if (!_mounted) return;
//     log('📱 Screen changed: ${state.currentScreen} → $screenName');
//     state = state.copyWith(currentScreen: screenName);
//   }
//
//   void handleAllShipsCounted() {
//     if (!_mounted) return;
//     log('🐑 All ships counted - putting pet to sleep');
//     _storeSleepCompletion();
//     updatePetState(stateSleeping, trackAction: true);
//   }
//
//   Future<void> _storeSleepCompletion() async {
//     if (!_mounted) return;
//     try {
//       final prefs = await SharedPreferences.getInstance();
//       if (!_mounted) return;
//       await prefs.setBool('sleep_completed', true);
//       await prefs.setInt(
//         'last_sleep_time',
//         DateTime.now().millisecondsSinceEpoch,
//       );
//       log('💾 Sleep completion stored in preferences');
//     } catch (e) {
//       log('❌ Error storing sleep completion: $e');
//     }
//   }
//
//   void wakeUpFromSleep() {
//     if (!_mounted) return;
//     log('☀️ Waking up pet from sleep → idle (wake-up)');
//     _clearSleepCompletion();
//     updatePetState(stateIdle, trackAction: true);
//   }
//
//   Future<void> _clearSleepCompletion() async {
//     if (!_mounted) return;
//     try {
//       final prefs = await SharedPreferences.getInstance();
//       if (!_mounted) return;
//       await prefs.remove('sleep_completed');
//       await prefs.remove('last_sleep_time');
//       log('💾 Sleep completion cleared from preferences');
//     } catch (e) {
//       log('❌ Error clearing sleep completion: $e');
//     }
//   }
//
//   DateTime? _parseWakeupTimestamp(String? wakeupTime) {
//     if (wakeupTime == null || wakeupTime.isEmpty) {
//       return null;
//     }
//
//     final parsed = DateTime.tryParse(wakeupTime);
//     if (parsed != null) {
//       return parsed.toLocal();
//     }
//
//     final parts = wakeupTime.split(':');
//     if (parts.length < 2) {
//       return null;
//     }
//
//     final hours = int.tryParse(parts[0]);
//     final minutes = int.tryParse(parts[1]);
//     final seconds = parts.length > 2 ? int.tryParse(parts[2]) ?? 0 : 0;
//
//     if (hours == null || minutes == null) {
//       return null;
//     }
//
//     final now = DateTime.now();
//     return DateTime(now.year, now.month, now.day, hours, minutes, seconds);
//   }
//
//   void handlePetting() {
//     if (!_mounted) return;
//     updatePetState(statePetting, trackAction: true);
//   }
//
//   void handleListening() {
//     if (!_mounted) return;
//     updatePetState("listening", trackAction: true);
//   }
//
//   void handleTalking() {
//     if (!_mounted) return;
//     updatePetState("talking", trackAction: true);
//   }
//
//   void handleFoodDrop() {
//     if (!_mounted) return;
//
//     final currentDropTime = DateTime.now();
//     _lastFoodDropTime = currentDropTime;
//     _eatingTimer?.cancel();
//     updatePetState(stateEating, trackAction: true);
//     _startEatingTimer(currentDropTime);
//   }
//
//   void _startEatingTimer(DateTime dropTime) async {
//     if (!_mounted) return;
//
//     try {
//       final currentGifPath = state.currentGifPath;
//       final durationMs = await _getGifDuration(currentGifPath);
//       log("🍽️ Eating animation duration: $durationMs ms");
//       _eatingTimer = Timer(Duration(milliseconds: durationMs), () {
//         if (!_mounted) return;
//         if (_lastFoodDropTime == dropTime) {
//           if (state.currentState == stateEating) {
//             log('✅ Eating complete - returning pet to idle');
//             updatePetState(stateIdle, trackAction: false);
//           }
//         } else {
//           log('⏭️ Skipping timer callback - newer food drop detected');
//         }
//       });
//     } catch (e) {
//       log("Error getting eating GIF duration: $e");
//       _eatingTimer = Timer(const Duration(seconds: 5), () {
//         if (!_mounted) return;
//         if (_lastFoodDropTime == dropTime &&
//             state.currentState == stateEating) {
//           log('✅ Eating complete (fallback) - returning pet to idle');
//           updatePetState(stateIdle, trackAction: false);
//         }
//       });
//     }
//   }
//
//   void makeHappy() {
//     if (!_mounted) return;
//     updatePetState(stateHappy, trackAction: true);
//   }
//
//   void makeSurprised() {
//     if (!_mounted) return;
//     updatePetState("surprised", trackAction: true);
//   }
//
//   void makeSad() {
//     if (!_mounted) return;
//     updatePetState(stateSad, trackAction: true);
//   }
//
//   void stopEating() {
//     if (!_mounted) return;
//     _eatingTimer?.cancel(); // ✅ Cancel eating timer
//     if (state.currentState == stateEating) {
//       updatePetState(stateIdle, trackAction: true);
//     } else {
//       log('🛑 Cannot stop eating - pet is not eating');
//     }
//   }
//
//   Future<void> refreshDynamicMedia() async {
//     await _loadDynamicMedia();
//     if (!_mounted) return;
//     if (state.currentState == stateEating) {
//       state = state.copyWith(
//         currentGifPath: _getRandomGifPathForState(stateEating),
//       );
//     }
//   }
//
//   String? getPortraitPath() {
//     if (!_mounted) return null;
//     final dynamicPaths = state.dynamicMediaPaths;
//     final portraitPath = dynamicPaths['portrait'];
//     if (portraitPath != null && portraitPath.isNotEmpty) {
//       return portraitPath;
//     }
//     return null;
//   }
//
//   @override
//   void dispose() {
//     _mounted = false;
//     _stateTimer?.cancel();
//     _eatingTimer?.cancel();
//     super.dispose();
//   }
// }
//
// // Provider setup
// final videoControllerProvider =
//     StateNotifierProvider.autoDispose<VideoController, VideoControllerState>((
//       ref,
//     ) {
//       final actionTrackingService = ref.read(actionTrackingServiceProvider);
//       final controller = VideoController(actionTrackingService);
//
//       ref.onDispose(
//         () => log('VideoController provider disposed - clearing media state'),
//       );
//
//       return controller;
//     });
