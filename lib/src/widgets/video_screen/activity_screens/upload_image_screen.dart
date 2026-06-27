import 'dart:async';
import 'dart:developer';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:showcaseview/showcaseview.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:whiskers_flutter_app/src/enum/pet_activity_enum.dart';
import 'package:whiskers_flutter_app/src/models/achievement_model.dart';
import 'package:whiskers_flutter_app/src/models/activity_model.dart';
import 'package:whiskers_flutter_app/src/models/memory_frame_model.dart';
import 'package:whiskers_flutter_app/src/provider.dart';
import 'package:whiskers_flutter_app/src/provider/providers.dart';
import 'package:whiskers_flutter_app/src/provider/session_provider.dart';
import 'package:whiskers_flutter_app/src/services/supabase_service.dart';
import 'package:whiskers_flutter_app/src/styles/resources.dart';
import 'package:whiskers_flutter_app/src/styles/utils/app_styles.dart';
import 'package:whiskers_flutter_app/src/util/app_image_helper.dart';
import 'package:whiskers_flutter_app/src/util/app_showcase.dart';
import 'package:whiskers_flutter_app/src/viewmodel/data_sync/media_storage.dart';
import 'package:whiskers_flutter_app/src/widgets/common_widgets/New/ThoughtBubble.dart';
import 'package:whiskers_flutter_app/src/widgets/common_widgets/New/rewards_dialog.dart';
import 'package:whiskers_flutter_app/src/widgets/common_widgets/New/small_background_paws.dart';
import 'package:whiskers_flutter_app/src/widgets/common_widgets/swapping_buttons.dart';
import '../../../common_utility/route_paths.dart';
import '../../../styles/utils/common_constants.dart';
import '../../../viewmodel/video/gif_controller.dart';
import '../../common_widgets/dashed_border.dart';
import 'memory_wall_screen.dart';

class UploadImageScreen extends ConsumerStatefulWidget {
  const UploadImageScreen({super.key, this.refresh});
  final Function()? refresh;

  @override
  ConsumerState<UploadImageScreen> createState() => _UploadImageScreenState();
}

class _UploadImageScreenState extends ConsumerState<UploadImageScreen> {
  final thoughtBubbleProvider = StateProvider<String?>((ref) => null);

  // Show pet provider - controls whether pet is visible
  final showPetProvider = StateProvider<bool>((ref) => false);

  // Show homescreen provider - controls initial homescreen display
  final showHomescreenProvider = StateProvider<bool>((ref) => true);

  // Track if mic has been tapped to permanently hide sample background
  final hasMicBeenTappedProvider = StateProvider<bool>((ref) => false);
  late final Resources _res;
  late stt.SpeechToText _speech;
  bool _isListening = false;
  // String _lastRecognizedWords = '';
  bool isDialogOpen = false;
  Timer? rewardsTimer;
  Set<int> shownAchievementIds = {};
  bool isAppInForeground = true;
  bool isCheckingRewards = false;
  late _AppLifecycleObserver _lifecycleObserver;
  final GlobalKey _reminderButtonKey = GlobalKey();
  // final GlobalKey _micButtonKey = GlobalKey();
  final GlobalKey _petInteractionKey = GlobalKey();
  bool _reminderShowcaseShown = false;
  // bool _micShowcaseShown = false;
  bool _petInteractionShowcaseShown = false;

  Timer? dataSyncTimer;
  bool isNeutralToNeutralDownloaded = false;
  String? _lastSyncedThoughtBubbleMessage;

  // Alternating message functionality
  Timer? _messageAlternatingTimer;
  bool _showDynamicMessage = true; // Start with dynamic message

  // Default images for fallback
  final Map<int, String> _defaultImages = {
    0: livingRoomImage,
    1: bedRoom,
    2: kitchenImage,
  };

  // Bounding box for petting area (relative to pet size)
  final Rect _pettingBounds = const Rect.fromLTWH(-0.3, -0.3, 1.6, 1.6);

  @override
  void initState() {
    super.initState();
    _res = ref.read(resourceProvider);
    // ref.read(personalityProvider.notifier).updateStage(context, "No Data");
    _speech = stt.SpeechToText();
    _initializeAppState();
  }

  bool _isDisposed = false;

