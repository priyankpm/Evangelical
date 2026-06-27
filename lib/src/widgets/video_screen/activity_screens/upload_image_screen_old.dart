
// import 'dart:async';
// import 'dart:developer';
// import 'dart:io';
// import 'dart:typed_data';
// import 'dart:ui' as ui;
//
// import 'package:flutter/cupertino.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
// import 'package:hooks_riverpod/hooks_riverpod.dart';
// import 'package:path_provider/path_provider.dart';
// import 'package:permission_handler/permission_handler.dart';
// import 'package:showcaseview/showcaseview.dart';
// import 'package:speech_to_text/speech_to_text.dart' as stt;
// import 'package:whiskers_flutter_app/src/enum/pet_activity_enum.dart';
// import 'package:whiskers_flutter_app/src/logger/log_handler.dart';
// import 'package:whiskers_flutter_app/src/models/achievement_model.dart';
// import 'package:whiskers_flutter_app/src/models/activity_model.dart';
// import 'package:whiskers_flutter_app/src/models/memory_frame_model.dart';
// import 'package:whiskers_flutter_app/src/provider.dart' hide PetState;
// import 'package:whiskers_flutter_app/src/provider/providers.dart';
// import 'package:whiskers_flutter_app/src/services/supabase_service.dart';
// import 'package:whiskers_flutter_app/src/styles/resources.dart';
// import 'package:whiskers_flutter_app/src/styles/utils/app_styles.dart';
// import 'package:whiskers_flutter_app/src/util/app_image_helper.dart';
// import 'package:whiskers_flutter_app/src/viewmodel/data_sync/media_storage.dart';
// import 'package:whiskers_flutter_app/src/widgets/common_widgets/New/ThoughtBubble.dart';
// import 'package:whiskers_flutter_app/src/widgets/common_widgets/New/rewards_dialog.dart';
// import 'package:whiskers_flutter_app/src/widgets/common_widgets/New/small_background_paws.dart';
// import 'package:whiskers_flutter_app/src/widgets/common_widgets/swapping_buttons.dart';
// import '../../../common_utility/route_paths.dart';
// import '../../../viewmodel/video/gif_controller.dart';
// import '../../common_widgets/dashed_border.dart';
// import 'memory_wall_screen.dart';
//
// class UploadImageScreen extends ConsumerStatefulWidget {
//   const UploadImageScreen({super.key});
//
//   @override
//   ConsumerState<UploadImageScreen> createState() => _UploadImageScreenState();
// }
//
// class _UploadImageScreenState extends ConsumerState<UploadImageScreen> {
//   final thoughtBubbleProvider = StateProvider<String?>((ref) => null);
//
//   // Show pet provider - controls whether pet is visible
//   final showPetProvider = StateProvider<bool>((ref) => false);
//
//   // Show homescreen provider - controls initial homescreen display
//   final showHomescreenProvider = StateProvider<bool>((ref) => true);
//
//   // Track if mic has been tapped to permanently hide sample background
//   final hasMicBeenTappedProvider = StateProvider<bool>((ref) => false);
//   late final Resources _res;
//   late stt.SpeechToText _speech;
//   bool _isListening = false;
//   String _lastRecognizedWords = '';
//   bool isDialogOpen = false;
//   Timer? rewardsTimer;
//   Set<int> shownAchievementIds = {};
//   bool isAppInForeground = true;
//   bool isCheckingRewards = false;
//   late _AppLifecycleObserver _lifecycleObserver;
//   bool _isInitialized = false;
//   final GlobalKey _reminderButtonKey = GlobalKey();
//   final GlobalKey _micButtonKey = GlobalKey();
//   final GlobalKey _petInteractionKey = GlobalKey();
//
//   bool _reminderShowcaseShown = false;
//   bool _micShowcaseShown = false;
//   bool _petInteractionShowcaseShown = false;
//
//   bool _hasAttemptedAutoListen = false;
//
//   Timer? dataSyncTimer;
//   bool isNeutralToNeutralDownloaded = false;
//   String? _lastSyncedThoughtBubbleMessage;
//   // Default images for fallback
//   final Map<int, String> _defaultImages = {
//     0:livingRoomImage,
//     1:bedRoom,
//     2:kitchenImage,
//   };
//
//   // Bounding box for petting area (relative to pet size)
//   final Rect _pettingBounds = const Rect.fromLTWH(-0.3, -0.3, 1.6, 1.6);
//
//   @override
//   void initState() {
//     super.initState();
//     _checkSharedPreferencesStorage();
//     _res = ref.read(resourceProvider);
//     // ref.read(personalityProvider.notifier).updateStage(context, "stage-7");
//
//     _speech = stt.SpeechToText();
//     _lifecycleObserver = _AppLifecycleObserver(
//       onResumed: () {
//         isAppInForeground = true;
//         checkAndShowRewards();
//       },
//       onPaused: () => isAppInForeground = false,
//       onInactive: () => isAppInForeground = false,
//       onDetached: () => isAppInForeground = false,
//     );
//     _initializeAppState();
//   }
//
//   Future<void> _initializeAppState() async {
//     try {
//       // Reset stateful providers to ensure homescreen flow always starts at window view
//       ref.read(showPetProvider.notifier).state = false;
//       ref.read(showHomescreenProvider.notifier).state = true;
//       ref.read(hasMicBeenTappedProvider.notifier).state = false;
//
//       await _loadBackgroundImagesFromStorage();
//       await _loadSyncedThoughtBubble();
//       WidgetsBinding.instance.addPostFrameCallback((_) async {
//         await _checkAndShowReminderShowcase();
//         await _checkAndShowMicShowcases();
//         _setupPetState();
//       });
//     } catch (e) {
//       log('Error initializing app state: $e');
//     }
//   }
//
//   Future<void> _checkAndShowMicShowcases() async {
//     final showcaseManager = ref.read(showcaseFlowProvider.notifier);
//     await Future.delayed(const Duration(milliseconds: 800));
//     if (showcaseManager.shouldShowMicButtonShowcase() && !_micShowcaseShown) {
//       if (mounted) {
//         _micShowcaseShown = true;
//         showcaseManager.setShowcaseRunning(true);
//         ShowcaseView.get().startShowCase([_micButtonKey]);
//       }
//     }
//   }
//
//   Future<void> _showPetInteractionShowcase() async {
//     final showcaseManager = ref.read(showcaseFlowProvider.notifier);
//
//     if (showcaseManager.shouldShowPetInteractionShowcase() &&
//         !_petInteractionShowcaseShown) {
//       await Future.delayed(const Duration(milliseconds: 500));
//
//       if (mounted) {
//         _petInteractionShowcaseShown = true;
//         showcaseManager.setShowcaseRunning(true);
//         ShowcaseView.get().startShowCase([_petInteractionKey]);
//       }
//     }
//   }
//
//   Future<void> _checkAndShowReminderShowcase() async {
//     final showcaseManager = ref.read(showcaseFlowProvider.notifier);
//
//     if (showcaseManager.shouldShowReminderButtonShowcase() &&
//         !_reminderShowcaseShown) {
//       await Future.delayed(const Duration(milliseconds: 500));
//
//       if (mounted) {
//         _reminderShowcaseShown = true;
//         showcaseManager.setShowcaseRunning(true);
//         ShowcaseView.get().startShowCase([_reminderButtonKey]);
//       }
//     }
//   }
//
//   // Setup pet state after backgrounds are loaded
//   void _setupPetState() {
//     final videoController = ref.read(videoControllerProvider);
//     // Set current screen to 'home'
//     ref.read(videoControllerProvider.notifier).updateCurrentScreen('home');
//
//     // Check if pet is sleeping - if so, show pet immediately
//     if (videoController.currentState == PetState.sleeping) {
//       ref.read(showPetProvider.notifier).state = true;
//       ref.read(showHomescreenProvider.notifier).state = false;
//       ref.read(hasMicBeenTappedProvider.notifier).state = true;
//     } else {
//       // For non-sleeping pets, check if we should show homescreen or background
//       final hasMicBeenTapped = ref.read(hasMicBeenTappedProvider);
//
//       if (!hasMicBeenTapped) {
//         ref.read(showPetProvider.notifier).state = false;
//         ref.read(showHomescreenProvider.notifier).state = true;
//       } else {
//         ref.read(showPetProvider.notifier).state = true;
//         ref.read(showHomescreenProvider.notifier).state = false;
//       }
//     }
//     WidgetsBinding.instance.addObserver(_lifecycleObserver);
//
//     WidgetsBinding.instance.addPostFrameCallback((_) {
//       ref.read(videoControllerProvider.notifier).updateCurrentScreen('home');
//       if (!_isListening && !_hasAttemptedAutoListen) {
//         _hasAttemptedAutoListen = true;
//         _startListening(isAutoStart: true);
//       }
//     });
//
//     _startPeriodicRewardsCheck();
//     WidgetsBinding.instance.addPostFrameCallback((_) async {
//       await _checkAndShowReminderShowcase();
//     });
//   }
//
//   @override
//   void dispose() {
//     rewardsTimer?.cancel();
//     rewardsTimer = null;
//     isCheckingRewards = false;
//     dataSyncTimer?.cancel();
//     dataSyncTimer = null;
//     WidgetsBinding.instance.removeObserver(_lifecycleObserver);
//     super.dispose();
//   }
//
//   /// Start checking for rewards every 1 minute
//   void _startPeriodicRewardsCheck() {
//     if (isAppInForeground) {
//       checkAndShowRewards();
//     }
//
//     rewardsTimer = Timer.periodic(const Duration(minutes: 1), (timer) {
//       if (isAppInForeground && !isCheckingRewards) {
//         checkAndShowRewards();
//       } else {
//         log("Skipping rewards check - App in background or already checking");
//       }
//     });
//   }
//
//   Future<void> checkAndShowRewards() async {
//     if (isCheckingRewards) {
//       return;
//     }
//     if (isDialogOpen) {
//       return;
//     }
//
//     if (!isAppInForeground || !mounted) {
//       return;
//     }
//
//     final connectivityState = ref.watch(connectivityProvider);
//     final hasInternet = connectivityState.isConnected ?? false;
//     final isInitialized = connectivityState.isInitialised ?? false;
//
//     if (isInitialized && !hasInternet) {
//       return;
//     }
//
//     isCheckingRewards = true;
//
//     try {
//       final service = ref.read(supabaseServiceProvider);
//       final response = await service.get(context, functionName: 'rewards');
//       if (!isAppInForeground || !mounted) {
//         return;
//       }
//
//       if (response != null &&
//           response['data'] != null &&
//           response['data'] is List &&
//           (response['data'] as List).isNotEmpty) {
//         final List<dynamic> rewardsData = response['data'];
//
//         final newAchievements = rewardsData.where((data) {
//           final achievement = AchievementModel.fromJson(data);
//           return !shownAchievementIds.contains(achievement.id);
//         }).toList();
//
//         if (newAchievements.isNotEmpty && isAppInForeground && mounted) {
//           for (var data in newAchievements) {
//             final achievement = AchievementModel.fromJson(data);
//             shownAchievementIds.add(achievement.id ?? 0);
//
//             if (isAppInForeground && mounted) {
//               await showMilestoneDialog(achievement);
//               isDialogOpen = true;
//               setState(() {});
//               break;
//             } else {
//               break;
//             }
//           }
//         }
//       }
//     } catch (e) {
//       log("Error checking rewards: $e");
//     } finally {
//       isCheckingRewards = false;
//       log("Rewards check completed at ${DateTime.now()}");
//     }
//   }
//
//   Future<void> markAsReadRewardsApi(String rewardId) async {
//     final supabaseService = ref.read(supabaseServiceProvider);
//     final _ = await supabaseService.post(
//       context,
//       functionName: 'rewards/$rewardId',
//     );
//   }
//
//   Future<void> _checkSharedPreferencesStorage() async {
//     _isInitialized = true;
//     if (mounted) setState(() {});
//   }
//
//   Future<void> _loadBackgroundImagesFromStorage() async {
//     try {
//       final prefsService = ref.read(sharedPreferencesServiceProvider);
//       final storedImages = await prefsService.getBackgroundImages();
//
//       if (storedImages != null && storedImages.isNotEmpty) {
//         // Create final image list - use uploaded files or default images
//         final List<String> finalImagePaths = [];
//
//         for (int i = 0; i < 3; i++) {
//           if (i < storedImages.length && storedImages[i] != null) {
//             final image = storedImages[i]!;
//             final exists = await image.exists();
//             if (exists) {
//               finalImagePaths.add(image.path);
//             } else {
//               // File doesn't exist, use default
//               finalImagePaths.add(_defaultImages[i]!);
//             }
//           } else {
//             // No uploaded image for this index, use default
//             finalImagePaths.add(_defaultImages[i]!);
//           }
//         }
//
//         final backgroundNotifier = ref.read(
//           useBackgroundImageProvider.notifier,
//         );
//         await backgroundNotifier.setBackgroundImages(finalImagePaths);
//
//         log('=== INITIAL LOAD COMPLETE ===');
//         log('Loaded ${finalImagePaths.length} images:');
//         for (int i = 0; i < finalImagePaths.length; i++) {
//           log("  Image $i: ${finalImagePaths[i]}");
//         }
//
//         if (mounted) {
//           setState(() {}); // Refresh UI
//         }
//       } else {
//         log('No images found in SharedPreferences - using all defaults');
//         // Set all default images
//         final backgroundNotifier = ref.read(
//           useBackgroundImageProvider.notifier,
//         );
//         final defaultPaths = _defaultImages.values.toList();
//         await backgroundNotifier.setBackgroundImages(defaultPaths);
//
//         log('=== ALL DEFAULTS SET ===');
//         for (int i = 0; i < defaultPaths.length; i++) {
//           log("  Image $i: ${defaultPaths[i]} (DEFAULT)");
//         }
//
//         if (mounted) {
//           setState(() {});
//         }
//       }
//     } catch (e) {
//       log('Error loading background images: $e');
//     }
//   }
//
//   Future<void> _loadSyncedThoughtBubble({bool force = false}) async {
//     try {
//       final bubble = await MediaStorage.getPetThoughtBubble();
//       if (!mounted) return;
//
//       if (bubble != null && bubble.hasMessage) {
//         final currentMessage = ref.read(thoughtBubbleProvider);
//         final shouldUpdate =
//             force ||
//             currentMessage == null ||
//             currentMessage.isEmpty ||
//             currentMessage == _lastSyncedThoughtBubbleMessage;
//
//         if (shouldUpdate) {
//           ref.read(thoughtBubbleProvider.notifier).state = bubble.message;
//           _lastSyncedThoughtBubbleMessage = bubble.message;
//         }
//       } else if (force) {
//         ref.read(thoughtBubbleProvider.notifier).state = null;
//         _lastSyncedThoughtBubbleMessage = null;
//       }
//     } catch (e) {
//       log('Error loading synced thought bubble: $e');
//     }
//   }
//
//   void _startListening({bool isAutoStart = false}) async {
//     bool available = false;
//     try {
//       available = await _speech.initialize(
//         onStatus: (status) {
//           log('Speech status: $status');
//           if (!mounted) return;
//           if (status == 'notListening' ||
//               status == 'done' ||
//               status == 'stopped' ||
//               status == 'idle') {
//             setState(() => _isListening = false);
//           }
//         },
//       );
//     } catch (e) {
//       mlog.e('Error initializing speech recognition: $e');
//       if (e.toString().contains('permission') ||
//           e.toString().contains('denied') ||
//           !available) {
//         await _showPermissionDialog();
//         return;
//       }
//     }
//
//     if (available) {
//       setState(() => _isListening = true);
//       _speech
//           .listen(
//             listenFor: const Duration(minutes: 5),
//             onResult: (result) {
//               log(
//                 'result.recognizedWords:::::::::::${result.recognizedWords.isNotEmpty}',
//               );
//               log('_lastRecognizedWords:::::::::::$_lastRecognizedWords');
//               if (result.recognizedWords.isNotEmpty) {
//                 _lastRecognizedWords = result.recognizedWords;
//                 ref
//                     .read(videoControllerProvider.notifier)
//                     .updatePetState(PetState.idle);
//
//                 ref.read(showPetProvider.notifier).state = true;
//                 ref.read(showHomescreenProvider.notifier).state = false;
//                 ref.read(hasMicBeenTappedProvider.notifier).state = true;
//               }
//             },
//             pauseFor: const Duration(seconds: 3),
//             listenOptions: stt.SpeechListenOptions(
//               partialResults: false,
//               cancelOnError: false,
//               listenMode: stt.ListenMode.dictation,
//             ),
//             onSoundLevelChange: null,
//           )
//           .then((started) {
//             if (started != null) {
//               if (!started && mounted) {
//                 setState(() => _isListening = false);
//               }
//             }
//           });
//     } else {
//       await _showPermissionDialog();
//     }
//   }
//
//   Future<void> _showPermissionDialog() async {
//     if (!mounted) return;
//
//     final showcaseState = ref.watch(showcaseFlowProvider);
//     if (showcaseState.isShowcaseRunning) {
//       return;
//     }
//     showDialog(
//       context: context,
//       barrierDismissible: false,
//       builder: (BuildContext context) {
//         return AlertDialog(
//           backgroundColor: _res.themes.paleGrey,
//           shape: RoundedRectangleBorder(
//             borderRadius: BorderRadius.circular(16),
//           ),
//           title: Center(
//             child: Text(
//               'Microphone Permission',
//               style: AppTextStyle().commonTextStyle(
//                 fontSize: 18,
//                 appFontStyle: AppFontStyle.bold,
//                 textColor: _res.themes.blackPure,
//               ),
//             ),
//           ),
//           contentPadding: const EdgeInsets.all(24),
//           content: Text(
//             'Microphone permission was denied. Please open settings and grant permission to talk to your pet.',
//             style: AppTextStyle().commonTextStyle(
//               textColor: _res.themes.black120,
//             ),
//           ),
//           actionsPadding: const EdgeInsets.symmetric(
//             horizontal: 24,
//           ).copyWith(bottom: 24),
//           actions: [
//             Row(
//               children: [
//                 Expanded(
//                   child: GestureDetector(
//                     onTap: () => Navigator.pop(context),
//                     child: Container(
//                       height: 45,
//                       decoration: BoxDecoration(
//                         color: Colors.white,
//                         borderRadius: BorderRadius.circular(10),
//                         border: Border.all(
//                           color: const Color(0xFFE5E5E5),
//                           width: 1.5,
//                         ),
//                       ),
//                       child: Center(
//                         child: Text(
//                           'Cancel',
//                           style: AppTextStyle().commonTextStyle(
//                             textColor: _res.themes.blackPure,
//                             appFontStyle: AppFontStyle.medium,
//                           ),
//                         ),
//                       ),
//                     ),
//                   ),
//                 ),
//                 const SizedBox(width: 12),
//                 Expanded(
//                   child: GestureDetector(
//                     onTap: () async {
//                       Navigator.pop(context);
//                       await openAppSettings();
//                     },
//                     child: Container(
//                       height: 45,
//                       decoration: BoxDecoration(
//                         gradient: _res.themes.buttonGradient,
//                         borderRadius: BorderRadius.circular(10),
//                         boxShadow: [
//                           BoxShadow(
//                             color: const Color(
//                               0xFFD7A86E,
//                             ).withValues(alpha: 0.3),
//                             blurRadius: 6,
//                             offset: const Offset(0, 3),
//                           ),
//                         ],
//                       ),
//                       child: Center(
//                         child: Text(
//                           'Open Settings',
//                           style: AppTextStyle().commonTextStyle(
//                             textColor: _res.themes.blackPure,
//                             appFontStyle: AppFontStyle.bold,
//                           ),
//                         ),
//                       ),
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ],
//         );
//       },
//     );
//   }
//
//   void _stopListening() {
//     _speech.stop();
//     setState(() => _isListening = false);
//
//     // Return to idle state using video controller - pet will show natural/idle GIF
//     ref.read(videoControllerProvider.notifier).updatePetState(PetState.idle);
//
//     // ref.read(thoughtBubbleProvider.notifier).state = null;
//     // Keep pet visible even after stopping listening
//   }
//
//   // Check if touch is within petting bounds
//   bool _isWithinPettingBounds(Offset localPosition, Size petSize) {
//     final relativeX = localPosition.dx / petSize.width;
//     final relativeY = localPosition.dy / petSize.height;
//
//     return _pettingBounds.contains(Offset(relativeX, relativeY));
//   }
//
//   // Handle petting gestures
//   // void _handlePetting(Offset localPosition, Size petSize) {
//   //   if (_isWithinPettingBounds(localPosition, petSize)) {
//   //     // Use the video controller for petting state - pet will show petting GIF
//   //     ref.read(videoControllerProvider.notifier).handlePetting();
//   //
//   //     // Show happy thought bubble
//   //     // ref.read(thoughtBubbleProvider.notifier).state = "Purr... 😊";
//   //     // Future.delayed(const Duration(seconds: 2), () {
//   //     //   if (ref.read(thoughtBubbleProvider) == "Purr... 😊") {
//   //     //     ref.read(thoughtBubbleProvider.notifier).state = null;
//   //     //   }
//   //     // });
//   //   }
//   // }
//
//   void _handlePetting(Offset localPosition, Size petSize) {
//     if (_isWithinPettingBounds(localPosition, petSize)) {
//       final videoController = ref.read(videoControllerProvider);
//       final currentGifPath = videoController.currentGifPath;
//       try {
//         final pettingPath = ref
//             .read(videoControllerProvider.notifier)
//             .pettingImage();
//
//         if (pettingPath.isNotEmpty) {
//           final imageProvider = FileImage(File(pettingPath));
//           imageProvider.evict();
//         }
//         if (currentGifPath.startsWith('assets/')) {
//           AssetImage(currentGifPath).evict();
//         } else {
//           FileImage(File(currentGifPath)).evict();
//         }
//         PaintingBinding.instance.imageCache.clear();
//       } catch (e) {
//         log('Error clearing image cache: $e');
//       }
//       ref.read(videoControllerProvider.notifier).handlePetting();
//
//       // Show happy thought bubble
//       // ref.read(thoughtBubbleProvider.notifier).state = "Purr... 😊";
//       // Future.delayed(const Duration(seconds: 2), () {
//       //   if (ref.read(thoughtBubbleProvider) == "Purr... 😊") {
//       //     ref.read(thoughtBubbleProvider.notifier).state = null;
//       //   }
//       // });
//     }
//   }
//
//   // Handle waking up sleeping pet
//   void _handleWakeUpPet() {
//     final videoController = ref.read(videoControllerProvider);
//
//     if (videoController.currentState == PetState.sleeping) {
//       // Wake up the pet to idle state
//       ref.read(videoControllerProvider.notifier).wakeUpFromSleep();
//
//       // Show wake up thought bubble
//       // ref.read(thoughtBubbleProvider.notifier).state = "Good morning! 🌞";
//       // Future.delayed(const Duration(seconds: 2), () {
//       //   if (ref.read(thoughtBubbleProvider) == "Good morning! 🌞") {
//       //     ref.read(thoughtBubbleProvider.notifier).state = null;
//       //   }
//       // });
//     }
//   }
//
//   // Handle homescreen tap - wake pet to idle state
//   Future<void> _handleHomescreenTap() async {
//     ref.read(showPetProvider.notifier).state = true;
//     ref.read(showHomescreenProvider.notifier).state = false;
//     ref.read(hasMicBeenTappedProvider.notifier).state = true;
//
//     // If pet was sleeping, wake it up
//     final videoController = ref.read(videoControllerProvider);
//     if (videoController.currentState == PetState.sleeping) {
//       _handleWakeUpPet();
//     } else {
//       // Ensure pet is in idle state
//       ref.read(videoControllerProvider.notifier).updatePetState(PetState.idle);
//
//       // Show welcome thought bubble
//       // ref.read(thoughtBubbleProvider.notifier).state = "Hello! 👋";
//       // Future.delayed(const Duration(seconds: 2), () {
//       //   ref.read(thoughtBubbleProvider.notifier).state = null;
//       // });
//     }
//   }
//
//   void _deleteBackgroundImage() {
//     final backgroundNotifier = ref.read(useBackgroundImageProvider.notifier);
//     final backgroundState = ref.read(useBackgroundImageProvider);
//     final currentIndex = backgroundState.currentIndex;
//
//     if (currentIndex >= 0 && backgroundState.hasImages) {
//       showDialog(
//         context: context,
//         builder: (context) => AlertDialog(
//           title: const Text("Delete Background"),
//           content: const Text(
//             "Are you sure you want to remove this background image?",
//           ),
//           actions: [
//             TextButton(
//               onPressed: () => Navigator.pop(context),
//               child: const Text("Cancel"),
//             ),
//             TextButton(
//               onPressed: () {
//                 backgroundNotifier.removeImage(currentIndex);
//                 Navigator.pop(context);
//                 setState(() {}); // Refresh UI
//               },
//               child: const Text("Delete", style: TextStyle(color: Colors.red)),
//             ),
//           ],
//         ),
//       );
//     }
//   }
//
//   String? _getCurrentBackgroundImage() {
//     if (!_isInitialized) {
//       return null;
//     }
//
//     final backgroundState = ref.read(useBackgroundImageProvider);
//     final currentImage = backgroundState.currentImage;
//     final showPet = ref.read(showPetProvider);
//     final showHomescreen = ref.read(showHomescreenProvider);
//
//     if (backgroundState.isLast && showPet) {
//       return null;
//     }
//
//     if (showHomescreen) {
//       return "assets/samples/homescreen.jpeg";
//     }
//
//     // If we have a valid background image and pet is shown, use it
//     if (currentImage != null && showPet) {
//       if (!currentImage.startsWith('assets/')) {
//         final file = File(currentImage);
//         if (file.existsSync()) {
//           return currentImage;
//         } else {
//           return null;
//         }
//       } else {
//         return currentImage;
//       }
//     }
//     return null;
//   }
//
//   final GlobalKey _screenshotKey = GlobalKey();
//   final GlobalKey _screenshotSleepKey = GlobalKey();
//   final GlobalKey _screenshotChatKey = GlobalKey();
//
//   Future<Uint8List?> _captureScreenshot(String rewardType) async {
//     try {
//       await Future.delayed(const Duration(milliseconds: 100));
//       if (rewardType == 'food') {
//         RenderRepaintBoundary boundary =
//             _screenshotKey.currentContext!.findRenderObject()
//                 as RenderRepaintBoundary;
//
//         ui.Image image = await boundary.toImage(pixelRatio: 2.0);
//         ByteData? byteData = await image.toByteData(
//           format: ui.ImageByteFormat.png,
//         );
//         return byteData?.buffer.asUint8List();
//       } else if (rewardType == 'sleep') {
//         RenderRepaintBoundary boundary =
//             _screenshotSleepKey.currentContext!.findRenderObject()
//                 as RenderRepaintBoundary;
//
//         ui.Image image = await boundary.toImage(pixelRatio: 2.0);
//         ByteData? byteData = await image.toByteData(
//           format: ui.ImageByteFormat.png,
//         );
//         return byteData?.buffer.asUint8List();
//       } else if (rewardType == 'chat') {
//         RenderRepaintBoundary boundary =
//             _screenshotChatKey.currentContext!.findRenderObject()
//                 as RenderRepaintBoundary;
//
//         ui.Image image = await boundary.toImage(pixelRatio: 2.0);
//         ByteData? byteData = await image.toByteData(
//           format: ui.ImageByteFormat.png,
//         );
//         return byteData?.buffer.asUint8List();
//       } else {
//         RenderRepaintBoundary boundary =
//             _screenshotChatKey.currentContext!.findRenderObject()
//                 as RenderRepaintBoundary;
//
//         ui.Image image = await boundary.toImage(pixelRatio: 2.0);
//         ByteData? byteData = await image.toByteData(
//           format: ui.ImageByteFormat.png,
//         );
//         return byteData?.buffer.asUint8List();
//       }
//     } catch (e) {
//       log('Error capturing screenshot: $e');
//       return null;
//     }
//   }
//
//   Widget kitchenScreenShotContent(
//     double screenWidth,
//     double screenHeight,
//     String livingRoomImagePath,
//   ) {
//     return Positioned(
//       top: -10000,
//       left: (screenWidth - screenHeight * 0.33) / 2,
//       child: RepaintBoundary(
//         key: _screenshotKey,
//         child: Container(
//           width: screenHeight * 0.33,
//           height: screenHeight * 0.33,
//           clipBehavior: Clip.hardEdge,
//           decoration: BoxDecoration(borderRadius: BorderRadius.circular(0)),
//           child: Stack(
//             children: [
//               Positioned.fill(
//                 child: Image.asset(
//                   livingRoomImagePath,
//                   fit: BoxFit.cover,
//                   errorBuilder: (context, error, stackTrace) {
//                     return Container(color: const Color(0xFFF5E1C0));
//                   },
//                 ),
//               ),
//               Positioned.fill(child: Image.asset('assets/pet/cat_image.png')),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
//
//   Widget sleepScreenShotContent(
//     double screenWidth,
//     double screenHeight,
//     String livingRoomImagePath,
//   ) {
//     return Positioned(
//       top: -10000,
//       left: (screenWidth - screenHeight * 0.33) / 2,
//       child: RepaintBoundary(
//         key: _screenshotSleepKey,
//         child: Container(
//           width: screenHeight * 0.33,
//           height: screenHeight * 0.33,
//           clipBehavior: Clip.hardEdge,
//           decoration: BoxDecoration(borderRadius: BorderRadius.circular(0)),
//           child: Stack(
//             children: [
//               Positioned.fill(
//                 child: Image.asset(
//                   livingRoomImagePath,
//                   fit: BoxFit.cover,
//                   errorBuilder: (context, error, stackTrace) {
//                     return Container(color: const Color(0xFFF5E1C0));
//                   },
//                 ),
//               ),
//               Positioned.fill(child: Image.asset('assets/pet/cat_image.png')),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
//
//   Widget chatScreenShotContent(
//     double screenWidth,
//     double screenHeight,
//     String livingRoomImagePath,
//   ) {
//     return Positioned(
//       top: -10000,
//       left: (screenWidth - screenHeight * 0.33) / 2,
//       child: RepaintBoundary(
//         key: _screenshotChatKey,
//         child: Container(
//           width: screenHeight * 0.33,
//           height: screenHeight * 0.33,
//           clipBehavior: Clip.hardEdge,
//           decoration: BoxDecoration(borderRadius: BorderRadius.circular(0)),
//           child: Stack(
//             children: [
//               Positioned.fill(
//                 child: Image.asset(
//                   livingRoomImagePath,
//                   fit: BoxFit.cover,
//                   errorBuilder: (context, error, stackTrace) {
//                     return Container(color: const Color(0xFFF5E1C0));
//                   },
//                 ),
//               ),
//               Positioned.fill(child: Image.asset('assets/pet/cat_image.png')),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
//
//   Future<void> showMilestoneDialog(AchievementModel achievement) async {
//     if (!isAppInForeground || !mounted) {
//       return;
//     }
//     try {
//       final screenshotBytes = await _captureScreenshot(
//         achievement.achievementData?.forTask ?? 'food',
//       );
//
//       if (screenshotBytes == null) {
//         if (!mounted) return;
//         ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(
//             content: Text('Failed to capture screenshot'),
//             backgroundColor: Colors.red,
//           ),
//         );
//         return;
//       }
//
//       final directory = await getTemporaryDirectory();
//       final timestamp = DateTime.now().millisecondsSinceEpoch;
//       final filePath = '${directory.path}/pet_memory_$timestamp.png';
//       final imageFile = File(filePath);
//       await imageFile.writeAsBytes(screenshotBytes);
//
//       final image = await decodeImageFromList(screenshotBytes);
//       final aspectRatio = image.width / image.height;
//       image.dispose();
//
//       final category = FrameSelector.getAspectRatioCategory(aspectRatio);
//       final allFrames = ref.read(memoryFrameProvider);
//       final countForThisAspectRatio =
//           FrameSelector.countFramesWithSameAspectRatio(allFrames, category);
//
//       final frameConfig = FrameSelector.selectFrameByCount(
//         aspectRatio,
//         countForThisAspectRatio,
//       );
//
//       final service = ref.read(sharedPreferencesServiceProvider);
//       final userId = await service.getUserId();
//       final petId = await service.getPetId();
//       final frameId = DateTime.now().millisecondsSinceEpoch.toString();
//
//       final memoryFrame = MemoryFrameModel(
//         id: frameId,
//         title: achievement.achievementData?.name ?? '',
//         imagePath: imageFile.path,
//         framePath: frameConfig.framePath,
//         memoryFrameType: frameConfig.frameType.name,
//         shares: 0,
//         imageId: userId,
//         petId: petId,
//         IsFromApp: true,
//         createdAt: DateTime.now(),
//       );
//
//       markAsReadRewardsApi(achievement.id.toString());
//
//       showDialog(
//         context: context,
//         barrierDismissible: false,
//         builder: (context1) => MilestoneDialog(
//           achievementModel: achievement,
//           onCamera: () async {
//             isDialogOpen = false;
//             shownAchievementIds.clear();
//             setState(() {});
//             checkAndShowRewards();
//           },
//           onClose: () {
//             isDialogOpen = false;
//             shownAchievementIds.clear();
//             setState(() {});
//             checkAndShowRewards();
//             Navigator.of(context).pop();
//           },
//           memoryFrame: memoryFrame,
//           mealCount: 10,
//           onGoToMemoryWall: () async {
//             Navigator.of(context).pop();
//             ref
//                 .read(videoScreenActivityProvider.notifier)
//                 .notifyChanges(
//                   ActivityModel(
//                     petCurrentState: PetActivityEnum.memoryWall,
//                     previousPetState: PetActivityEnum.uploadImage,
//                   ),
//                 );
//           },
//         ),
//       ).then((value) {
//         log('===value===');
//       });
//     } catch (e) {
//       log('Error creating memory: $e');
//       if (!mounted) return;
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text('Failed to create memory: $e'),
//           backgroundColor: Colors.red,
//         ),
//       );
//     }
//   }
//
//   String _getKitchenImage() {
//     final backgroundState = ref.read(backgroundImageProvider);
//
//     if (backgroundState.isNotEmpty && backgroundState.length > 2) {
//       final kitchenImage = backgroundState[2];
//       final kitchenImagePath = kitchenImage.path;
//       if (!kitchenImagePath.startsWith('assets/')) {
//         final file = File(kitchenImagePath);
//         if (file.existsSync()) {
//           return kitchenImagePath;
//         }
//       } else {
//         return kitchenImagePath;
//       }
//     }
//
//     return _defaultImages[2]!;
//   }
//
//   String _getLivingRoomImage() {
//     final backgroundState = ref.read(backgroundImageProvider);
//
//     if (backgroundState.isNotEmpty) {
//       final livingRoomImagePath = backgroundState[0].path;
//
//       if (!livingRoomImagePath.startsWith('assets/')) {
//         final file = File(livingRoomImagePath);
//         if (file.existsSync()) {
//           return livingRoomImagePath;
//         }
//       } else {
//         return livingRoomImagePath;
//       }
//     }
//
//     return _defaultImages[0]!;
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final backgroundNotifier = ref.watch(useBackgroundImageProvider.notifier);
//     final backgroundState = ref.watch(useBackgroundImageProvider);
//     final currentImage = _getCurrentBackgroundImage();
//     final videoController = ref.watch(videoControllerProvider);
//     final thoughtBubble = ref.watch(thoughtBubbleProvider);
//     final showPet = ref.read(showPetProvider);
//     final showHomescreen = ref.read(showHomescreenProvider);
//
//     final showUploadBox = backgroundState.isLast && showPet;
//     final screenHeight = MediaQuery.of(context).size.height;
//     final screenWidth = MediaQuery.of(context).size.width;
//     final kitchenImagePath = _getKitchenImage();
//     final livingRoomImagePath = _getLivingRoomImage();
//     final petName = "your pet";
//     // Determine if we should show the pet
//     final shouldShowPet =
//         showPet || videoController.currentState == PetState.sleeping;
//
//     // Check if pet is sleeping
//     final isPetSleeping = videoController.currentState == PetState.sleeping;
//
//     return Scaffold(
//       body: Stack(
//         children: [
//           if (showUploadBox)
//             Container(
//               width: double.infinity,
//               height: double.infinity,
//               color: const Color(0xFFF5E1C0),
//             )
//           // 2. Homescreen - only when no interaction
//           else if (showHomescreen)
//             SizedBox(
//               width: double.infinity,
//               height: double.infinity,
//               child: AppImageHelper.buildImage(
//                 ref.read(videoControllerProvider.notifier).windowImage(),
//               ),
//             )
//           else if (currentImage != null)
//             SizedBox(
//               width: double.infinity,
//               height: double.infinity,
//               child: currentImage.startsWith('assets/')
//                   ? Image.asset(
//                       currentImage,
//                       fit: BoxFit.cover,
//                       errorBuilder: (context, error, stackTrace) {
//                         return Container(color: const Color(0xFFF5E1C0));
//                       },
//                     )
//                   : Image.file(
//                       File(currentImage),
//                       fit: BoxFit.fill,
//                       errorBuilder: (context, error, stackTrace) {
//                         return Container(color: const Color(0xFFF5E1C0));
//                       },
//                     ),
//             )
//           else
//             Container(
//               width: double.infinity,
//               height: double.infinity,
//               color: const Color(0xFFF5E1C0),
//             ),
//
//           if (showHomescreen)
//             Positioned.fill(
//               child: GestureDetector(
//                 onTap: _handleHomescreenTap,
//                 child: Container(color: Colors.transparent),
//               ),
//             ),
//
//           // Upload box - Hide when homescreen is shown
//           if (showUploadBox)
//             Positioned.fill(
//               child: SmallBackgroundPaws(
//                 child: SizedBox(
//                   height: MediaQuery.of(context).size.height,
//                   // color: Color(0xff5B001A).withValues(alpha: 0.10),
//                   child: Row(
//                     mainAxisAlignment: MainAxisAlignment.center,
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [UploadBox()],
//                   ),
//                 ),
//               ),
//             ),
//
//           // Mic + Alert row - Always visible
//           SafeArea(
//             child: Padding(
//               padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
//               child: Row(
//                 mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                 children: [
//                   Showcase(
//                     onBarrierClick: () async {
//                       final showcaseState = ref.watch(showcaseFlowProvider);
//
//                       final showcaseManager = ref.read(
//                         showcaseFlowProvider.notifier,
//                       );
//
//                       if (showcaseState.isShowcaseRunning &&
//                           _micShowcaseShown) {
//                         try {
//                           ShowcaseView.get().dismiss();
//                           await showcaseManager.completeMicButtonShowcase();
//                           _micShowcaseShown = false;
//                           await Future.delayed(
//                             const Duration(milliseconds: 300),
//                           );
//                           _handleHomescreenTap();
//                           await Future.delayed(
//                             const Duration(milliseconds: 500),
//                           );
//                           await _showPetInteractionShowcase();
//                         } catch (e) {
//                           log("Error dismissing showcase: $e");
//                         }
//                       }
//                     },
//                     key: _micButtonKey,
//                     title: 'Talk to $petName',
//                     description:
//                         'Tap the mic button and say "Hi $petName" to talk to your pet! Your pet will listen and respond.',
//                     targetShapeBorder: const CircleBorder(),
//                     tooltipBackgroundColor: const Color(0xFFFFD288),
//                     textColor: CupertinoColors.white,
//                     targetBorderRadius: const BorderRadius.all(
//                       Radius.circular(50),
//                     ),
//                     overlayColor: CupertinoColors.black,
//                     overlayOpacity: 0.85,
//                     titlePadding: const EdgeInsets.only(bottom: 10),
//                     disableDefaultTargetGestures: true,
//                     disableMovingAnimation: true,
//                     titleAlignment: AlignmentGeometry.centerLeft,
//                     titleTextStyle: AppTextStyle().commonTextStyle(
//                       fontSize: 16,
//                       appFontStyle: AppFontStyle.bold,
//                     ),
//                     descTextStyle: AppTextStyle().commonTextStyle(
//                       fontSize: 14,
//                       appFontStyle: AppFontStyle.medium,
//                     ),
//                     tooltipPadding: const EdgeInsets.all(16),
//                     child: Container(
//                       decoration: BoxDecoration(
//                         shape: BoxShape.circle,
//                         color: _isListening
//                             ? Colors.red.withValues(alpha: .85)
//                             : Colors.white,
//                         border: _isListening
//                             ? Border.all(color: Colors.red.shade800, width: 2.5)
//                             : Border.all(color: Colors.white, width: 2.5),
//                       ),
//                       child: SizedBox(
//                         height: 45,
//                         width: 45,
//                         child: IconButton(
//                           icon: Icon(
//                             Icons.mic,
//                             size: 24,
//                             color: _isListening ? Colors.white : Colors.black87,
//                           ),
//                           onPressed: () async {
//                             final showcaseState = ref.watch(
//                               showcaseFlowProvider,
//                             );
//
//                             final showcaseManager = ref.read(
//                               showcaseFlowProvider.notifier,
//                             );
//
//                             if (showcaseState.isShowcaseRunning &&
//                                 _micShowcaseShown) {
//                               try {
//                                 ShowcaseView.get().dismiss();
//                                 await showcaseManager
//                                     .completeMicButtonShowcase();
//                                 log("Mic button showcase completed");
//                                 _micShowcaseShown = false;
//                                 await Future.delayed(
//                                   const Duration(milliseconds: 300),
//                                 );
//                                 if (!_isListening) {
//                                   _startListening();
//                                 }
//                               } catch (e) {
//                                 log("Error dismissing showcase: $e");
//                               }
//                             } else {
//                               _isListening
//                                   ? _stopListening()
//                                   : _startListening();
//                             }
//                           },
//                         ),
//                       ),
//                     ),
//                   ),
//
//                   // Alert button
//                   Showcase(
//                     key: _reminderButtonKey,
//                     title: 'Set Reminders',
//                     description:
//                         'Tap here to set up reminders for you and your pet!',
//                     targetShapeBorder: const CircleBorder(),
//                     tooltipBackgroundColor: const Color(0xFFFFD288),
//                     textColor: CupertinoColors.white,
//                     targetBorderRadius: const BorderRadius.all(
//                       Radius.circular(50),
//                     ),
//                     overlayColor: CupertinoColors.black,
//                     overlayOpacity: 0.85,
//                     titlePadding: const EdgeInsets.only(bottom: 10),
//                     disableDefaultTargetGestures: true,
//                     disableMovingAnimation: true,
//                     disableBarrierInteraction: true,
//                     titleAlignment: AlignmentGeometry.centerLeft,
//                     titleTextStyle: AppTextStyle().commonTextStyle(
//                       fontSize: 16,
//                       appFontStyle: AppFontStyle.bold,
//                     ),
//                     descTextStyle: AppTextStyle().commonTextStyle(
//                       fontSize: 14,
//                       appFontStyle: AppFontStyle.medium,
//                     ),
//                     tooltipPadding: const EdgeInsets.all(16),
//                     child: Container(
//                       decoration: BoxDecoration(
//                         shape: BoxShape.circle,
//                         color: Colors.white,
//                         border: Border.all(color: Colors.white, width: 2.5),
//                       ),
//                       child: SizedBox(
//                         height: 45,
//                         width: 45,
//                         child: IconButton(
//                           icon: const Icon(
//                             Icons.alarm,
//                             size: 24,
//                             color: Colors.black,
//                           ),
//                           onPressed: () async {
//                             final showcaseState = ref.read(
//                               showcaseFlowProvider,
//                             );
//                             final showcaseManager = ref.read(
//                               showcaseFlowProvider.notifier,
//                             );
//                             if (showcaseState.isShowcaseRunning &&
//                                 _reminderShowcaseShown) {
//                               try {
//                                 ShowcaseView.get().dismiss();
//                                 await showcaseManager
//                                     .completeReminderButtonShowcase();
//                                 log("Reminder button showcase completed");
//                                 _reminderShowcaseShown = false;
//                                 await Future.delayed(
//                                   const Duration(milliseconds: 150),
//                                 );
//                               } catch (e) {
//                                 log('Error dismissing showcase: $e');
//                               }
//                             }
//                             if (mounted) {
//                               await ref
//                                   .read(navigationServiceProvider)
//                                   .pushNamed(RoutePaths.scheduleScreen)
//                                   .then((value) {
//                                     setState(() {});
//                                   });
//                             }
//                           },
//                         ),
//                       ),
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ),
//
//           kitchenScreenShotContent(screenWidth, screenHeight, kitchenImagePath),
//
//           sleepScreenShotContent(
//             screenWidth,
//             screenHeight,
//             bedRoom
//           ),
//
//           chatScreenShotContent(screenWidth, screenHeight, livingRoomImagePath),
//
//           // DELETE BUTTON - Hide when homescreen is shown
//           /*if (currentImage != null &&
//               !currentImage.startsWith('assets/samples/') &&
//               shouldShowPet &&
//               !showHomescreen)
//             Positioned(
//               top: 70,
//               right: 16,
//               child: Container(
//                 decoration: const BoxDecoration(
//                   shape: BoxShape.circle,
//                   color: Colors.white,
//                 ),
//                 child: IconButton(
//                   icon: const Icon(Icons.delete, size: 20, color: Colors.red),
//                   onPressed: _deleteBackgroundImage,
//                 ),
//               ),
//             ),*/
//           if (backgroundState.hasImages && shouldShowPet && !showHomescreen)
//             Positioned(
//               top: 225,
//               left: 0,
//               right: 0,
//               child: Align(
//                 alignment: Alignment.topCenter,
//                 child: SwappingButtons(
//                   leftCallback: () {
//                     backgroundNotifier.previousImage();
//                     setState(() {}); // Refresh UI
//                   },
//                   rightCallback: () {
//                     backgroundNotifier.nextImage();
//                     setState(() {}); // Refresh UI
//                   },
//                   showDeleteButton: false,
//                   deleteCallback: _deleteBackgroundImage,
//                 ),
//               ),
//             ),
//
//           if (shouldShowPet && !showUploadBox && !showHomescreen)
//             Align(
//               alignment: Alignment.bottomCenter,
//               child: Padding(
//                 padding: const EdgeInsets.only(bottom: 0),
//                 child: Stack(
//                   alignment: Alignment.topCenter,
//                   children: [
//                     if (thoughtBubble != null && !isPetSleeping)
//                       Positioned(
//                         top: -120,
//                         child: ThoughtBubble(text: thoughtBubble),
//                       ),
//                     Showcase(
//                       key: _petInteractionKey,
//                       title: 'Pet Interaction',
//                       description:
//                           'Tap on $petName to pet them! You can also double-tap for a surprise reaction. Try it now!',
//                       targetShapeBorder: RoundedRectangleBorder(
//                         borderRadius: BorderRadius.circular(20),
//                       ),
//                       tooltipBackgroundColor: const Color(0xFFFFD288),
//                       textColor: CupertinoColors.white,
//                       targetBorderRadius: BorderRadius.circular(20),
//                       overlayColor: CupertinoColors.black,
//                       overlayOpacity: 0.85,
//                       titleAlignment: AlignmentGeometry.centerLeft,
//                       titlePadding: const EdgeInsets.only(bottom: 10),
//                       disableDefaultTargetGestures: true,
//                       disableMovingAnimation: true,
//                       disableBarrierInteraction: true,
//                       titleTextStyle: AppTextStyle().commonTextStyle(
//                         fontSize: 16,
//                         appFontStyle: AppFontStyle.bold,
//                       ),
//                       descTextStyle: AppTextStyle().commonTextStyle(
//                         fontSize: 14,
//                         appFontStyle: AppFontStyle.medium,
//                       ),
//                       tooltipPadding: const EdgeInsets.all(16),
//                       child: SizedBox(
//                         width: MediaQuery.of(context).size.width,
//                         height: MediaQuery.of(context).size.height * 0.4,
//                         child: GestureDetector(
//                           onPanUpdate: (details) {
//                             if (!isPetSleeping) {
//                               final renderBox =
//                                   context.findRenderObject() as RenderBox;
//                               final localPosition = renderBox.globalToLocal(
//                                 details.globalPosition,
//                               );
//                               final petSize = renderBox.size;
//                               _handlePetting(localPosition, petSize);
//                             }
//                           },
//                           onTapDown: (details) async {
//                             final showcaseState = ref.watch(
//                               showcaseFlowProvider,
//                             );
//                             final showcaseManager = ref.read(
//                               showcaseFlowProvider.notifier,
//                             );
//
//                             if (showcaseState.isShowcaseRunning &&
//                                 _petInteractionShowcaseShown) {
//                               try {
//                                 ShowcaseView.get().dismiss();
//                                 await showcaseManager
//                                     .completePetInteractionShowcase(context);
//                                 _petInteractionShowcaseShown = false;
//                                 await Future.delayed(
//                                   const Duration(milliseconds: 150),
//                                 );
//                               } catch (e) {}
//                             }
//
//                             if (isPetSleeping) {
//                               _handleWakeUpPet();
//                             } else {
//                               final renderBox =
//                                   context.findRenderObject() as RenderBox?;
//                               if (renderBox != null) {
//                                 final localPosition = details.localPosition;
//                                 final petSize = renderBox.size;
//                                 _handlePetting(localPosition, petSize);
//                               }
//                             }
//                           },
//                           onDoubleTap: () {
//                             // Only allow surprise if pet is not sleeping
//                             if (!isPetSleeping) {
//                               ref
//                                   .read(videoControllerProvider.notifier)
//                                   .makeSurprised();
//
//                               // Thought bubble for double tap
//                               // ref.read(thoughtBubbleProvider.notifier).state =
//                               //     "Wow! 😮";
//                               // Future.delayed(const Duration(seconds: 2), () {
//                               //   if (ref.read(thoughtBubbleProvider) ==
//                               //       "Wow! 😮") {
//                               //     ref
//                               //             .read(
//                               //               thoughtBubbleProvider.notifier,
//                               //             )
//                               //             .state =
//                               //         null;
//                               //   }
//                               // });
//                             }
//                           },
//                           child: ClipRRect(
//                             borderRadius: BorderRadius.circular(20),
//                             child: Center(
//                               child: KeyedSubtree(
//                                 key: ValueKey(
//                                   'home_pet_${videoController.currentGifPath}_${videoController.currentState}',
//                                 ),
//                                 child: AppImageHelper.buildImage(
//                                   videoController.currentGifPath,
//                                   boxFit: BoxFit.contain,
//                                 ),
//                               ),
//                             ),
//                           ),
//                         ),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             ),
//
//           // SafeArea(
//           //   child: Padding(
//           //     padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
//           //     child: Row(
//           //       mainAxisAlignment: MainAxisAlignment.spaceBetween,
//           //       children: [
//           //         Container(
//           //           decoration: BoxDecoration(
//           //             shape: BoxShape.circle,
//           //             color: _isListening
//           //                 ? Colors.red.withValues(alpha: 0.3)
//           //                 : Colors.white,
//           //             border: _isListening
//           //                 ? Border.all(color: Colors.red, width: 2)
//           //                 : null,
//           //           ),
//           //           child: IconButton(
//           //             icon: Icon(
//           //               _isListening ? Icons.mic : Icons.mic_none,
//           //               size: 20,
//           //               color: _isListening ? Colors.red : Colors.black87,
//           //             ),
//           //             onPressed: () {
//           //               _isListening ? _stopListening() : _startListening();
//           //             },
//           //           ),
//           //         ),
//           //       ],
//           //     ),
//           //   ),
//           // ),
//           if (thoughtBubble != null && !showUploadBox)
//             Positioned(
//               top: 91,
//               left: 0,
//               right: 0,
//               child: Center(
//                 child: GestureDetector(
//                   onTap: () async {
//                     final bubble = await MediaStorage.getPetThoughtBubble();
//                     _handleThoughtBubbleAction(bubble?.action);
//                   },
//                   child: CloudBubble(text: thoughtBubble),
//                 ),
//               ),
//             ),
//         ],
//       ),
//     );
//   }
//
//   void _handleThoughtBubbleAction(String? action) {
//     if (action == null || action.isEmpty) {
//       log('Thought bubble tapped with no action');
//       return;
//     }
//
//     final sanitized = action.trim().toLowerCase();
//     log('Thought bubble action received: $sanitized');
//
//     final normalized = sanitized.replaceAll('naviagate', 'navigate');
//     final navigateMatch = RegExp(r'navigate\(([^)]+)\)').firstMatch(normalized);
//     if (navigateMatch == null) {
//       log('Invalid action format: $sanitized');
//       return;
//     }
//
//     final screenName = navigateMatch.group(1)?.trim().toLowerCase() ?? '';
//     _navigateToScreen(screenName);
//   }
//
//   void _navigateToScreen(String screenName) {
//     final navigationService = ref.read(navigationServiceProvider);
//
//     switch (screenName) {
//       case 'food':
//         ref
//             .read(videoScreenActivityProvider.notifier)
//             .notifyChanges(
//               ActivityModel(
//                 petCurrentState: PetActivityEnum.eat,
//                 previousPetState: PetActivityEnum.uploadImage,
//               ),
//             );
//         break;
//
//       case 'sleep':
//         ref
//             .read(videoScreenActivityProvider.notifier)
//             .notifyChanges(
//               ActivityModel(
//                 petCurrentState: PetActivityEnum.sleep,
//                 previousPetState: PetActivityEnum.uploadImage,
//               ),
//             );
//         break;
//
//       case 'home':
//         navigationService.pushNamed(RoutePaths.homeScreen);
//         break;
//
//       case 'memories':
//         ref
//             .read(videoScreenActivityProvider.notifier)
//             .notifyChanges(
//               ActivityModel(
//                 petCurrentState: PetActivityEnum.memoryWall,
//                 previousPetState: PetActivityEnum.uploadImage,
//               ),
//             );
//         break;
//
//       case 'reminders':
//         navigationService.pushNamed(RoutePaths.scheduleScreen);
//         break;
//
//       case 'chat':
//         ref
//             .read(videoScreenActivityProvider.notifier)
//             .notifyChanges(
//               ActivityModel(
//                 petCurrentState: PetActivityEnum.chat,
//                 previousPetState: PetActivityEnum.uploadImage,
//               ),
//             );
//         break;
//
//       default:
//         log('Unknown screen name: $screenName');
//         break;
//     }
//   }
// }
//
// class _AppLifecycleObserver extends WidgetsBindingObserver {
//   final VoidCallback onResumed;
//   final VoidCallback onPaused;
//   final VoidCallback onInactive;
//   final VoidCallback onDetached;
//
//   _AppLifecycleObserver({
//     required this.onResumed,
//     required this.onPaused,
//     required this.onInactive,
//     required this.onDetached,
//   });
//
//   @override
//   void didChangeAppLifecycleState(AppLifecycleState state) {
//     super.didChangeAppLifecycleState(state);
//
//     switch (state) {
//       case AppLifecycleState.resumed:
//         onResumed();
//         break;
//       case AppLifecycleState.inactive:
//         onInactive();
//         break;
//       case AppLifecycleState.paused:
//         onPaused();
//         break;
//       case AppLifecycleState.detached:
//         onDetached();
//         break;
//       case AppLifecycleState.hidden:
//         onPaused();
//         break;
//     }
//   }
// }
//
// /*
// class ThoughtBubble extends StatelessWidget {
//   final String text;
//
//   const ThoughtBubble({super.key, required this.text});
//
//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(25),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withValues(alpha: 0.2),
//             blurRadius: 15,
//             spreadRadius: 2,
//             offset: const Offset(0, 5),
//           ),
//         ],
//         border: Border.all(color: Colors.blue.withValues(alpha: 0.3), width: 2),
//       ),
//       child: Row(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           Text(
//             text,
//             style: const TextStyle(
//               fontSize: 16,
//               color: Colors.black87,
//               fontWeight: FontWeight.w600,
//             ),
//             textAlign: TextAlign.center,
//             maxLines: 2,
//             overflow: TextOverflow.ellipsis,
//           ),
//           const SizedBox(width: 8),
//           CustomPaint(
//             size: const Size(15, 20),
//             painter: _SpeechBubbleTailPainter(),
//           ),
//         ],
//       ),
//     );
//   }
// }
//
// class _SpeechBubbleTailPainter extends CustomPainter {
//   @override
//   void paint(Canvas canvas, Size size) {
//     final paint = Paint()
//       ..color = Colors.white
//       ..style = PaintingStyle.fill;
//
//     final path = Path()
//       ..moveTo(0, 0)
//       ..lineTo(size.width, 0)
//       ..lineTo(size.width / 2, size.height)
//       ..close();
//
//     canvas.drawPath(path, paint);
//   }
//
//   @override
//   bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
// }
// */
//
// class CloudBubble extends StatelessWidget {
//   final String text;
//   const CloudBubble({super.key, required this.text});
//
//   @override
//   Widget build(BuildContext context) {
//     return CustomPaint(
//       painter: CloudPainter(color: const Color(0xFFFFE0B2)),
//       child: Container(
//         constraints: BoxConstraints(
//           maxWidth: MediaQuery.of(context).size.width * 0.8,
//         ),
//         padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
//         child: Text(
//           text,
//           style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
//         ),
//       ),
//     );
//   }
// }
//
// class CloudPainter extends CustomPainter {
//   final Color color;
//   CloudPainter({required this.color});
//   @override
//   void paint(Canvas canvas, Size size) {
//     Paint paint = Paint();
//     Path path = Path();
//
//     // Path number 1
//
//     paint.color = Color(0xffFFE3B4);
//     path = Path();
//     path.lineTo(size.width / 5, size.height * 0.13);
//     path.cubicTo(
//       size.width * 0.15,
//       size.height * 0.02,
//       size.width * 0.12,
//       size.height * 0.07,
//       size.width * 0.07,
//       size.height * 0.13,
//     );
//     path.cubicTo(
//       -0.02,
//       size.height * 0.29,
//       0,
//       size.height * 0.65,
//       size.width * 0.02,
//       size.height * 0.76,
//     );
//     path.cubicTo(
//       size.width * 0.03,
//       size.height * 0.87,
//       size.width * 0.09,
//       size.height * 0.94,
//       size.width * 0.11,
//       size.height * 0.87,
//     );
//     path.cubicTo(
//       size.width / 5,
//       size.height * 1.02,
//       size.width * 0.27,
//       size.height,
//       size.width / 3,
//       size.height * 0.87,
//     );
//     path.cubicTo(
//       size.width * 0.38,
//       size.height * 1.05,
//       size.width / 2,
//       size.height * 1.03,
//       size.width * 0.52,
//       size.height * 0.87,
//     );
//     path.cubicTo(
//       size.width * 0.56,
//       size.height * 0.96,
//       size.width * 0.6,
//       size.height,
//       size.width * 0.62,
//       size.height * 0.87,
//     );
//     path.cubicTo(
//       size.width * 0.69,
//       size.height * 1.03,
//       size.width * 0.79,
//       size.height * 0.97,
//       size.width * 0.83,
//       size.height * 0.87,
//     );
//     path.cubicTo(
//       size.width * 0.92,
//       size.height * 0.94,
//       size.width * 0.94,
//       size.height * 0.76,
//       size.width * 0.96,
//       size.height * 0.76,
//     );
//     path.cubicTo(
//       size.width * 1.02,
//       size.height * 0.76,
//       size.width * 1.02,
//       size.height * 0.24,
//       size.width * 0.93,
//       size.height / 5,
//     );
//     path.cubicTo(
//       size.width * 0.9,
//       size.height * 0.1,
//       size.width * 0.82,
//       size.height * 0.02,
//       size.width * 0.8,
//       size.height * 0.13,
//     );
//     path.cubicTo(
//       size.width * 0.66,
//       -0.07,
//       size.width * 0.62,
//       -0.01,
//       size.width * 0.54,
//       size.height * 0.13,
//     );
//     path.cubicTo(
//       size.width * 0.48,
//       -0.02,
//       size.width * 0.45,
//       size.height * 0.06,
//       size.width * 0.41,
//       size.height * 0.13,
//     );
//     path.cubicTo(
//       size.width * 0.3,
//       -0.1,
//       size.width * 0.24,
//       size.height * 0.13,
//       size.width / 5,
//       size.height * 0.13,
//     );
//     path.cubicTo(
//       size.width / 5,
//       size.height * 0.13,
//       size.width / 5,
//       size.height * 0.13,
//       size.width / 5,
//       size.height * 0.13,
//     );
//     canvas.drawPath(path, paint);
//   }
//
//   @override
//   bool shouldRepaint(CustomPainter oldDelegate) {
//     return true;
//   }
// }
