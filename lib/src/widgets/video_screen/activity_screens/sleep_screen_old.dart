// import 'dart:async';
// import 'dart:developer';
// import 'dart:io';
// import 'dart:ui' as ui;
//
// import 'package:carousel_slider/carousel_slider.dart';
// import 'package:flick_video_player/flick_video_player.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_svg/flutter_svg.dart';
// import 'package:hooks_riverpod/hooks_riverpod.dart';
// import 'package:showcaseview/showcaseview.dart';
// import 'package:visibility_detector/visibility_detector.dart';
// import 'package:whiskers_flutter_app/src/enum/pet_activity_enum.dart';
// import 'package:whiskers_flutter_app/src/models/activity_model.dart';
// import 'package:whiskers_flutter_app/src/provider.dart';
// import 'package:whiskers_flutter_app/src/provider/providers.dart';
// import 'package:whiskers_flutter_app/src/styles/utils/app_styles.dart';
// import 'package:whiskers_flutter_app/src/util/app_image_helper.dart';
// import 'package:whiskers_flutter_app/src/util/app_showcase.dart';
// import 'package:whiskers_flutter_app/src/viewmodel/data_sync/media_storage.dart';
// import 'package:whiskers_flutter_app/src/widgets/common_widgets/thought_bubble.dart';
//
// import '../../../models/count_sheep_model.dart';
// import '../../../viewmodel/video/gif_controller.dart';
// import '../animation_player/data_manager.dart';
//
// const String _defaultBackground = 'assets/samples/bedroom.jpg';
//
// bool _isProcessingTap = false;
//
// class SleepScreen extends ConsumerStatefulWidget {
//   const SleepScreen({
//     required this.flickManager,
//     required this.dataManager,
//     required this.pauseOnTap,
//     super.key,
//   });
//
//   final FlickManager flickManager;
//   final AnimationPlayerDataManager dataManager;
//   final bool pauseOnTap;
//
//   @override
//   ConsumerState<SleepScreen> createState() => _SleepScreenState();
// }
//
// class _SleepScreenState extends ConsumerState<SleepScreen> {
//   String? _previousPetState;
//   bool _isInitialLoad = true;
//
//   // Showcase keys
//   final GlobalKey _petAreaKey = GlobalKey();
//   bool _sleepScreenShowcaseShown = false;
//   String sleepTime = '';
//   int _currentCarouselIndex = 0;
//
//   // Alternating message functionality
//   Timer? _messageAlternatingTimer;
//   bool _showDynamicMessage = true; // Start with dynamic message
//   String? _sleepThoughtBubble;
//
//   // Memory Cloud
//   Timer? _memoryCloudTimer;
//   int _currentMemoryIndex = 0;
//
//   @override
//   void initState() {
//     super.initState();
//     WidgetsBinding.instance.addPostFrameCallback((_) async {
//       ref.read(videoControllerProvider.notifier).updateCurrentScreen('sleep');
//       final prefsService = ref.read(sharedPreferencesServiceProvider);
//       await prefsService.getSleepTime().then(
//         (value) => setState(() => sleepTime = value ?? ''),
//       );
//       await _loadSleepThoughtBubble();
//       _startMessageAlternatingTimer();
//       _initializeMemoryFrames();
//       _checkAndShowSleepScreenShowcase();
//     });
//   }
//
//   @override
//   void dispose() {
//     _messageAlternatingTimer?.cancel();
//     _messageAlternatingTimer = null;
//     _memoryCloudTimer?.cancel();
//     super.dispose();
//   }
//
//   /// Load thought bubble message from storage
//   Future<void> _loadSleepThoughtBubble() async {
//     try {
//       final bubble = await MediaStorage.getPetThoughtBubble();
//       if (mounted) {
//         setState(() {
//           _sleepThoughtBubble = bubble?.message;
//         });
//       }
//     } catch (e) {
//       log('Error loading sleep thought bubble: $e');
//     }
//   }
//
//   /// Start alternating between dynamic and static messages every 2 minutes
//   void _startMessageAlternatingTimer() {
//     _messageAlternatingTimer = Timer.periodic(const Duration(minutes: 2), (
//       timer,
//     ) {
//       if (mounted) {
//         setState(() {
//           _showDynamicMessage = !_showDynamicMessage;
//         });
//       }
//     });
//   }
//
//   Future<void> _checkAndShowSleepScreenShowcase() async {
//     final showcaseManager = ref.read(showcaseFlowProvider.notifier);
//
//     if (showcaseManager.shouldShowSleepScreenShowcase() &&
//         !_sleepScreenShowcaseShown) {
//       await Future.delayed(const Duration(milliseconds: 500));
//
//       if (mounted) {
//         _sleepScreenShowcaseShown = true;
//         showcaseManager.setShowcaseRunning(true);
//         ShowcaseView.get().startShowCase([_petAreaKey]);
//       }
//     }
//   }
//
//   Future<void> _initializeMemoryFrames() async {
//     print("🖼️ Initializing memory frames for sleep screen...");
//
//     try {
//       await ref.read(memoryFrameProvider.notifier).init();
//       _forceLoadMemoryFrames();
//
//       setState(() {
//         _isInitialLoad = false;
//       });
//
//       print("✅ Memory frames initialized successfully");
//     } catch (e) {
//       print("❌ Error initializing memory frames: $e");
//       setState(() {
//         _isInitialLoad = false;
//       });
//     }
//   }
//
//   void _startMemoryCloudTimer(int photoCount) {
//     _memoryCloudTimer?.cancel();
//     if (photoCount > 1) {
//       _memoryCloudTimer = Timer.periodic(const Duration(seconds: 4), (timer) {
//         if (mounted) {
//           setState(() {
//             _currentMemoryIndex = (_currentMemoryIndex + 1) % photoCount;
//           });
//         }
//       });
//     }
//   }
//
//   void _forceLoadMemoryFrames() {
//     print("🖼️ Force loading memory frames...");
//     final currentFrames = ref.read(memoryFrameProvider);
//     if (currentFrames != null) {
//       ref.read(memoryFrameProvider.notifier).state = [...currentFrames];
//     }
//   }
//
//   void _handlePetTap() async {
//     print("🐾 Pet tap handler invoked");
//     if (_isProcessingTap) return;
//     _isProcessingTap = true;
//
//     // Complete showcase if active
//     final showcaseState = ref.read(showcaseFlowProvider);
//     if (showcaseState.isShowcaseRunning && _sleepScreenShowcaseShown) {
//       try {
//         log("Pet tapped during sleep showcase - completing");
//         ShowcaseView.get().dismiss();
//         await ref
//             .read(showcaseFlowProvider.notifier)
//             .completeSleepScreenShowcase(context);
//         log("Sleep screen showcase completed");
//         _sleepScreenShowcaseShown = false;
//         await Future.delayed(const Duration(milliseconds: 150));
//       } catch (e) {
//         log("Error dismissing showcase: $e");
//       }
//     }
//
//     final videoNotifier = ref.read(videoControllerProvider.notifier);
//     final videoController = ref.read(videoControllerProvider);
//     final currentPetState = videoController.currentState;
//
//     print("🐾 === PET TAP DETECTED ===");
//     print("🐾 Current state: $currentPetState");
//     print("🐾 Screen: sleep");
//
//
//     if (currentPetState == stateSleeping) {
//       print("🐾 Waking up pet...");
//       final isCountSheepOpen =
//           ref.read(countSheepProvider).showCountSheepScreen == true;
//       if (isCountSheepOpen) {
//         ref
//             .read(countSheepProvider.notifier)
//             .notifyChanges(
//               CountSheepModel(showCountSheepScreen: false, sheepCount: 0),
//             );
//       }
//
//       videoNotifier.wakeUpFromSleep();
//       print("✅ Wake up command sent to VideoController");
//     } else if (currentPetState == 'neutral-to-neutral') {
//       print("🐏 Starting count sheep...");
//
//       final isCountSheepOpen =
//           ref.read(countSheepProvider).showCountSheepScreen == true;
//       if (!isCountSheepOpen) {
//         print("🐏 Starting count sheep Enter......");
//
//         ref
//             .read(countSheepProvider.notifier)
//             .notifyChanges(
//               CountSheepModel(showCountSheepScreen: true, sheepCount: 0),
//             );
//       }
//
//       print("✅ Count sheep started");
//     }
//
//     Future.delayed(const Duration(milliseconds: 1000), () {
//       _isProcessingTap = false;
//     });
//   }
//
//   String _getBedRoomImage() {
//     final backgroundState = ref.read(useBackgroundImageProvider);
//     if (backgroundState.isNotEmpty && backgroundState.imageExistsAt(1)) {
//       final kitchenPath = backgroundState.getImageAt(1)!;
//       if (!kitchenPath.startsWith('assets/')) {
//         final file = File(kitchenPath);
//         if (file.existsSync()) {
//           return kitchenPath;
//         }
//       } else {
//         return kitchenPath;
//       }
//     }
//     return _defaultBackground;
//   }
//
//   List<String> _getMemoryPhotos(WidgetRef ref) {
//     final memoryFrameModel = ref.watch(memoryFrameProvider);
//     print("🖼️ Memory frames count: ${memoryFrameModel.length}");
//
//     if (memoryFrameModel == null || memoryFrameModel.isEmpty) {
//       print("❌ No memory frames found or provider returned null");
//       return [];
//     }
//
//     final photos = memoryFrameModel
//         .map((e) => e.imagePath)
//         .where((p) => p.isNotEmpty)
//         .toList();
//
//     print("🖼️ Valid memory photos: ${photos.length}");
//
//     for (int i = 0; i < photos.length; i++) {
//       print("🖼️ Memory $i: ${photos[i]}");
//     }
//
//     return photos;
//   }
//
//   Widget _buildSafeImage(
//     String? imagePath, {
//     double? width,
//     double? height,
//     BoxFit fit = BoxFit.cover,
//   }) {
//     if (imagePath == null || imagePath.isEmpty) {
//       return Container(
//         color: const Color(0xFFF5E1C0),
//         width: width,
//         height: height,
//       );
//     }
//
//     final fileName = imagePath.split('/').last;
//     print("🖼️ Loading image: $fileName (Full path: $imagePath)");
//
//     return AppImageHelper.buildImage(imagePath, boxFit: fit);
//   }
//
//   bool isWithinOneHourWindow(String? timeLocal) {
//     if (timeLocal == null || timeLocal.trim().isEmpty) {
//       return false;
//     }
//     final now = DateTime.now();
//     try {
//       final timePart = timeLocal.split('+').first;
//       final parts = timePart.split(':');
//       if (parts.length < 2) return false;
//       final hour = int.parse(parts[0]);
//       final minute = int.parse(parts[1]);
//       final second = parts.length > 2 ? int.parse(parts[2]) : 0;
//       final localTargetTime = DateTime(
//         now.year,
//         now.month,
//         now.day,
//         hour,
//         minute,
//         second,
//       );
//       final startTime = localTargetTime.subtract(const Duration(hours: 1));
//       final endOfDay = DateTime(
//         localTargetTime.year,
//         localTargetTime.month,
//         localTargetTime.day,
//         23,
//         59,
//         59,
//       );
//       return now.isAfter(startTime) && now.isBefore(endOfDay);
//     } catch (e) {
//       debugPrint("❌ Failed to parse local time: $timeLocal");
//       return false;
//     }
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final videoController = ref.watch(videoControllerProvider);
//
//     final currentPetState = videoController.currentState;
//     final memoryPhotos = _getMemoryPhotos(ref);
//     final hasMemoryPhotos = memoryPhotos.isNotEmpty;
//
//     final isPetSleeping = currentPetState == stateSleeping;
//     final isPetIdle = currentPetState == 'neutral-to-neutral';
//     final isTablet = MediaQuery.of(context).size.shortestSide >= 600;
//     final showSleepWidget = isWithinOneHourWindow(sleepTime);
//     if (_previousPetState != currentPetState) {
//       print("🔄 === PET STATE CHANGED IN SLEEP SCREEN ===");
//       print("🔄 From: $_previousPetState");
//       print("🔄 To: $currentPetState");
//       print("🔄 Screen: sleep");
//       print("🔄 sleepTime============$showSleepWidget");
//       print(
//         "🔄 ===============${videoController.currentGifPath}========================",
//       );
//
//       WidgetsBinding.instance.addPostFrameCallback((_) {
//         if (mounted) {
//           setState(() {
//             _previousPetState = currentPetState;
//           });
//         }
//       });
//     }
//
//     print("🔄 sleepTime============$showSleepWidget");
//
//     return VisibilityDetector(
//       key: Key('sleep_screen_$currentPetState'),
//       onVisibilityChanged: (visibility) {
//         final control = widget.flickManager.flickControlManager!;
//         if (visibility.visibleFraction == 0) {
//           control.autoPause();
//         } else if (visibility.visibleFraction == 1) {
//           control.autoResume();
//           WidgetsBinding.instance.addPostFrameCallback((_) {
//             _forceLoadMemoryFrames();
//             _checkAndShowSleepScreenShowcase();
//           });
//         }
//       },
//       child: Container(
//         color: const Color(0xFFF5E1C0),
//         child: Stack(
//           children: [
//             Positioned.fill(child: _buildSafeImage(_getBedRoomImage())),
//
//             if (isPetSleeping)
//               Positioned.fill(
//                 child: Stack(
//                   children: [
//                     BackdropFilter(
//                       filter: ui.ImageFilter.blur(sigmaX: 3.0, sigmaY: 3.0),
//                       child: Container(color: Colors.black.withOpacity(0.5)),
//                     ),
//                     // const TwinklingStars(),
//                   ],
//                 ),
//               ),
//
//             if (isPetIdle && showSleepWidget)
//               Positioned(
//                 top: MediaQuery.of(context).size.height * 0.06,
//                 left: 0,
//                 right: 0,
//                 child: GestureDetector(
//                   onTap: () {
//                     _handlePetTap();
//                   },
//                   child: CloudWithText(
//                     padding: _showDynamicMessage && _sleepThoughtBubble != null
//                         ? 24
//                         : 10,
//                     text: _showDynamicMessage && _sleepThoughtBubble != null
//                         ? _sleepThoughtBubble!
//                         : 'Tap to Sleep',
//                   ),
//                 ),
//               )
//             else if (!isPetSleeping)
//               Positioned(
//                 top: MediaQuery.of(context).size.height * 0.06,
//                 left: 0,
//                 right: 0,
//                 child: GestureDetector(
//                   onTap: () {
//                     _handlePetTap();
//                   },
//                   child: CloudWithText(padding: 10, text: 'Tap to Sleep'),
//                 ),
//               ),
//
//             if (isPetSleeping && hasMemoryPhotos && !_isInitialLoad)
//               Builder(
//                 builder: (context) {
//                   List<String> imagePathsToUse = [];
//                   if (memoryPhotos.isNotEmpty) {
//                     if (memoryPhotos.length == 1) {
//                       imagePathsToUse = memoryPhotos;
//                     } else {
//                       for (final item in memoryPhotos) {
//                         if (item.startsWith('assets/')) {
//                           imagePathsToUse.add(item);
//                         } else {
//                           try {
//                             final file = File(item);
//                             if (file.existsSync()) {
//                               imagePathsToUse.add(item);
//                             } else {
//                               log('Image file does not exist: $item');
//                             }
//                           } catch (e) {
//                             log('Error checking image file: $item - $e');
//                           }
//                         }
//                       }
//                     }
//                   }
//                   return imagePathsToUse.isEmpty
//                       ? Container(color: Colors.transparent)
//                       : Positioned(
//                           top: 40,
//                           left: 0,
//                           right: 0,
//                           child: SizedBox(
//                             height: MediaQuery.of(context).size.height * 0.4,
//                             child: GestureDetector(
//                               onTap: () {
//                                 ref
//                                     .read(videoScreenActivityProvider.notifier)
//                                     .notifyChanges(
//                                       ActivityModel(
//                                         petCurrentState:
//                                             PetActivityEnum.memoryWall,
//                                         previousPetState: PetActivityEnum.sleep,
//                                       ),
//                                     );
//                               },
//                               child: Stack(
//                                 clipBehavior: Clip.none,
//                                 alignment: Alignment.center,
//                                 children: [
//                                   // Positioned(
//                                   //   left:
//                                   //       -MediaQuery.of(context).size.width *
//                                   //       0.4,
//                                   //   right:
//                                   //       -MediaQuery.of(context).size.width *
//                                   //       0.4,
//                                   //   top: 0,
//                                   //   child: Container(
//                                   //     height: 340,
//                                   //     decoration: BoxDecoration(
//                                   //       color: Color(0XFFFDF1DC),
//                                   //       borderRadius: BorderRadius.only(
//                                   //         bottomLeft: Radius.circular(2000),
//                                   //         bottomRight: Radius.circular(2000),
//                                   //       ),
//                                   //     ),
//                                   //   ),
//                                   // ),
//                                   SvgPicture.asset(
//                                     height:
//                                         MediaQuery.of(context).size.height *
//                                         (isTablet ? 0.4 : 0.37),
//                                     width:
//                                         MediaQuery.of(context).size.height *
//                                         (isTablet ? 0.4 : 0.37),
//                                     "assets/backgrounds/cloud_memory.svg",
//                                   ),
//                                   Positioned(
//                                     left:
//                                         MediaQuery.of(context).size.width *
//                                         0.155,
//                                     right:
//                                         MediaQuery.of(context).size.width *
//                                         0.155,
//                                     top: 0,
//                                     bottom:
//                                         MediaQuery.of(context).size.height *
//                                         (isTablet ? 0.14 : 0.13),
//                                     child: Center(
//                                       child: SizedBox(
//                                         height:
//                                             MediaQuery.of(context).size.height *
//                                             0.15,
//                                         width:
//                                             MediaQuery.of(context).size.height *
//                                             0.4,
//                                         child: CarouselSlider(
//                                           options: CarouselOptions(
//                                             autoPlay: true,
//                                             viewportFraction: 0.35,
//                                             enlargeCenterPage: true,
//                                             enlargeFactor: 0.3,
//                                             onPageChanged: (index, reason) {
//                                               setState(() {
//                                                 _currentCarouselIndex = index;
//                                               });
//                                             },
//                                             autoPlayInterval: const Duration(
//                                               milliseconds: 3000,
//                                             ),
//                                             autoPlayAnimationDuration:
//                                                 const Duration(
//                                                   milliseconds: 3000,
//                                                 ),
//                                             autoPlayCurve: Curves.linear,
//                                             scrollDirection: Axis.horizontal,
//                                             enableInfiniteScroll: true,
//                                           ),
//                                           items: imagePathsToUse.asMap().entries.map((
//                                             entry,
//                                           ) {
//                                             final int index = entry.key;
//                                             final String item = entry.value;
//                                             final bool isActive =
//                                                 index == _currentCarouselIndex;
//
//                                             final baseHeight = 100.0;
//                                             final baseWidth =
//                                                 baseHeight *
//                                                 (4 / 3); // 4/3 aspect ratio
//                                             final screenWidth = MediaQuery.of(
//                                               context,
//                                             ).size.width;
//                                             final responsiveScale =
//                                                 (screenWidth / 375.0).clamp(
//                                                   0.8,
//                                                   1.5,
//                                                 );
//                                             final carouselErrorHeight =
//                                                 baseHeight * responsiveScale;
//                                             final carouselErrorWidth =
//                                                 baseWidth * responsiveScale;
//
//                                             return AnimatedOpacity(
//                                               duration: const Duration(
//                                                 milliseconds: 300,
//                                               ),
//                                               opacity: isActive ? 1.0 : 0.4,
//                                               child: Container(
//                                                 margin:
//                                                     const EdgeInsets.symmetric(
//                                                       horizontal: 4.0,
//                                                     ),
//                                                 decoration: BoxDecoration(
//                                                   borderRadius:
//                                                       BorderRadius.circular(8),
//                                                   boxShadow: [
//                                                     BoxShadow(
//                                                       color: Colors.black
//                                                           .withOpacity(0.2),
//                                                       blurRadius: 4,
//                                                       offset: const Offset(
//                                                         0,
//                                                         2,
//                                                       ),
//                                                     ),
//                                                   ],
//                                                 ),
//                                                 child: ClipRRect(
//                                                   borderRadius:
//                                                       BorderRadius.circular(8),
//                                                   child:
//                                                       item.startsWith('assets/')
//                                                       ? Image.asset(
//                                                           item,
//                                                           fit: BoxFit.cover,
//                                                         )
//                                                       : Image.file(
//                                                           File(item),
//                                                           fit: BoxFit.cover,
//                                                           errorBuilder:
//                                                               (
//                                                                 context,
//                                                                 error,
//                                                                 stackTrace,
//                                                               ) {
//                                                                 return Container(
//                                                                   height:
//                                                                       carouselErrorHeight,
//                                                                   width:
//                                                                       carouselErrorWidth,
//                                                                   color: Colors
//                                                                       .grey[200],
//                                                                 );
//                                                               },
//                                                         ),
//                                                 ),
//                                               ),
//                                             );
//                                           }).toList(),
//                                         ),
//                                       ),
//                                     ),
//                                   ),
//                                 ],
//                               ),
//                             ),
//                           ),
//                         );
//                 },
//               ),
//
//             if (_isInitialLoad && isPetSleeping)
//               const Positioned(
//                 top: 40,
//                 left: 0,
//                 right: 0,
//                 child: Center(
//                   child: CircularProgressIndicator(color: Colors.white),
//                 ),
//               ),
//
//             // Pet image with showcase
//             Positioned(
//               left: 0,
//               right: 0,
//               bottom: 0,
//               child: AppShowcase.commonShowcase(
//                 context: context,
//                 ref: ref,
//                 disableBarrierInteraction: true,
//                 showcaseKey: _petAreaKey,
//                 title: 'Click to Sleep Your Pet',
//                 description:
//                     'Tap on your pet to help them fall asleep. This will open a fun sheep counting game!',
//                 targetBorderRadius: BorderRadius.circular(20),
//                 targetShapeBorder: RoundedRectangleBorder(
//                   borderRadius: BorderRadius.circular(20),
//                 ),
//                 child: GestureDetector(
//                   onTap: () {
//                     print('=====tap-1=====');
//                     _handlePetTap();
//                   },
//                   child: MouseRegion(
//                     cursor: (isPetSleeping || isPetIdle)
//                         ? SystemMouseCursors.click
//                         : SystemMouseCursors.basic,
//                     child: Align(
//                       alignment: Alignment.bottomCenter,
//                       child: isTablet
//                           ? SizedBox(
//                               height: MediaQuery.of(context).size.height * 0.5,
//                               child: _buildSafeImage(
//                                 videoController.currentGifPath,
//                                 fit: BoxFit.contain,
//                               ),
//                             )
//                           : _buildSafeImage(
//                               videoController.currentGifPath,
//                               fit: BoxFit.contain,
//                             ),
//                     ),
//                   ),
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
//
// class ExactCloudClipper extends CustomClipper<Path> {
//   @override
//   Path getClip(Size size) {
//     final double w = size.width;
//     final double h = size.height;
//
//     Path path = Path();
//
//     path.moveTo(w * (132.366 / 650), h * (42.0281 / 393));
//
//     path.cubicTo(
//       w * (117.014 / 650),
//       h * (17.0515 / 393),
//       w * (70.8933 / 650),
//       h * (20.8102 / 393),
//       w * (47.8425 / 650),
//       h * (42.0281 / 393),
//     );
//
//     path.cubicTo(
//       w * (-20.3489 / 650),
//       h * (104.797 / 393),
//       w * (-0.00532248 / 650),
//       h * (258.781 / 393),
//       w * (14.7383 / 650),
//       h * (291.345 / 393),
//     );
//
//     path.cubicTo(
//       w * (29.4819 / 650),
//       h * (323.91 / 393),
//       w * (47.8426 / 650),
//       h * (350.663 / 393),
//       w * (70.8943 / 650),
//       h * (362.848 / 393),
//     );
//
//     path.cubicTo(
//       w * (146.5 / 650),
//       h * (402.815 / 393),
//       w * (172.3 / 650),
//       h * (384.027 / 393),
//       w * (211.766 / 650),
//       h * (362.848 / 393),
//     );
//
//     path.cubicTo(
//       w * (225.741 / 650),
//       h * (390.29 / 393),
//       w * (309.591 / 650),
//       h * (414.087 / 393),
//       w * (342.393 / 650),
//       h * (362.848 / 393),
//     );
//
//     path.cubicTo(
//       w * (365.797 / 650),
//       h * (381.522 / 393),
//       w * (383.304 / 650),
//       h * (391.542 / 393),
//       w * (403.864 / 650),
//       h * (362.848 / 393),
//     );
//
//     path.cubicTo(
//       w * (450.568 / 650),
//       h * (391.542 / 393),
//       w * (512.696 / 650),
//       h * (404.456 / 393),
//       w * (542.175 / 650),
//       h * (362.848 / 393),
//     );
//
//     path.cubicTo(
//       w * (600.759 / 650),
//       h * (362.848 / 393),
//       w * (615.42 / 650),
//       h * (322.972 / 393),
//       w * (626.699 / 650),
//       h * (314.726 / 393),
//     );
//
//     path.cubicTo(
//       w * (656.965 / 650),
//       h * (292.597 / 393),
//       w * (663.912 / 650),
//       h * (89.0852 / 393),
//       w * (609.777 / 650),
//       h * (72.2018 / 393),
//     );
//
//     path.cubicTo(
//       w * (591.1 / 650),
//       h * (27.0641 / 393),
//       w * (552.846 / 650),
//       h * (12.0416 / 393),
//       w * (524.246 / 650),
//       h * (42.0281 / 393),
//     );
//
//     path.cubicTo(
//       w * (464.389 / 650),
//       h * (-6.74459 / 393),
//       w * (403.864 / 650),
//       h * (-20.8331 / 393),
//       w * (355.2 / 650),
//       h * (42.0281 / 393),
//     );
//
//     path.cubicTo(
//       w * (316.963 / 650),
//       h * (2.02275 / 393),
//       w * (294.262 / 650),
//       h * (10.1791 / 393),
//       w * (265.554 / 650),
//       h * (42.0281 / 393),
//     );
//
//     path.cubicTo(
//       w * (193.491 / 650),
//       h * (-28.0376 / 393),
//       w * (155.92 / 650),
//       h * (42.0281 / 393),
//       w * (132.366 / 650),
//       h * (42.0281 / 393),
//     );
//
//     path.close();
//     return path;
//   }
//
//   @override
//   bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
// }