  Future<void> _initializeAppState() async {
    try {
      if (_isDisposed || !mounted) return;

      ref.read(showPetProvider.notifier).state = false;
      ref.read(hasMicBeenTappedProvider.notifier).state = false;

      final backgroundNotifier = ref.read(useBackgroundImageProvider.notifier);
      await backgroundNotifier.loadBackgroundImagesFromStorage(ref);
      await _loadSyncedThoughtBubble();
      _startMessageAlternatingTimer();
      if (_isDisposed || !mounted) return;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (_isDisposed || !mounted) return;
        await _checkAndShowReminderShowcase();
        // await _checkAndShowMicShowcases();
        await _showPetInteractionShowcase();
        if (_isDisposed || !mounted) return;
        _setupPetState();
      });
      if (_isDisposed || !mounted) return;
      _lifecycleObserver = _AppLifecycleObserver(
        onResumed: () {
          if (_isDisposed) return;
          isAppInForeground = true;
          checkAndShowRewards();
        },
        onPaused: () {
          if (_isDisposed) return;
          isAppInForeground = false;
        },
        onInactive: () {
          if (_isDisposed) return;
          isAppInForeground = false;
        },
        onDetached: () {
          if (_isDisposed) return;
          isAppInForeground = false;
        },
      );
    } catch (e) {
      log('Error initializing app state: $e');
    }
  }

  // Future<void> _checkAndShowMicShowcases() async {
  //   final showcaseManager = ref.read(showcaseFlowProvider.notifier);
  //   await Future.delayed(const Duration(milliseconds: 800));
  //   if (showcaseManager.shouldShowMicButtonShowcase() && !_micShowcaseShown) {
  //     if (mounted) {
  //       _micShowcaseShown = true;
  //       showcaseManager.setShowcaseRunning(true);
  //       ShowcaseView.get().startShowCase([_micButtonKey]);
  //     }
  //   }
  // }

  Future<void> _showPetInteractionShowcase() async {
    final showcaseManager = ref.read(showcaseFlowProvider.notifier);

    if (showcaseManager.shouldShowPetInteractionShowcase() &&
        !_petInteractionShowcaseShown) {
      await Future.delayed(const Duration(milliseconds: 500));

      if (mounted) {
        _petInteractionShowcaseShown = true;
        showcaseManager.setShowcaseRunning(true);
        ShowcaseView.get().startShowCase([_petInteractionKey]);
      }
    }
  }

  Future<void> _checkAndShowReminderShowcase() async {
    final showcaseManager = ref.read(showcaseFlowProvider.notifier);

    if (showcaseManager.shouldShowReminderButtonShowcase() &&
        !_reminderShowcaseShown) {
      await Future.delayed(const Duration(milliseconds: 500));

      if (mounted) {
        _reminderShowcaseShown = true;
        showcaseManager.setShowcaseRunning(true);
        ShowcaseView.get().startShowCase([_reminderButtonKey]);
      }
    }
  }

  void _setupPetState() {
    final videoController = ref.read(videoControllerProvider);
    ref.read(videoControllerProvider.notifier).updateCurrentScreen('home');

    ref.read(showPetProvider.notifier).state = true;

    if (videoController.currentState != stateSleeping) {
      ref.read(videoControllerProvider.notifier).updatePetState(stateIdle);
    }

    WidgetsBinding.instance.addObserver(_lifecycleObserver);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(videoControllerProvider.notifier).updateCurrentScreen('home');

      // NEW: Mark initial build as complete after first frame
      // Future.delayed(const Duration(milliseconds: 500), () {
      //   ref.read(videoControllerProvider.notifier).completeInitialBuild();
      //   log('🏁 Initial home screen build completed - random selection now enabled');
      // });
    });

    _startPeriodicRewardsCheck();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _checkAndShowReminderShowcase();
    });
  }

  @override
  void dispose() {
    _isDisposed = true;

    rewardsTimer?.cancel();
    rewardsTimer = null;
    isCheckingRewards = false;
    dataSyncTimer?.cancel();
    dataSyncTimer = null;
    _messageAlternatingTimer?.cancel();
    _messageAlternatingTimer = null;
    if (_isListening) {
      _speech.stop();
      _isListening = false;
    }
    _speech.cancel();

    WidgetsBinding.instance.removeObserver(_lifecycleObserver);
    super.dispose();
  }

  /// Start alternating between dynamic and static messages every 2 minutes
  void _startMessageAlternatingTimer() {
    _messageAlternatingTimer = Timer.periodic(const Duration(minutes: 5), (
      timer,
    ) {
      if (mounted && !_isDisposed) {
        setState(() {
          _showDynamicMessage = !_showDynamicMessage;
        });
      }
    });
  }

  /// Start checking for rewards every 1 minute
  void _startPeriodicRewardsCheck() {
    if (isAppInForeground) {
      checkAndShowRewards();
    }

    rewardsTimer = Timer.periodic(const Duration(minutes: 1), (timer) {
      if (isAppInForeground && !isCheckingRewards) {
        checkAndShowRewards();
      } else {
        log("Skipping rewards check - App in background or already checking");
      }
    });
  }

  Future<void> checkAndShowRewards() async {
    final showcaseState = ref.watch(showcaseFlowProvider);
    if (!showcaseState.isCompleted) {
      return;
    }
    if (isCheckingRewards) {
      return;
    }
    if (isDialogOpen) {
      return;
    }

    if (!isAppInForeground || !mounted) {
      return;
    }

    final connectivityState = ref.watch(connectivityProvider);
    final hasInternet = connectivityState.isConnected ?? false;
    final isInitialized = connectivityState.isInitialised ?? false;

    if (isInitialized && !hasInternet) {
      return;
    }

    isCheckingRewards = true;

    try {
      final service = ref.read(supabaseServiceProvider);
      final response = await service.get(context, functionName: 'rewards');
      if (!isAppInForeground || !mounted) {
        return;
      }

      if (response != null &&
          response['data'] != null &&
          response['data'] is List &&
          (response['data'] as List).isNotEmpty) {
        final List<dynamic> rewardsData = response['data'];
        // final List<dynamic> rewardsData = [];
        // final List<dynamic> rewardsData = [
        // {
        //   "id": 1,
        //   "user_id": "c4454040-1b87-4e8b-97a8-3b5afef01e99",
        //   "achievement_id": 2,
        //   "created_at": "2025-11-04T15:14:57.269003+00:00",
        //   "updated_at": "2025-11-04T15:14:57.269003",
        //   "shown_at": null,
        //   "acheivement_data": {
        //     "id": 2,
        //     "created_at": "2025-10-30T10:05:51.009214+00:00",
        //     "name": "Our first meal",
        //     "icon_url": null,
        //     "active": true,
        //     "metric_feed": 1,
        //     "metric_sleep": null,
        //     "metric_app_open": null,
        //     "metric_pet": null,
        //     "metric_chat": null,
        //     "metric_reminders": null,
        //     "metric_memories": null,
        //     "metric_days_active": null,
        //     "metric_streak": null,
        //     "for_task": "chat",
        //   },
        // },
        // ];
        final newAchievements = rewardsData.where((data) {
          final achievement = AchievementModel.fromJson(data);
          return !shownAchievementIds.contains(achievement.id);
        }).toList();

        if (newAchievements.isNotEmpty && isAppInForeground && mounted) {
          for (var data in newAchievements) {
            final achievement = AchievementModel.fromJson(data);
            shownAchievementIds.add(achievement.id ?? 0);

            if (isAppInForeground && mounted) {
              await showMilestoneDialog(achievement);
              isDialogOpen = true;
              setState(() {});
              break;
            } else {
              break;
            }
          }
        }
      }
    } catch (e) {
      log("Error checking rewards: $e");
    } finally {
      isCheckingRewards = false;
      log("Rewards check completed at ${DateTime.now()}");
    }
  }

  Future<void> markAsReadRewardsApi(String rewardId) async {
    final supabaseService = ref.read(supabaseServiceProvider);
    final _ = await supabaseService.post(
      context,
      functionName: 'rewards/$rewardId',
    );
  }

  Future<void> _loadSyncedThoughtBubble({bool force = false}) async {
    try {
      final bubble = await MediaStorage.getPetThoughtBubble();
      if (!mounted) return;

      if (bubble != null && bubble.hasMessage) {
        final currentMessage = ref.read(thoughtBubbleProvider);
        final shouldUpdate =
            force ||
            currentMessage == null ||
            currentMessage.isEmpty ||
            currentMessage == _lastSyncedThoughtBubbleMessage;

        if (shouldUpdate) {
          ref.read(thoughtBubbleProvider.notifier).state = bubble.message;
          _lastSyncedThoughtBubbleMessage = bubble.message;
        }
      } else if (force) {
        ref.read(thoughtBubbleProvider.notifier).state = null;
        _lastSyncedThoughtBubbleMessage = null;
      }
    } catch (e) {
      log('Error loading synced thought bubble: $e');
    }
  }

  Future<void> _updateShowcaseAfterSchedule() async {
    final showcaseManager = ref.read(showcaseFlowProvider.notifier);
    final showcaseState = ref.read(showcaseFlowProvider);
    if (showcaseState.scheduleScreenShown &&
        showcaseState.lastFlow == 'stage-2') {
      log("Returning from Schedule screen - updating flow to stage-3");
      await showcaseManager.updateFlow('stage-3');
      if (mounted) {
        await ref
            .read(personalityProvider.notifier)
            .updateStage(context, "stage-3");
      }
    }
  }

  // void _startListening() async {
  //   final videoController = ref.read(videoControllerProvider);
  //   if (videoController.currentState == stateSleeping) {
  //     _showPetSleepingMessage();
  //     return;
  //   }
  //
  //   bool available = false;
  //   try {
  //     available = await _speech.initialize(
  //       onStatus: (status) {
  //         log('Speech status: $status');
  //         if (!mounted) return;
  //         if (status == 'notListening' ||
  //             status == 'done' ||
  //             status == 'stopped' ||
  //             status == 'idle') {
  //           setState(() => _isListening = false);
  //         }
  //       },
  //     );
  //   } catch (e) {
  //     mlog.e('Error initializing speech recognition: $e');
  //     if (e.toString().contains('permission') ||
  //         e.toString().contains('denied') ||
  //         !available) {
  //       await _showPermissionDialog();
  //       return;
  //     }
  //   }
  //
  //   if (available) {
  //     setState(() => _isListening = true);
  //     _speech
  //         .listen(
  //           onResult: (result) async {
  //             if (result.recognizedWords.isNotEmpty) {
  //               _lastRecognizedWords = result.recognizedWords;
  //               final recognizedText = result.recognizedWords.toLowerCase();
  //               final prefsService = ref.read(sharedPreferencesServiceProvider);
  //               final stored = await prefsService.getLearningScreenText();
  //               log(
  //                 ":::::::::::TEXT:::::::::::$_lastRecognizedWords:::::::::::$recognizedText :::::::::::::: $stored",
  //               );
  //               if (recognizedText == stored.toString().toLowerCase()) {
  //                 ref
  //                     .read(videoControllerProvider.notifier)
  //                     .updatePetState(stateHappy);
  //                 ref.read(showPetProvider.notifier).state = true;
  //                 ref.read(hasMicBeenTappedProvider.notifier).state = false;
  //                 log('Trigger word detected! Pet state changed to happy');
  //               } else {
  //                 log('No trigger word detected. Pet state unchanged.');
  //               }
  //               setState(() => _isListening = false);
  //             }
  //           },
  //           listenFor: const Duration(seconds: 60),
  //           pauseFor: const Duration(seconds: 3),
  //           listenOptions: stt.SpeechListenOptions(
  //             partialResults: true,
  //             listenMode: stt.ListenMode.deviceDefault,
  //           ),
  //         )
  //         .then((started) {
  //           if (started != null) {
  //             if (!started && mounted) {
  //               setState(() => _isListening = false);
  //             }
  //           }
  //         });
  //   } else {
  //     await _showPermissionDialog();
  //   }
  //   _speech.statusListener = (status) {
  //     log('Speech status updated: $status');
  //     if (!mounted) return;
  //     if (status == 'notListening' ||
  //         status == 'done' ||
  //         status == 'stopped' ||
  //         status == 'idle') {
  //       setState(() => _isListening = false);
  //     }
  //   };
  // }

  // Future<void> _showPermissionDialog() async {
  //   if (!mounted) return;
  //
  //   final showcaseState = ref.watch(showcaseFlowProvider);
  //   if (showcaseState.isShowcaseRunning) {
  //     return;
  //   }
  //   showDialog(
  //     context: context,
  //     barrierDismissible: false,
  //     builder: (BuildContext context) {
  //       return AlertDialog(
  //         backgroundColor: _res.themes.paleGrey,
  //         shape: RoundedRectangleBorder(
  //           borderRadius: BorderRadius.circular(16),
  //         ),
  //         title: Center(
  //           child: Text(
  //             'Microphone Permission',
  //             style: AppTextStyle().commonTextStyle(
  //               fontSize: 18,
  //               appFontStyle: AppFontStyle.bold,
  //               textColor: _res.themes.blackPure,
  //             ),
  //           ),
  //         ),
  //         contentPadding: const EdgeInsets.all(24),
  //         content: Text(
  //           'Microphone permission was denied. Please open settings and grant permission to talk to your pet.',
  //           style: AppTextStyle().commonTextStyle(
  //             textColor: _res.themes.black120,
  //           ),
  //         ),
  //         actionsPadding: const EdgeInsets.symmetric(
  //           horizontal: 24,
  //         ).copyWith(bottom: 24),
  //         actions: [
  //           Row(
  //             children: [
  //               Expanded(
  //                 child: GestureDetector(
  //                   onTap: () => Navigator.pop(context),
  //                   child: Container(
  //                     height: 45,
  //                     decoration: BoxDecoration(
  //                       color: Colors.white,
  //                       borderRadius: BorderRadius.circular(10),
  //                       border: Border.all(
  //                         color: const Color(0xFFE5E5E5),
  //                         width: 1.5,
  //                       ),
  //                     ),
  //                     child: Center(
  //                       child: Text(
  //                         'Cancel',
  //                         style: AppTextStyle().commonTextStyle(
  //                           textColor: _res.themes.blackPure,
  //                           appFontStyle: AppFontStyle.medium,
  //                         ),
  //                       ),
  //                     ),
  //                   ),
  //                 ),
  //               ),
  //               const SizedBox(width: 12),
  //               Expanded(
  //                 child: GestureDetector(
  //                   onTap: () async {
  //                     Navigator.pop(context);
  //                     await openAppSettings();
  //                   },
  //                   child: Container(
  //                     height: 45,
  //                     decoration: BoxDecoration(
  //                       gradient: _res.themes.buttonGradient,
  //                       borderRadius: BorderRadius.circular(10),
  //                       boxShadow: [
  //                         BoxShadow(
  //                           color: const Color(
  //                             0xFFD7A86E,
  //                           ).withValues(alpha: 0.3),
  //                           blurRadius: 6,
  //                           offset: const Offset(0, 3),
  //                         ),
  //                       ],
  //                     ),
  //                     child: Center(
  //                       child: Text(
  //                         'Open Settings',
  //                         style: AppTextStyle().commonTextStyle(
  //                           textColor: _res.themes.blackPure,
  //                           appFontStyle: AppFontStyle.bold,
  //                         ),
  //                       ),
  //                     ),
  //                   ),
  //                 ),
  //               ),
  //             ],
  //           ),
  //         ],
  //       );
  //     },
  //   );
  // }

  // void _stopListening() {
  //   _speech.stop();
  //   setState(() => _isListening = false);
  //
  //   // Return to idle state using video controller - pet will show natural/idle GIF
  //   // ref.read(videoControllerProvider.notifier).updatePetState(PetState.idle);
  //
  //   // ref.read(thoughtBubbleProvider.notifier).state = null;
  //   // Keep pet visible even after stopping listening
  // }

  // Check if touch is within petting bounds
  bool _isWithinPettingBounds(Offset localPosition, Size petSize) {
    final relativeX = localPosition.dx / petSize.width;
    final relativeY = localPosition.dy / petSize.height;

    return _pettingBounds.contains(Offset(relativeX, relativeY));
  }

  // Handle petting gestures
  // void _handlePetting(Offset localPosition, Size petSize) {
  //   if (_isWithinPettingBounds(localPosition, petSize)) {
  //     // Use the video controller for petting state - pet will show petting GIF
  //     ref.read(videoControllerProvider.notifier).handlePetting();
  //
  //     // Show happy thought bubble
  //     // ref.read(thoughtBubbleProvider.notifier).state = "Purr... 😊";
  //     // Future.delayed(const Duration(seconds: 2), () {
  //     //   if (ref.read(thoughtBubbleProvider) == "Purr... 😊") {
  //     //     ref.read(thoughtBubbleProvider.notifier).state = null;
  //     //   }
  //     // });
  //   }
  // }

  void _handlePetting(Offset localPosition, Size petSize) {
    final videoController = ref.read(videoControllerProvider);
    if (videoController.currentState == stateSleeping) {
      _showPetSleepingMessage();
      return;
    }

    if (_isWithinPettingBounds(localPosition, petSize)) {
      final currentGifPath = videoController.currentGifPath;
      ref.read(sessionProvider.notifier).setInteractedOnHome();
      ref.read(videoControllerProvider.notifier).handlePetting();
      Future.microtask(() {
        try {
          final pettingPath = ref
              .read(videoControllerProvider.notifier)
              .randomPettingImage();
          if (pettingPath.isNotEmpty) {
            if (pettingPath.startsWith('assets/')) {
              AssetImage(pettingPath).evict();
            } else {
              FileImage(File(pettingPath)).evict();
            }
          }
          if (currentGifPath.startsWith('assets/')) {
            AssetImage(currentGifPath).evict();
          } else {
            FileImage(File(currentGifPath)).evict();
          }
          PaintingBinding.instance.imageCache.clear();
          PaintingBinding.instance.imageCache.clearLiveImages();
          log('Image cache cleared for petting');
        } catch (e) {
          log('Error clearing image cache: $e');
        }
      });
    }
  }

  // Handle waking up sleeping pet
  void _handleWakeUpPet() {
    final videoController = ref.read(videoControllerProvider);

    if (videoController.currentState == stateSleeping) {
      // Wake up the pet to idle state
      ref.read(videoControllerProvider.notifier).wakeUpFromSleep();

      // Show wake up thought bubble
      // ref.read(thoughtBubbleProvider.notifier).state = "Good morning! 🌞";
      // Future.delayed(const Duration(seconds: 2), () {
      //   if (ref.read(thoughtBubbleProvider) == "Good morning! 🌞") {
      //     ref.read(thoughtBubbleProvider.notifier).state = null;
      //   }
      // });
    }
  }

  // Handle homescreen tap - wake pet to idle state
  // Future<void> _handleHomescreenTap() async {
  //   ref.read(showPetProvider.notifier).state = true;
  //   ref.read(showHomescreenProvider.notifier).state = false;
  //   ref.read(hasMicBeenTappedProvider.notifier).state = true;
  //   final videoController = ref.read(videoControllerProvider);
  //   if (videoController.currentState == stateSleeping) {
  //     _handleWakeUpPet();
  //   } else {
  //     ref.read(videoControllerProvider.notifier).updatePetState(stateIdle);
  //   }
  // }

  Future<void> _deleteCustomBackground(String currentImage) async {
    final res = ref.read(resourceProvider);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: res.themes.paleGrey,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "Delete Background",
              style: AppTextStyle().commonTextStyle(
                fontSize: 18,
                appFontStyle: AppFontStyle.bold,
                textColor: res.themes.blackPure,
              ),
            ),
            GestureDetector(
              onTap: () => Navigator.pop(context, false),
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.05),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.close,
                  size: 18,
                  color: Color(0xFF666666),
                ),
              ),
            ),
          ],
        ),
        contentPadding: const EdgeInsets.fromLTRB(22, 14, 22, 0),
        content: Text(
          "Are you sure you want to delete this custom background image?",
          style: AppTextStyle().commonTextStyle(textColor: res.themes.black120),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 20, 16, 14),
        actions: [
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => Navigator.pop(context, false),
                  child: Container(
                    height: 45,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: const Color(0xFFE5E5E5),
                        width: 1.5,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        "Cancel",
                        style: AppTextStyle().commonTextStyle(
                          textColor: res.themes.blackPure,
                          appFontStyle: AppFontStyle.medium,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: () => Navigator.pop(context, true),
                  child: Container(
                    height: 45,
                    decoration: BoxDecoration(
                      gradient: res.themes.buttonGradient,
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFD7A86E).withValues(alpha: 0.3),
                          blurRadius: 6,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        "Delete",
                        style: AppTextStyle().commonTextStyle(
                          textColor: res.themes.blackPure,
                          appFontStyle: AppFontStyle.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    await deleteCustomBg(currentImage);
  }

  Future<void> deleteCustomBg(String currentImage) async {
    try {
      final backgroundNotifier = ref.read(useBackgroundImageProvider.notifier);
      final customBgService = ref.read(customBackgroundServiceProvider);
      await customBgService.removeCustomBackgroundByPath(currentImage);
      await backgroundNotifier.loadBackgroundImagesFromStorage(ref);
      backgroundNotifier.jumpToIndex(0);
      final file = File(currentImage);
      if (await file.exists()) {
        await file.delete();
      }
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Custom background deleted successfully!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      log('Error deleting custom background: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to delete custom background'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 2),
          ),
        );
      }
    }
  }

  final GlobalKey _screenshotKey = GlobalKey();

  Future<Uint8List?> _captureScreenshot(String rewardType) async {
    try {
      await Future.delayed(const Duration(milliseconds: 100));

      RenderRepaintBoundary boundary =
          _screenshotKey.currentContext!.findRenderObject()
              as RenderRepaintBoundary;

      ui.Image image = await boundary.toImage(pixelRatio: 2.0);
      ByteData? byteData = await image.toByteData(
        format: ui.ImageByteFormat.png,
      );
      return byteData?.buffer.asUint8List();
    } catch (e) {
      log('Error capturing screenshot: $e');
      return null;
    }
  }

  Widget kitchenScreenShotContent(
    double screenWidth,
    double screenHeight,
    String livingRoomImagePath,
  ) {
    return Positioned(
      top: -10000,
      left: (screenWidth - screenHeight * 0.33) / 2,
      child: RepaintBoundary(
        key: _screenshotKey,
        child: Container(
          width: screenHeight * 0.33,
          height: screenHeight * 0.33,
          clipBehavior: Clip.hardEdge,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(0)),
          child: Stack(
            children: [
              Positioned.fill(
                child: Image.asset(
                  ref.read(videoControllerProvider.notifier).randomRewardBg(),
                  // 'assets/backgrounds/rewards.png',
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(color: const Color(0xFFF5E1C0));
                  },
                ),
              ),
              // Positioned.fill(child: AppImageHelper.buildImage(imagePath)),
              Positioned.fill(
                child: AppImageHelper.buildImage(
                  ref.read(videoControllerProvider.notifier).randomImage(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> showMilestoneDialog(AchievementModel achievement) async {
    if (!isAppInForeground || !mounted) {
      return;
    }
    try {
      final screenshotBytes = await _captureScreenshot(
        achievement.achievementData?.forTask ?? 'food',
      );

      if (screenshotBytes == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to capture screenshot'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      final directory = await getTemporaryDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final filePath = '${directory.path}/pet_memory_$timestamp.png';
      final imageFile = File(filePath);
      await imageFile.writeAsBytes(screenshotBytes);

      final image = await decodeImageFromList(screenshotBytes);
      final aspectRatio = image.width / image.height;
      image.dispose();

      final category = FrameSelector.getAspectRatioCategory(aspectRatio);
      final allFrames = ref.read(memoryFrameProvider);
      final countForThisAspectRatio =
          FrameSelector.countFramesWithSameAspectRatio(allFrames, category);

      final frameConfig = FrameSelector.selectFrameByCount(
        aspectRatio,
        countForThisAspectRatio,
      );

      final service = ref.read(sharedPreferencesServiceProvider);
      final userId = await service.getUserId();
      final petId = await service.getPetId();
      final frameId = DateTime.now().millisecondsSinceEpoch.toString();

      final memoryFrame = MemoryFrameModel(
        id: frameId,
        title: achievement.achievementData?.name ?? '',
        imagePath: imageFile.path,
        framePath: frameConfig.framePath,
        memoryFrameType: frameConfig.frameType.name,
        shares: 0,
        imageId: userId,
        petId: petId,
        IsFromApp: true,
        createdAt: DateTime.now(),
      );

      markAsReadRewardsApi(achievement.id.toString());

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context1) => MilestoneDialog(
          achievementModel: achievement,
          onCamera: () async {
            isDialogOpen = false;
            shownAchievementIds.clear();
            setState(() {});
            checkAndShowRewards();
          },
          onClose: () {
            isDialogOpen = false;
            shownAchievementIds.clear();
            setState(() {});
            checkAndShowRewards();
            Navigator.of(context).pop();
          },
          memoryFrame: memoryFrame,
          mealCount: 10,
          onGoToMemoryWall: () async {
            Navigator.of(context).pop();
            ref
                .read(videoScreenActivityProvider.notifier)
                .notifyChanges(
                  ActivityModel(
                    petCurrentState: PetActivityEnum.memoryWall,
                    previousPetState: PetActivityEnum.uploadImage,
                  ),
                );
          },
        ),
      ).then((value) {
        log('===value===');
      });
    } catch (e) {
      log('Error creating memory: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Server Error, Please try again'),
          backgroundColor: Colors.red,
        ),
      );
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

  void _showPetSleepingMessage() {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("Your pet is sleeping. Please awake your pet first!"),
        backgroundColor: Colors.orange,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final backgroundState = ref.watch(useBackgroundImageProvider);

    if (backgroundState.isLoadingFromStorage) {
      return Scaffold(
        backgroundColor: _res.themes.appbarColor,
        body: Center(child: CircularProgressIndicator(color: Colors.brown)),
      );
    }

    final backgroundNotifier = ref.watch(useBackgroundImageProvider.notifier);
    final videoController = ref.watch(videoControllerProvider);
    final thoughtBubble = ref.watch(thoughtBubbleProvider);
    final showPet = ref.read(showPetProvider);
    // Remove: final showHomescreen = ref.read(showHomescreenProvider);
    final currentImage = backgroundState.currentImage;
    final showUploadBox =
        backgroundState.isLast && showPet && backgroundState.canAddMoreImages;
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;
    final petName = "your pet";
    final isPetSleeping = videoController.currentState == stateSleeping;
    final isTablet = MediaQuery.of(context).size.shortestSide >= 600;
    return Scaffold(
      body: Stack(
        children: [
          if (!showUploadBox && currentImage != null)
            Positioned.fill(
              child: AppImageHelper.buildImage(
                currentImage,
                boxFit: BoxFit.cover,
              ),
            )
          else if (!showUploadBox)
            Container(
              width: double.infinity,
              height: double.infinity,
              color: const Color(0xFFF5E1C0),
            ),

          if (!showUploadBox && currentImage != null)
            Positioned.fill(
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 0.0, sigmaY: 0.0),
                child: Container(color: Colors.transparent),
              ),
            ),

          if (showUploadBox)
            Center(
              child: Image.asset(
                width: double.infinity,
                height: double.infinity,
                "assets/backgrounds/upload_bg.png",
                fit: BoxFit.cover,
              ),
            ),

          if (showUploadBox)
            Positioned.fill(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [UploadBox()],
              ),
            ),

          // Mic + Alert row - Always visible
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  // AppShowcase.commonShowcase(
                  //   context: context,
                  //   ref: ref,
                  //   showcaseKey: _micButtonKey,
                  //   title: 'Talk to $petName',
                  //   description:
                  //       'Tap the mic button and say "Hi $petName" to talk to your pet! Your pet will listen and respond.',
                  //   targetShapeBorder: const CircleBorder(),
                  //   targetBorderRadius: const BorderRadius.all(
                  //     Radius.circular(50),
                  //   ),
                  //   onBarrierClick: () async {
                  //     final showcaseState = ref.watch(showcaseFlowProvider);
                  //     final showcaseManager = ref.read(
                  //       showcaseFlowProvider.notifier,
                  //     );
                  //
                  //     if (showcaseState.isShowcaseRunning &&
                  //         _micShowcaseShown) {
                  //       try {
                  //         ShowcaseView.get().dismiss();
                  //         await showcaseManager.completeMicButtonShowcase();
                  //         log(
                  //           "Mic button showcase completed via barrier click",
                  //         );
                  //         _micShowcaseShown = false;
                  //         await Future.delayed(
                  //           const Duration(milliseconds: 300),
                  //         );
                  //         _handleHomescreenTap();
                  //         await Future.delayed(
                  //           const Duration(milliseconds: 500),
                  //         );
                  //         await _showPetInteractionShowcase();
                  //       } catch (e) {
                  //         log("Error dismissing showcase: $e");
                  //       }
                  //     }
                  //   },
                  //   onSkip: () async {
                  //     log("Mic button showcase skipped");
                  //     ShowcaseView.get().dismiss();
                  //     final showcaseManager = ref.read(
                  //       showcaseFlowProvider.notifier,
                  //     );
                  //     await showcaseManager.completeMicButtonShowcase();
                  //     setState(() => _micShowcaseShown = false);
                  //     log("Mic button showcase skipped and completed");
                  //   },
                  //   onNext: () async {
                  //     log("Mic button showcase next tapped");
                  //     ShowcaseView.get().dismiss();
                  //     final showcaseManager = ref.read(
                  //       showcaseFlowProvider.notifier,
                  //     );
                  //     await showcaseManager.completeMicButtonShowcase();
                  //     _micShowcaseShown = false;
                  //     await Future.delayed(
                  //       const Duration(milliseconds: 300),
                  //     );
                  //     _handleHomescreenTap();
                  //     await Future.delayed(
                  //       const Duration(milliseconds: 500),
                  //     );
                  //     await _showPetInteractionShowcase();
                  //     log("Mic button showcase completed via next button");
                  //   },
                  //   child: Container(
                  //     decoration: BoxDecoration(
                  //       shape: BoxShape.circle,
                  //       color: _isListening
                  //           ? Colors.red.withValues(alpha: .85)
                  //           : Colors.white,
                  //       border: _isListening
                  //           ? Border.all(color: Colors.red.shade800, width: 2.5)
                  //           : Border.all(color: Colors.white, width: 2.5),
                  //     ),
                  //     child: SizedBox(
                  //       height: 45,
                  //       width: 45,
                  //       child: IconButton(
                  //         icon: Icon(
                  //           Icons.mic,
                  //           size: 24,
                  //           color: _isListening ? Colors.white : Colors.black87,
                  //         ),
                  //         onPressed: () async {
                  //           final showcaseState = ref.watch(
                  //             showcaseFlowProvider,
                  //           );
                  //           final showcaseManager = ref.read(
                  //             showcaseFlowProvider.notifier,
                  //           );
                  //
                  //           if (showcaseState.isShowcaseRunning &&
                  //               _micShowcaseShown) {
                  //             try {
                  //               ShowcaseView.get().dismiss();
                  //               await showcaseManager
                  //                   .completeMicButtonShowcase();
                  //               _micShowcaseShown = false;
                  //               await Future.delayed(
                  //                 const Duration(milliseconds: 300),
                  //               );
                  //               _handleHomescreenTap();
                  //               await Future.delayed(
                  //                 const Duration(milliseconds: 500),
                  //               );
                  //               await _showPetInteractionShowcase();
                  //             } catch (e) {
                  //               log("Error dismissing showcase: $e");
                  //             }
                  //           } else {
                  //             _isListening
                  //                 ? _stopListening()
                  //                 : _startListening();
                  //           }
                  //         },
                  //       ),
                  //     ),
                  //   ),
                  // ),
                  AppShowcase.commonShowcase(
                    context: context,
                    ref: ref,
                    showcaseKey: _reminderButtonKey,
                    title: 'Set Reminders',
                    description:
                        'Tap here to set up reminders for you and your pet!',
                    targetShapeBorder: const CircleBorder(),
                    targetBorderRadius: const BorderRadius.all(
                      Radius.circular(50),
                    ),
                    disableBarrierInteraction: true,
                    onSkip: () async {
                      log("Reminder button showcase skipped");
                      ShowcaseView.get().dismiss();
                      final showcaseManager = ref.read(
                        showcaseFlowProvider.notifier,
                      );
                      showcaseManager.skipAllShowcases(context);
                      setState(() => _reminderShowcaseShown = false);
                      log("Reminder button showcase skipped and completed");
                    },
                    onNext: () async {
                      log("Reminder button showcase next tapped");
                      ShowcaseView.get().dismiss();
                      final showcaseManager = ref.read(
                        showcaseFlowProvider.notifier,
                      );
                      await showcaseManager.completeReminderButtonShowcase();
                      setState(() => _reminderShowcaseShown = false);
                      await Future.delayed(const Duration(milliseconds: 150));
                      if (mounted) {
                        await ref
                            .read(navigationServiceProvider)
                            .pushNamed(RoutePaths.scheduleScreen)
                            .then((value) async {
                              await _updateShowcaseAfterSchedule();
                              if (mounted) {
                                setState(() {});
                                widget.refresh!();
                              }
                            });
                      }
                      log("Reminder button showcase completed via next button");
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        border: Border.all(color: Colors.white, width: 2.5),
                      ),
                      child: SizedBox(
                        height: 45,
                        width: 45,
                        child: IconButton(
                          icon: const Icon(
                            Icons.alarm,
                            size: 24,
                            color: Colors.black,
                          ),
                          onPressed: () async {
                            final showcaseState = ref.read(
                              showcaseFlowProvider,
                            );
                            final showcaseManager = ref.read(
                              showcaseFlowProvider.notifier,
                            );

                            if (showcaseState.isShowcaseRunning &&
                                _reminderShowcaseShown) {
                              try {
                                ShowcaseView.get().dismiss();
                                await showcaseManager
                                    .completeReminderButtonShowcase();
                                log("Reminder button showcase completed");
                                _reminderShowcaseShown = false;
                                await Future.delayed(
                                  const Duration(milliseconds: 150),
                                );
                              } catch (e) {
                                log('Error dismissing showcase: $e');
                              }
                            }

                            if (mounted) {
                              await ref
                                  .read(navigationServiceProvider)
                                  .pushNamed(RoutePaths.scheduleScreen)
                                  .then((value) async {
                                    await _updateShowcaseAfterSchedule();
                                    if (mounted) {
                                      setState(() {});
                                      widget.refresh!();
                                    }
                                  });
                            }
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          kitchenScreenShotContent(
            screenWidth,
            screenHeight,
            _getKitchenImage(),
          ),
          // DELETE BUTTON - Hide when homescreen is shown
          FutureBuilder(
            future: ref
                .read(customBackgroundServiceProvider)
                .hasCustomBackground(currentImage ?? ""),
            builder: (context, snapshot) {
              if (snapshot.hasData && snapshot.data == true) {
                return Positioned(
                  top: 70,
                  right: 16,
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.2),
                          blurRadius: 8,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: IconButton(
                      icon: Icon(Icons.delete, size: 24, color: Colors.red),
                      onPressed: () =>
                          _deleteCustomBackground(currentImage ?? ""),
                    ),
                  ),
                );
              }
              return SizedBox.shrink();
            },
          ),

          if (!showUploadBox)
            Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 0),
                child: Stack(
                  alignment: Alignment.topCenter,
                  children: [
                    Positioned(
                      top: -120,
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 200),
                        opacity:
                            (thoughtBubble != null &&
                                    videoController.currentState ==
                                        stateIdle) &&
                                !ref.watch(sessionProvider).hasInteractedOnHome
                            ? 1.0
                            : 0.0,
                        curve: Curves.easeInOut,
                        child:
                            thoughtBubble != null &&
                                !ref.watch(sessionProvider).hasInteractedOnHome
                            ? ThoughtBubble(text: thoughtBubble)
                            : const SizedBox.shrink(),
                      ),
                    ),
                    if (videoController.currentState != stateSleeping)
                      AppShowcase.commonShowcase(
                        context: context,
                        ref: ref,
                        showcaseKey: _petInteractionKey,
                        title: 'Pet Interaction',
                        description:
                            'Tap on $petName to pet them! You can also double-tap for a surprise reaction. Try it now!',
                        targetShapeBorder: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        targetBorderRadius: BorderRadius.circular(20),
                        disableBarrierInteraction: true,
                        onSkip: () async {
                          log("Pet interaction showcase skipped");
                          ShowcaseView.get().dismiss();
                          final showcaseManager = ref.read(
                            showcaseFlowProvider.notifier,
                          );
                          await showcaseManager.completePetInteractionShowcase(
                            context,
                          );
                          setState(() => _petInteractionShowcaseShown = false);
                          log("Pet interaction showcase skipped and completed");
                        },
                        child: IntrinsicHeight(
                          child: GestureDetector(
                            onPanUpdate: (details) {
                              if (!isPetSleeping) {
                                final renderBox =
                                    context.findRenderObject() as RenderBox;
                                final localPosition = renderBox.globalToLocal(
                                  details.globalPosition,
                                );
                                final petSize = renderBox.size;
                                _handlePetting(localPosition, petSize);
                              }
                            },
                            onTapDown: (details) async {
                              final showcaseState = ref.watch(
                                showcaseFlowProvider,
                              );
                              final showcaseManager = ref.read(
                                showcaseFlowProvider.notifier,
                              );

                              if (showcaseState.isShowcaseRunning &&
                                  _petInteractionShowcaseShown) {
                                try {
                                  ShowcaseView.get().dismiss();
                                  await showcaseManager
                                      .completePetInteractionShowcase(context);
                                  _petInteractionShowcaseShown = false;
                                  await Future.delayed(
                                    const Duration(milliseconds: 150),
                                  );
                                } catch (e) {
                                  log("Error in pet interaction showcase: $e");
                                }
                              }

                              if (isPetSleeping) {
                                _handleWakeUpPet();
                              } else {
                                final renderBox =
                                    context.findRenderObject() as RenderBox?;
                                if (renderBox != null) {
                                  final localPosition = details.localPosition;
                                  final petSize = renderBox.size;
                                  _handlePetting(localPosition, petSize);
                                }
                              }
                            },
                            onDoubleTap: () {
                              if (!isPetSleeping) {
                                ref
                                    .read(videoControllerProvider.notifier)
                                    .makeSurprised();
                              }
                            },
                            child: isTablet
                                ? SizedBox(
                                    height:
                                        MediaQuery.of(context).size.height *
                                        0.5,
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
                                              Animation<double> animation,
                                            ) {
                                              return FadeTransition(
                                                opacity: animation,
                                                child: child,
                                              );
                                            },
                                        child: KeyedSubtree(
                                          key: ValueKey(
                                            'home_pet_${videoController.currentGifPath}_${videoController.currentState}',
                                          ),
                                          child: AppImageHelper.buildImage(
                                            videoController.currentGifPath,
                                            boxFit: BoxFit.contain,
                                          ),
                                        ),
                                      ),
                                    ),
                                  )
                                : Center(
                                    child: AnimatedSwitcher(
                                      duration: const Duration(
                                        milliseconds: 150,
                                      ),
                                      switchInCurve: Curves.easeIn,
                                      switchOutCurve: Curves.easeOut,
                                      transitionBuilder:
                                          (
                                            Widget child,
                                            Animation<double> animation,
                                          ) {
                                            return FadeTransition(
                                              opacity: animation,
                                              child: child,
                                            );
                                          },
                                      child: KeyedSubtree(
                                        key: ValueKey(
                                          'home_pet_${videoController.currentGifPath}_${videoController.currentState}',
                                        ),
                                        child: AppImageHelper.buildImage(
                                          videoController.currentGifPath,
                                          boxFit: BoxFit.contain,
                                        ),
                                      ),
                                    ),
                                  ),
                          ),
                        ),
                      )
                    else
                      IntrinsicWidth(
                        child: GestureDetector(
                          onTap: () {
                            ref
                                .read(videoScreenActivityProvider.notifier)
                                .notifyChanges(
                                  ActivityModel(
                                    petCurrentState: PetActivityEnum.sleep,
                                    previousPetState:
                                        PetActivityEnum.uploadImage,
                                  ),
                                );
                          },
                          child: Container(
                            margin: EdgeInsets.symmetric(vertical: 30),
                            padding: EdgeInsets.symmetric(
                              vertical: 10,
                              horizontal: 15,
                            ),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [Color(0XFFE1C9A7), Color(0xFFC8A07A)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              // color: Color(0xffD8A677),
                              borderRadius: BorderRadius.circular(20),
                            ),

                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'Wake up the pet to petting.',
                                  style: AppTextStyle().commonTextStyle(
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
                  ],
                ),
              ),
            ),
          if (!ref.watch(sessionProvider).hasInteractedOnHome)
            Positioned(
              top: MediaQuery.of(context).size.height * 0.08,
              left: 0,
              right: 0,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 200),
                opacity:
                    (!showUploadBox &&
                        videoController.currentState == stateIdle)
                    ? 1.0
                    : 0.0,
                curve: Curves.easeInOut,
                child: Center(
                  child: GestureDetector(
                    onTap: () async {
                      final bubble = await MediaStorage.getPetThoughtBubble();
                      _handleThoughtBubbleAction(bubble?.action);
                    },
                    child: CloudBubble(
                      text: _showDynamicMessage && thoughtBubble != null
                          ? thoughtBubble
                          : "Tap to Pet",
                    ),
                  ),
                ),
              ),
            ),

          if (backgroundState.hasImages)
            Positioned(
              top: 225,
              left: 0,
              right: 0,
              child: Align(
                alignment: Alignment.topCenter,
                child: SwappingButtons(
                  leftCallback: () {
                    backgroundNotifier.previousImage();
                    setState(() {}); // Refresh UI
                  },
                  rightCallback: () {
                    backgroundNotifier.nextImage();
                    setState(() {}); // Refresh UI
                  },
                  showDeleteButton: false,
                  deleteCallback: () {
                    _deleteCustomBackground(currentImage ?? "");
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _handleThoughtBubbleAction(String? action) {
    if (action == null || action.isEmpty) {
      log('Thought bubble tapped with no action');
      return;
    }

    final sanitized = action.trim().toLowerCase();
    log('Thought bubble action received: $sanitized');

    final normalized = sanitized.replaceAll('naviagate', 'navigate');
    final navigateMatch = RegExp(r'navigate\(([^)]+)\)').firstMatch(normalized);
    if (navigateMatch == null) {
      log('Invalid action format: $sanitized');
      return;
    }

    final screenName = navigateMatch.group(1)?.trim().toLowerCase() ?? '';
    _navigateToScreen(screenName);
  }

  void _navigateToScreen(String screenName) {
    final navigationService = ref.read(navigationServiceProvider);

    switch (screenName) {
      case 'food':
        ref
            .read(videoScreenActivityProvider.notifier)
            .notifyChanges(
              ActivityModel(
                petCurrentState: PetActivityEnum.eat,
                previousPetState: PetActivityEnum.uploadImage,
              ),
            );
        break;

      case 'sleep':
        ref
            .read(videoScreenActivityProvider.notifier)
            .notifyChanges(
              ActivityModel(
                petCurrentState: PetActivityEnum.sleep,
                previousPetState: PetActivityEnum.uploadImage,
              ),
            );
        break;

      case 'home':
        navigationService.pushNamed(RoutePaths.homeScreen);
        break;

      case 'memories':
        ref
            .read(videoScreenActivityProvider.notifier)
            .notifyChanges(
              ActivityModel(
                petCurrentState: PetActivityEnum.memoryWall,
                previousPetState: PetActivityEnum.uploadImage,
              ),
            );
        break;

      case 'reminders':
        navigationService.pushNamed(RoutePaths.scheduleScreen).then((
          value,
        ) async {
          await _updateShowcaseAfterSchedule();
          if (mounted) {
            setState(() {});
            widget.refresh!();
          }
        });
        break;

      case 'chat':
        ref
            .read(videoScreenActivityProvider.notifier)
            .notifyChanges(
              ActivityModel(
                petCurrentState: PetActivityEnum.chat,
                previousPetState: PetActivityEnum.uploadImage,
              ),
            );
        break;

      default:
        log('Unknown screen name: $screenName');
        break;
    }
  }
}

class _AppLifecycleObserver extends WidgetsBindingObserver {
  final VoidCallback onResumed;
  final VoidCallback onPaused;
  final VoidCallback onInactive;
  final VoidCallback onDetached;

  _AppLifecycleObserver({
    required this.onResumed,
    required this.onPaused,
    required this.onInactive,
    required this.onDetached,
  });

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);

    switch (state) {
      case AppLifecycleState.resumed:
        onResumed();
        break;
      case AppLifecycleState.inactive:
        onInactive();
        break;
      case AppLifecycleState.paused:
        onPaused();
        break;
      case AppLifecycleState.detached:
        onDetached();
        break;
      case AppLifecycleState.hidden:
        onPaused();
        break;
    }
  }
}

class CloudBubble extends StatelessWidget {
  final String text;
  const CloudBubble({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: CloudPainter(color: const Color(0xFFFFE0B2)),
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.8,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
        ),
      ),
    );
  }
}

class CloudPainter extends CustomPainter {
  final Color color;
  CloudPainter({required this.color});
  @override
  void paint(Canvas canvas, Size size) {
    Paint paint = Paint();
    Path path = Path();

    // Path number 1

    paint.color = Color(0xffFFE3B4);
    path = Path();
    path.lineTo(size.width / 5, size.height * 0.13);
    path.cubicTo(
      size.width * 0.15,
      size.height * 0.02,
      size.width * 0.12,
      size.height * 0.07,
      size.width * 0.07,
      size.height * 0.13,
    );
    path.cubicTo(
      -0.02,
      size.height * 0.29,
      0,
      size.height * 0.65,
      size.width * 0.02,
      size.height * 0.76,
    );
    path.cubicTo(
      size.width * 0.03,
      size.height * 0.87,
      size.width * 0.09,
      size.height * 0.94,
      size.width * 0.11,
      size.height * 0.87,
    );
    path.cubicTo(
      size.width / 5,
      size.height * 1.02,
      size.width * 0.27,
      size.height,
      size.width / 3,
      size.height * 0.87,
    );
    path.cubicTo(
      size.width * 0.38,
      size.height * 1.05,
      size.width / 2,
      size.height * 1.03,
      size.width * 0.52,
      size.height * 0.87,
    );
    path.cubicTo(
      size.width * 0.56,
      size.height * 0.96,
      size.width * 0.6,
      size.height,
      size.width * 0.62,
      size.height * 0.87,
    );
    path.cubicTo(
      size.width * 0.69,
      size.height * 1.03,
      size.width * 0.79,
      size.height * 0.97,
      size.width * 0.83,
      size.height * 0.87,
    );
    path.cubicTo(
      size.width * 0.92,
      size.height * 0.94,
      size.width * 0.94,
      size.height * 0.76,
      size.width * 0.96,
      size.height * 0.76,
    );
    path.cubicTo(
      size.width * 1.02,
      size.height * 0.76,
      size.width * 1.02,
      size.height * 0.24,
      size.width * 0.93,
      size.height / 5,
    );
    path.cubicTo(
      size.width * 0.9,
      size.height * 0.1,
      size.width * 0.82,
      size.height * 0.02,
      size.width * 0.8,
      size.height * 0.13,
    );
    path.cubicTo(
      size.width * 0.66,
      -0.07,
      size.width * 0.62,
      -0.01,
      size.width * 0.54,
      size.height * 0.13,
    );
    path.cubicTo(
      size.width * 0.48,
      -0.02,
      size.width * 0.45,
      size.height * 0.06,
      size.width * 0.41,
      size.height * 0.13,
    );
    path.cubicTo(
      size.width * 0.3,
      -0.1,
      size.width * 0.24,
      size.height * 0.13,
      size.width / 5,
      size.height * 0.13,
    );
    path.cubicTo(
      size.width / 5,
      size.height * 0.13,
      size.width / 5,
      size.height * 0.13,
      size.width / 5,
      size.height * 0.13,
    );
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) {
    return true;
  }
}
