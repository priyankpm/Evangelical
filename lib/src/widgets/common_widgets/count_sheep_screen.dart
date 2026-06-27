// import 'dart:async';
// import 'dart:developer';
// import 'dart:ui';
//
// import 'package:confetti/confetti.dart';
// import 'package:flutter/material.dart';
// import 'package:hooks_riverpod/hooks_riverpod.dart';
// import 'package:showcaseview/showcaseview.dart';
// import 'package:whiskers_flutter_app/src/provider.dart' hide PetState;
// import 'package:whiskers_flutter_app/src/styles/resources.dart';
// import 'package:whiskers_flutter_app/src/styles/utils/app_styles.dart';
// import 'package:whiskers_flutter_app/src/widgets/common_widgets/random_animal_grid.dart';
//
// import '../../common_utility/common_utility.dart';
// import '../../models/count_sheep_model.dart';
// import '../../viewmodel/video/gif_controller.dart';
//
// class CountSheepScreen extends ConsumerStatefulWidget {
//   const CountSheepScreen({super.key});
//
//   @override
//   ConsumerState<CountSheepScreen> createState() => _CountSheepScreenState();
// }
//
// class _CountSheepScreenState extends ConsumerState<CountSheepScreen> {
//   late ConfettiController _confettiController;
//   // Showcase keys
//   final GlobalKey _gameAreaKey = GlobalKey();
//   bool _sheepGameShowcaseShown = false;
//   final String correctSentence = "The joy of the Lord is my strength.";
//   List<String> correctWords = [];
//   List<String> jumbledWords = [];
//   List<String?> placedWords = [];
//   bool showConfetti = false;
//   late final Resources _res;
//
//   @override
//   void initState() {
//     super.initState();
//     _initializeGame();
//     _confettiController = ConfettiController(
//       duration: const Duration(seconds: 5),
//     );
//     _res = ref.read(resourceProvider);
//   }
//
//   Future<void> _checkAndShowSheepGameShowcase() async {
//     final showcaseManager = ref.read(showcaseFlowProvider.notifier);
//
//     if (showcaseManager.shouldShowSheepGameShowcase() &&
//         !_sheepGameShowcaseShown) {
//       await Future.delayed(const Duration(milliseconds: 500));
//
//       if (mounted) {
//         _sheepGameShowcaseShown = true;
//         showcaseManager.setShowcaseRunning(true);
//         ShowcaseView.get().startShowCase([_gameAreaKey]);
//       }
//     }
//   }
//
//   @override
//   void dispose() {
//     _confettiController.dispose();
//     super.dispose();
//   }
//
//   void _initializeGame() {
//     correctWords = correctSentence.replaceAll('.', '').split(' ');
//     jumbledWords = List.from(correctWords);
//     jumbledWords.shuffle();
//     placedWords = List.filled(correctWords.length, null);
//     showConfetti = false;
//   }
//
//   void _resetGame() {
//     setState(() {
//       _initializeGame();
//     });
//   }
//
//   bool _checkAnswer() {
//     for (int i = 0; i < correctWords.length; i++) {
//       if (placedWords[i] != correctWords[i]) {
//         return false;
//       }
//     }
//     return placedWords.every((word) => word != null);
//   }
//
//   Future<void> _checkCompletion() async {
//     // Check if all boxes are filled
//     if (placedWords.every((word) => word != null)) {
//       // Check if answer is correct
//       if (_checkAnswer()) {
//
//         setState(() {
//           showConfetti = true;
//         });
//         _confettiController.play();
//
//         ref.read(videoControllerProvider.notifier).handleAllShipsCounted();
//
//         await Future.delayed(const Duration(seconds: 2), () {
//           ref.read(sleepImageProvider.notifier).updateImage(sleepCatImg);
//           ref.read(countSheepProvider.notifier).notifyChanges(
//             CountSheepModel(showCountSheepScreen: false, sheepCount: 0),
//           );
//           _resetGame();
//         });
//       } else {
//         // Show incorrect dialog and reset
//         Future.delayed(const Duration(milliseconds: 300), () {
//           _showIncorrectDialog();
//         });
//       }
//     }
//   }
//
//   void _showIncorrectDialog() {
//     if (!mounted) return;
//
//     showDialog(
//       context: context,
//       builder: (context) => AlertDialog(
//         backgroundColor: _res.themes.paleGrey,
//         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
//         title: Row(
//           mainAxisAlignment: MainAxisAlignment.spaceBetween,
//           children: [
//             Text(
//               "Incorrect Sentence",
//               style: AppTextStyle().commonTextStyle(
//                 fontSize: 18,
//                 appFontStyle: AppFontStyle.bold,
//                 textColor: _res.themes.blackPure,
//               ),
//             ),
//             // GestureDetector(
//             //   onTap: () => Navigator.pop(context),
//             //   child: Container(
//             //     padding: const EdgeInsets.all(2),
//             //     decoration: BoxDecoration(
//             //       color: Colors.black.withOpacity(0.05),
//             //       shape: BoxShape.circle,
//             //     ),
//             //     child: const Icon(
//             //       Icons.close,
//             //       size: 18,
//             //       color: Color(0xFF666666),
//             //     ),
//             //   ),
//             // ),
//           ],
//         ),
//         contentPadding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
//         content: Text(
//           "The Sentence is not in the correct order",
//           style: AppTextStyle().commonTextStyle(
//             textColor: _res.themes.black120,
//           ),
//         ),
//         actionsPadding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
//         actions: [
//           GestureDetector(
//             onTap: () async {
//               Navigator.pop(context);
//               _resetGame();
//             },
//             child: Container(
//               height: 45,
//               decoration: BoxDecoration(
//                 gradient: _res.themes.buttonGradient,
//                 borderRadius: BorderRadius.circular(10),
//                 boxShadow: [
//                   BoxShadow(
//                     color: const Color(0xFFD7A86E).withOpacity(0.3),
//                     blurRadius: 6,
//                     offset: const Offset(0, 3),
//                   ),
//                 ],
//               ),
//               child: Center(
//                 child: Text(
//                   "Try Again",
//                   style: AppTextStyle().commonTextStyle(
//                     textColor: _res.themes.blackPure,
//                     appFontStyle: AppFontStyle.bold,
//                   ),
//                 ),
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
//
//   void _cancelAndReturnToSleep() {
//     ref
//         .read(countSheepProvider.notifier)
//         .notifyChanges(
//       CountSheepModel(showCountSheepScreen: false, sheepCount: 0),
//     );
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final Resources res = ref.read(resourceProvider);
//     final bool showCountSheepScreen =
//         ref.watch(countSheepProvider).showCountSheepScreen ?? false;
//
//     final int providerSheepCount = ref.watch(
//       countSheepProvider.select((value) => value.sheepCount ?? 0),
//     );
//
//     Future.microtask(() {
//       _checkAndShowSheepGameShowcase();
//     });
//
//     return showCountSheepScreen ? WillPopScope(
//       onWillPop: () async {
//         _cancelAndReturnToSleep();
//         return false;
//       },
//       child: Material(
//         color: Colors.transparent,
//         child: GestureDetector(
//           onTap: () {
//             _cancelAndReturnToSleep();
//           },
//           child: BackdropFilter(
//             filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
//             child: Container(
//               width: double.infinity,
//               height: double.infinity,
//               decoration: BoxDecoration(
//                 gradient: const LinearGradient(
//                   begin: Alignment.topCenter,
//                   end: Alignment.bottomCenter,
//                   colors: <Color>[
//                     Color.fromRGBO(0, 0, 0, 0.3),
//                     Color.fromRGBO(0, 0, 0, 0.3),
//                   ],
//                 ),
//                 border: Border.all(color: Colors.black, width: 1),
//               ),
//               child: Stack(
//                 alignment: Alignment.center,
//                 children: [
//                   GestureDetector(
//                     onTap: () {},
//                     child: Padding(
//                       padding: EdgeInsets.symmetric(
//                         horizontal: 16,
//                         vertical: MediaQuery.of(context).padding.top + 16,
//                       ),
//                       child: commonShowcase(
//                         showcaseKey: _gameAreaKey,
//                         targetBorderRadius: BorderRadius.circular(16),
//                         targetShapeBorder: RoundedRectangleBorder(
//                           borderRadius: BorderRadius.circular(16),
//                         ),
//                         disableBarrierInteraction: true,
//                         title: 'Play Build the Prayer',
//                         description:
//                         'Drag the words to create the correct sentence',
//                         child: Container(
//                           decoration: BoxDecoration(
//                             color: Colors.white,
//                             borderRadius: BorderRadius.circular(16),
//                           ),
//                           child: Column(
//                             mainAxisSize: MainAxisSize.min,
//                             children: [
//                               Padding(
//                                 padding: const EdgeInsets.all(16),
//                                 child: Stack(
//                                   alignment: Alignment.center,
//                                   children: [
//                                     const Align(
//                                       alignment: Alignment.center,
//                                       child: Text(
//                                         'Build the Prayer',
//                                         style: TextStyle(
//                                           fontSize: 20,
//                                           fontWeight: FontWeight.w600,
//                                         ),
//                                       ),
//                                     ),
//                                   ],
//                                 ),
//                               ),
//                               Padding(
//                                 padding: const EdgeInsets.symmetric(
//                                   horizontal: 16,
//                                 ),
//                                 child: Text(
//                                   'Drag the words to create the correct sentence',
//                                   style: const TextStyle(
//                                     fontSize: 14,
//                                     fontWeight: FontWeight.w500,
//                                   ),
//                                   textAlign: TextAlign.center,
//                                 ),
//                               ),
//                               Padding(
//                                 padding: const EdgeInsets.symmetric(vertical: 20),
//                                 child: Wrap(
//                                   spacing: 8,
//                                   runSpacing: 10,
//                                   alignment: WrapAlignment.center,
//                                   children: List.generate(correctWords.length, (index) {
//                                     return DragTarget<DragData>(
//                                       onAccept: (dragData) {
//                                         setState(() {
//                                           String incomingWord = dragData.word;
//                                           int sourceIndex = dragData.sourceIndex;
//
//                                           if (placedWords[index] == null) {
//                                             if (sourceIndex != -1) {
//                                               placedWords[sourceIndex] = null;
//                                             }
//                                             placedWords[index] = incomingWord;
//                                           } else {
//                                             String? targetWord = placedWords[index];
//                                             placedWords[index] = incomingWord;
//                                             if (sourceIndex != -1) {
//                                               placedWords[sourceIndex] = targetWord;
//                                             }
//                                           }
//                                         });
//
//                                         // Check completion after placing
//                                         Future.delayed(const Duration(milliseconds: 100), () {
//                                           _checkCompletion();
//                                         });
//                                       },
//                                       builder: (context, candidateData, rejectedData) {
//                                         bool isHovering = candidateData.isNotEmpty;
//                                         String word = placedWords[index] ?? '';
//                                         double textWidth = _calculateTextWidth(word.isNotEmpty ? word : 'strength');
//                                         return Container(
//                                             height: 40,
//                                             width: textWidth + 24,
//                                             decoration: BoxDecoration(
//                                               gradient: isHovering
//                                                   ? LinearGradient(
//                                                   colors: [Color(0x80FFD288), Color(0x80B15600)]
//                                               )
//                                                   : LinearGradient(
//                                                   colors: [Color(0x80FFD288), Color(0x80B15600)]
//                                               ),
//                                               borderRadius: BorderRadius.circular(8),
//                                               border: Border.all(
//                                                 color: isHovering
//                                                     ? Color(0x80B15600)
//                                                     : Color(0x80FFD288),
//                                                 width: 2,
//                                               ),
//                                             ),
//                                             child: placedWords[index] != null
//                                                 ? Draggable<DragData>(
//                                               data: DragData(word: placedWords[index]!, sourceIndex: index),
//                                               feedback: Material(
//                                                 color: Colors.transparent,
//                                                 child: _buildWordChip(placedWords[index]!, true),
//                                               ),
//                                               childWhenDragging: Container(
//                                                 height: 40,
//                                                 width: textWidth + 24,
//                                                 decoration: BoxDecoration(
//                                                   color: Color(0x80FFD288),
//                                                   borderRadius: BorderRadius.circular(8),
//                                                   border: Border.all(
//                                                     color: Color(0x80FFD288),
//                                                     width: 2,
//                                                   ),
//                                                 ),
//                                                 child: Center(
//                                                   child: Icon(
//                                                     Icons.swap_horiz,
//                                                     color: Colors.grey[400],
//                                                     size: 20,
//                                                   ),
//                                                 ),
//                                               ),
//                                               child: Center(
//                                                 child: Text(
//                                                   placedWords[index]!,
//                                                   style: const TextStyle(
//                                                     fontSize: 15,
//                                                     fontWeight: FontWeight.w600,
//                                                     color: Colors.black,
//                                                   ),
//                                                 ),
//                                               ),
//                                             ) : SizedBox()
//                                         );
//                                       },
//                                     );
//                                   }),
//                                 ),
//                               ),
//                               Container(
//                                 margin: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
//                                 padding: const EdgeInsets.all(20),
//                                 decoration: BoxDecoration(
//                                   gradient: LinearGradient(
//                                     begin: Alignment.topLeft,
//                                     end: Alignment.bottomRight,
//                                     colors: [
//                                       Color(0x80FFD288).withOpacity(0.3),
//                                       Color(0x80B15600).withOpacity(0.3),
//                                       // Colors.purple[50]!,
//                                       // Colors.pink[50]!,
//                                     ],
//                                   ),
//                                   borderRadius: BorderRadius.circular(16),
//                                   border: Border.all(
//                                     color: Color(0x80FFD288),
//                                     width: 2,
//                                   ),
//                                 ),
//                                 child: Column(
//                                   children: [
//                                     Row(
//                                       mainAxisAlignment: MainAxisAlignment.center,
//                                       children: [
//                                         Icon(
//                                           Icons.apps,
//                                           color: Colors.black,
//                                           size: 22,
//                                         ),
//                                         const SizedBox(width: 8),
//                                         Text(
//                                           'Available Words',
//                                           style: const TextStyle(
//                                             fontSize: 16,
//                                             fontWeight: FontWeight.bold,
//                                           ),
//                                         ),
//                                       ],
//                                     ),
//                                     const SizedBox(height: 16),
//                                     Wrap(
//                                       spacing: 8,
//                                       runSpacing: 10,
//                                       alignment: WrapAlignment.center,
//                                       children: jumbledWords.map((word) {
//                                         bool isUsed = placedWords.contains(word);
//                                         return isUsed
//                                             ? const SizedBox.shrink()
//                                             : Draggable<DragData>(
//                                           data: DragData(word: word, sourceIndex: -1),
//                                           feedback: Material(
//                                             color: Colors.transparent,
//                                             child: _buildWordChip(word, true),
//                                           ),
//                                           childWhenDragging: Opacity(
//                                             opacity: 0.2,
//                                             child: _buildWordChip(word, false),
//                                           ),
//                                           child: _buildWordChip(word, false),
//                                         );
//                                       }).toList(),
//                                     ),
//                                   ],
//                                 ),
//                               ),
//                               Padding(
//                                 padding: const EdgeInsets.symmetric(horizontal: 16).copyWith(bottom: 16),
//                                 child: GestureDetector(
//                                   onTap: _resetGame,
//                                   child: Container(
//                                     width: double.infinity,
//                                     decoration: BoxDecoration(
//                                       gradient: LinearGradient(
//                                         colors: [Color(0x80FFD288), Color(0x80B15600)],
//                                       ),
//                                       borderRadius: BorderRadius.circular(8),
//                                     ),
//                                     child: Padding(
//                                       padding: const EdgeInsets.all(10.0),
//                                       child: Row(
//                                         mainAxisAlignment: MainAxisAlignment.center,
//                                         children: [
//                                           Icon(Icons.refresh),
//                                           SizedBox(width: 5,),
//                                           Text(
//                                             'Reset',
//                                             style: TextStyle(
//                                                 color: Colors.black,
//                                                 fontWeight: FontWeight.bold,
//                                                 fontSize: 16
//                                             ),
//                                           ),
//                                         ],
//                                       ),
//                                     ),
//                                   ),
//                                 ),
//                               ),
//                             ],
//                           ),
//                         ),
//                       ),
//                       // child: Showcase(
//                       //   key: _gameAreaKey,
//                       //   title: 'Play to Sleep Your Pet',
//                       //   description:
//                       //   'Select all the sheep to help your pet fall asleep! This is a fun counting game.',
//                       //   targetShapeBorder: RoundedRectangleBorder(
//                       //     borderRadius: BorderRadius.circular(16),
//                       //   ),
//                       //   tooltipBackgroundColor: const Color(0xFFFFD288),
//                       //   textColor: CupertinoColors.white,
//                       //   targetBorderRadius: BorderRadius.circular(16),
//                       //   overlayColor: CupertinoColors.black,
//                       //   overlayOpacity: 0.85,
//                       //   titleAlignment: AlignmentGeometry.centerLeft,
//                       //   titlePadding: const EdgeInsets.only(bottom: 10),
//                       //   disableDefaultTargetGestures: true,
//                       //   disableMovingAnimation: true,
//                       //   disableBarrierInteraction: true,
//                       //   titleTextStyle: AppTextStyle().commonTextStyle(
//                       //     fontSize: 16,
//                       //     appFontStyle: AppFontStyle.bold,
//                       //   ),
//                       //   descTextStyle: AppTextStyle().commonTextStyle(
//                       //     fontSize: 14,
//                       //     appFontStyle: AppFontStyle.medium,
//                       //   ),
//                       //   tooltipPadding: const EdgeInsets.all(16),
//                       //   child: Container(
//                       //     constraints: BoxConstraints(
//                       //       maxWidth: 390,
//                       //       maxHeight:
//                       //       MediaQuery.of(context).size.height * 0.85,
//                       //     ),
//                       //     decoration: BoxDecoration(
//                       //       color: res.themes.paleYellow,
//                       //       border: Border.all(
//                       //         color: Colors.transparent,
//                       //         width: 1,
//                       //       ),
//                       //       borderRadius: BorderRadius.circular(16),
//                       //     ),
//                       //     child: Column(
//                       //       mainAxisSize: MainAxisSize.min,
//                       //       children: [
//                       //         Padding(
//                       //           padding: const EdgeInsets.all(16),
//                       //           child: Stack(
//                       //             alignment: Alignment.center,
//                       //             children: [
//                       //               const Align(
//                       //                 alignment: Alignment.center,
//                       //                 child: Text(
//                       //                   'Count Sheep',
//                       //                   style: TextStyle(
//                       //                     fontSize: 20,
//                       //                     fontWeight: FontWeight.w600,
//                       //                   ),
//                       //                 ),
//                       //               ),
//                       //               // Align(
//                       //               //   alignment: Alignment.centerRight,
//                       //               //   child: GestureDetector(
//                       //               //     onTap: _cancelAndReturnToSleep,
//                       //               //     child: Container(
//                       //               //       width: 32,
//                       //               //       height: 32,
//                       //               //       decoration: BoxDecoration(
//                       //               //         color: Colors.black
//                       //               //             .withValues(alpha: 0.05),
//                       //               //         shape: BoxShape.circle,
//                       //               //       ),
//                       //               //       child: const Icon(
//                       //               //         Icons.close,
//                       //               //         size: 18,
//                       //               //         color: Color(0xFF666666),
//                       //               //       ),
//                       //               //     ),
//                       //               //   ),
//                       //               // ),
//                       //             ],
//                       //           ),
//                       //         ),
//                       //         Padding(
//                       //           padding: const EdgeInsets.symmetric(
//                       //             horizontal: 16,
//                       //           ),
//                       //           child: Text(
//                       //             _totalSheep > 0
//                       //                 ? 'Selected: $_selectedCount/$_totalSheep\nTap on all sheep to count them'
//                       //                 : 'Tap on all sheep to count them',
//                       //             style: const TextStyle(
//                       //               fontSize: 14,
//                       //               fontWeight: FontWeight.w500,
//                       //             ),
//                       //             textAlign: TextAlign.center,
//                       //           ),
//                       //         ),
//                       //         const SizedBox(height: 16),
//                       //         Flexible(
//                       //           child: ConstrainedBox(
//                       //             constraints: BoxConstraints(
//                       //               maxHeight: MediaQuery.of(context)
//                       //                   .size
//                       //                   .height *
//                       //                   0.5,
//                       //             ),
//                       //             child: RandomAnimalGrid(
//                       //               onAllSheepCounted: () {
//                       //                 // if (!_allSheepCounted) {
//                       //                 //   _confettiController.play();
//                       //                 //   ref
//                       //                 //       .read(videoControllerProvider
//                       //                 //       .notifier)
//                       //                 //       .handleAllShipsCounted();
//                       //                 //   Future.delayed(
//                       //                 //     const Duration(seconds: 3),
//                       //                 //         () {
//                       //                 //       _closeScreen();
//                       //                 //     },
//                       //                 //   );
//                       //                 // }
//                       //               },
//                       //               onSheepSelected: _handleSheepSelected,
//                       //             ),
//                       //           ),
//                       //         ),
//                       //         Padding(
//                       //           padding: const EdgeInsets.symmetric(
//                       //             horizontal: 16,
//                       //           ),
//                       //           child: Column(
//                       //             children: [
//                       //               TweenAnimationBuilder<double>(
//                       //                 duration: const Duration(
//                       //                   milliseconds: 300,
//                       //                 ),
//                       //                 curve: Curves.easeOut,
//                       //                 tween: Tween<double>(
//                       //                   begin: 0,
//                       //                   end: _totalSheep > 0
//                       //                       ? _selectedCount / _totalSheep
//                       //                       : 0,
//                       //                 ),
//                       //                 builder: (context, value, child) {
//                       //                   return LinearProgressIndicator(
//                       //                     value:
//                       //                     _totalSheep > 0 ? value : 0,
//                       //                     backgroundColor:
//                       //                     Colors.grey[300],
//                       //                     valueColor:
//                       //                     AlwaysStoppedAnimation<
//                       //                         Color>(
//                       //                       value >= 1.0
//                       //                           ? Colors.green
//                       //                           : const Color(0xFFFFD288),
//                       //                     ),
//                       //                     minHeight: 12,
//                       //                     borderRadius:
//                       //                     BorderRadius.circular(6),
//                       //                   );
//                       //                 },
//                       //               ),
//                       //               const SizedBox(height: 8),
//                       //               Text(
//                       //                 _totalSheep > 0
//                       //                     ? '$_selectedCount / $_totalSheep Sheep Counted'
//                       //                     : '$_selectedCount Sheep Counted',
//                       //                 style: const TextStyle(
//                       //                   fontSize: 14,
//                       //                   fontWeight: FontWeight.w600,
//                       //                 ),
//                       //               ),
//                       //             ],
//                       //           ),
//                       //         ),
//                       //         const SizedBox(height: 16),
//                       //       ],
//                       //     ),
//                       //   ),
//                       // ),
//                     ),
//                   ),
//                   Align(
//                     alignment: Alignment.topCenter,
//                     child: ConfettiWidget(
//                       confettiController: _confettiController,
//                       blastDirectionality: BlastDirectionality.explosive,
//                       shouldLoop: false,
//                       colors: const [
//                         Colors.green,
//                         Colors.blue,
//                         Colors.pink,
//                         Colors.orange,
//                         Colors.purple,
//                       ],
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ),
//         ),
//       ),
//     ) : SizedBox();
//   }
//
//   Widget commonShowcase({
//     required GlobalKey showcaseKey,
//     required String title,
//     required String description,
//     required Widget child,
//     required BorderRadius targetBorderRadius,
//     required ShapeBorder targetShapeBorder,
//     bool disableBarrierInteraction = false,
//   }) {
//     final showcaseManager = ref.read(showcaseFlowProvider.notifier);
//
//     return Showcase.withWidget(
//       key: showcaseKey,
//       targetShapeBorder: targetShapeBorder,
//       targetBorderRadius: targetBorderRadius,
//       overlayColor: Colors.black,
//       overlayOpacity: 0.85,
//       disableDefaultTargetGestures: true,
//       disableMovingAnimation: true,
//       disableBarrierInteraction: disableBarrierInteraction,
//       container: Container(
//         width: MediaQuery.of(context).size.width,
//         margin: const EdgeInsets.symmetric(horizontal: 16),
//         padding: const EdgeInsets.all(16),
//         decoration: BoxDecoration(
//           color: const Color(0xFFFFD288),
//           borderRadius: BorderRadius.circular(12),
//         ),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             Row(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               mainAxisAlignment: MainAxisAlignment.spaceBetween,
//               children: [
//                 Text(
//                   title,
//                   style: AppTextStyle().commonTextStyle(
//                     fontSize: 16,
//                     appFontStyle: AppFontStyle.bold,
//                   ),
//                 ),
//
//                 GestureDetector(
//                   onTap: () {
//                     print("ShowcaseViewShowcaseView${ MediaQuery.of(context).size.height}");
//                     ShowcaseView.get().dismiss();
//                     ref
//                         .read(countSheepProvider.notifier)
//                         .notifyChanges(
//                       CountSheepModel(showCountSheepScreen: false, sheepCount: 0),
//                     );
//                     showcaseManager.skipAllShowcases(context);
//                   },
//                   child: Text(
//                     "Skip",
//                     style: AppTextStyle().commonTextStyle(
//                       fontSize: 13,
//                       appFontStyle: AppFontStyle.bold,
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//             const SizedBox(height: 10),
//             Text(
//               description,
//               style: AppTextStyle().commonTextStyle(
//                 fontSize: 14,
//                 appFontStyle: AppFontStyle.medium,
//               ),
//             ),
//           ],
//         ),
//       ),
//       child: child,
//     );
//   }
//
//   Widget _buildWordChip(String word, bool isDragging) {
//     double textWidth = _calculateTextWidth(word);
//     return Container(
//       height: 40,
//       width: textWidth + 24,
//       decoration: BoxDecoration(
//         color: Color(0x80B15600),
//         borderRadius: BorderRadius.circular(8),
//         border: Border.all(
//           color: Color(0x80FFD288),
//           width: 1.5,
//         ),
//       ),
//       child: Center(
//         child: Text(
//           word,
//           style: const TextStyle(
//             color: Colors.white,
//             fontSize: 15,
//             fontWeight: FontWeight.w600,
//             letterSpacing: 0.3,
//           ),
//         ),
//       ),
//     );
//   }
//
//   double _calculateTextWidth(String text) {
//     final textPainter = TextPainter(
//       text: TextSpan(
//         text: text,
//         style: const TextStyle(
//           fontSize: 15,
//           fontWeight: FontWeight.w500,
//         ),
//       ),
//       maxLines: 1,
//       textDirection: TextDirection.ltr,
//     )..layout();
//     return textPainter.width;
//   }
// }
//
// class DragData {
//   final String word;
//   final int sourceIndex;
//
//   DragData({required this.word, required this.sourceIndex});
// }


import 'dart:async';
import 'dart:developer';
import 'dart:math';
import 'dart:ui';

import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:showcaseview/showcaseview.dart';
import 'package:whiskers_flutter_app/src/provider.dart';
import 'package:whiskers_flutter_app/src/styles/resources.dart';
import 'package:whiskers_flutter_app/src/styles/utils/app_styles.dart';
import 'package:whiskers_flutter_app/src/util/app_showcase.dart';
import 'package:whiskers_flutter_app/src/widgets/common_widgets/random_animal_grid.dart';

import '../../common_utility/common_utility.dart';
import '../../models/count_sheep_model.dart';
import '../../viewmodel/video/gif_controller.dart';

class CountSheepScreen extends ConsumerStatefulWidget {
  const CountSheepScreen({super.key});

  @override
  ConsumerState<CountSheepScreen> createState() => _CountSheepScreenState();
}

class _CountSheepScreenState extends ConsumerState<CountSheepScreen> {
  late ConfettiController _confettiController;
  // Showcase keys
  final GlobalKey _gameAreaKey = GlobalKey();
  bool _sheepGameShowcaseShown = false;

  // List of all available sentences
  final List<String> allSentences = [
    "The joy of the Lord is my strength.",
    "Trust in the Lord with all your heart.",
    "Be still and know that I am God.",
    "I can do all things through Christ.",
    "The Lord is my shepherd I shall not want.",
    "God is our refuge and strength.",
    "Give thanks to the Lord for He is good.",
    "Love your neighbor as yourself.",
  ];

  String currentSentence = "";
  int currentSentenceIndex = -1;
  List<String> correctWords = [];
  List<String> jumbledWords = [];
  List<String?> placedWords = [];
  bool showConfetti = false;
  late final Resources _res;

  @override
  void initState() {
    super.initState();
    _selectRandomSentence();
    _initializeGame();
    _confettiController = ConfettiController(
      duration: const Duration(seconds: 5),
    );
    _res = ref.read(resourceProvider);
  }

  Future<void> _checkAndShowSheepGameShowcase() async {
    final showcaseManager = ref.read(showcaseFlowProvider.notifier);

    if (showcaseManager.shouldShowSheepGameShowcase() &&
        !_sheepGameShowcaseShown) {
      await Future.delayed(const Duration(milliseconds: 500));

      if (mounted) {
        _sheepGameShowcaseShown = true;
        showcaseManager.setShowcaseRunning(true);
        ShowcaseView.get().startShowCase([_gameAreaKey]);
      }
    }
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  // Select a random sentence from the list
  void _selectRandomSentence() {
    final random = Random();
    currentSentenceIndex = random.nextInt(allSentences.length);
    currentSentence = allSentences[currentSentenceIndex];
  }

  void _initializeGame() {
    correctWords = currentSentence.replaceAll('.', '').split(' ');
    jumbledWords = List.from(correctWords);
    jumbledWords.shuffle();
    placedWords = List.filled(correctWords.length, null);
    showConfetti = false;
  }

  void _resetGame() {
    setState(() {
      _initializeGame();
    });
  }

  // Reset with a new random sentence
  void _resetWithNewSentence() {
    setState(() {
      _selectRandomSentence();
      _initializeGame();
    });
  }

  bool _checkAnswer() {
    for (int i = 0; i < correctWords.length; i++) {
      if (placedWords[i] != correctWords[i]) {
        return false;
      }
    }
    return placedWords.every((word) => word != null);
  }

  Future<void> _checkCompletion() async {
    // Check if all boxes are filled
    if (placedWords.every((word) => word != null)) {
      // Check if answer is correct
      if (_checkAnswer()) {
        setState(() {
          showConfetti = true;
        });
        _confettiController.play();

        ref.read(videoControllerProvider.notifier).handleAllShipsCounted();

        await Future.delayed(const Duration(seconds: 2), () {
          ref.read(sleepImageProvider.notifier).updateImage(sleepCatImg);
          ref.read(countSheepProvider.notifier).notifyChanges(
            CountSheepModel(showCountSheepScreen: false, sheepCount: 0),
          );
          _resetWithNewSentence(); // Reset with new sentence for next time
        });
      } else {
        // Show incorrect dialog and reset with SAME sentence
        Future.delayed(const Duration(milliseconds: 300), () {
          _showIncorrectDialog();
        });
      }
    }
  }

  void _showIncorrectDialog() {
    if (!mounted) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _res.themes.paleGrey,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "Incorrect Sentence",
              style: AppTextStyle().commonTextStyle(
                fontSize: 18,
                appFontStyle: AppFontStyle.bold,
                textColor: _res.themes.blackPure,
              ),
            ),
          ],
        ),
        contentPadding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
        content: Text(
          "The Sentence is not in the correct order",
          style: AppTextStyle().commonTextStyle(
            textColor: _res.themes.black120,
          ),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
        actions: [
          GestureDetector(
            onTap: () async {
              Navigator.pop(context);
              _resetGame(); // Keep the same sentence for retry
            },
            child: Container(
              height: 45,
              decoration: BoxDecoration(
                gradient: _res.themes.buttonGradient,
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFD7A86E).withOpacity(0.3),
                    blurRadius: 6,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  "Try Again",
                  style: AppTextStyle().commonTextStyle(
                    textColor: _res.themes.blackPure,
                    appFontStyle: AppFontStyle.bold,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _cancelAndReturnToSleep() {
    ref
        .read(countSheepProvider.notifier)
        .notifyChanges(
          CountSheepModel(showCountSheepScreen: false, sheepCount: 0),
        );
  }

  @override
  Widget build(BuildContext context) {
    final Resources res = ref.read(resourceProvider);
    final bool showCountSheepScreen =
        ref.watch(countSheepProvider).showCountSheepScreen ?? false;

    final int providerSheepCount = ref.watch(
      countSheepProvider.select((value) => value.sheepCount ?? 0),
    );

    Future.microtask(() {
      _checkAndShowSheepGameShowcase();
    });

    return showCountSheepScreen ? WillPopScope(
      onWillPop: () async {
        _cancelAndReturnToSleep();
        return false;
      },
      child: Material(
        color: Colors.transparent,
        child: GestureDetector(
          onTap: () {
            _cancelAndReturnToSleep();
          },
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
            child: Container(
              width: double.infinity,
              height: double.infinity,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: <Color>[
                    Color.fromRGBO(0, 0, 0, 0.3),
                    Color.fromRGBO(0, 0, 0, 0.3),
                  ],
                ),
                border: Border.all(color: Colors.black, width: 1),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  GestureDetector(
                    onTap: () {},
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: MediaQuery.of(context).padding.top + 16,
                      ),
                      child: commonShowcase(
                        showcaseKey: _gameAreaKey,
                        targetBorderRadius: BorderRadius.circular(16),
                        targetShapeBorder: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        disableBarrierInteraction: true,
                        title: 'Play Build the Prayer',
                        description:
                        'Drag the words to create the correct sentence',
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    const Align(
                                      alignment: Alignment.center,
                                      child: Text(
                                        'Build the Prayer',
                                        style: TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                child: Text(
                                  'Drag the words to create the correct sentence',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 20),
                                child: Wrap(
                                  spacing: 8,
                                  runSpacing: 10,
                                  alignment: WrapAlignment.center,
                                  children: List.generate(correctWords.length, (index) {
                                    return DragTarget<DragData>(
                                      onAccept: (dragData) {
                                        setState(() {
                                          String incomingWord = dragData.word;
                                          int sourceIndex = dragData.sourceIndex;

                                          if (placedWords[index] == null) {
                                            if (sourceIndex != -1) {
                                              placedWords[sourceIndex] = null;
                                            }
                                            placedWords[index] = incomingWord;
                                          } else {
                                            String? targetWord = placedWords[index];
                                            placedWords[index] = incomingWord;
                                            if (sourceIndex != -1) {
                                              placedWords[sourceIndex] = targetWord;
                                            }
                                          }
                                        });

                                        // Check completion after placing
                                        Future.delayed(const Duration(milliseconds: 100), () {
                                          _checkCompletion();
                                        });
                                      },
                                      builder: (context, candidateData, rejectedData) {
                                        bool isHovering = candidateData.isNotEmpty;
                                        String word = placedWords[index] ?? '';
                                        double textWidth = _calculateTextWidth(word.isNotEmpty ? word : 'strength');
                                        return Container(
                                            height: 40,
                                            width: textWidth + 24,
                                            decoration: BoxDecoration(
                                              gradient: isHovering
                                                  ? LinearGradient(
                                                  colors: [Color(0x80FFD288), Color(0x80B15600)]
                                              )
                                                  : LinearGradient(
                                                  colors: [Color(0x80FFD288), Color(0x80B15600)]
                                              ),
                                              borderRadius: BorderRadius.circular(8),
                                              border: Border.all(
                                                color: isHovering
                                                    ? Color(0x80B15600)
                                                    : Color(0x80FFD288),
                                                width: 2,
                                              ),
                                            ),
                                            child: placedWords[index] != null
                                                ? Draggable<DragData>(
                                              data: DragData(word: placedWords[index]!, sourceIndex: index),
                                              feedback: Material(
                                                color: Colors.transparent,
                                                child: _buildWordChip(placedWords[index]!, true),
                                              ),
                                              childWhenDragging: Container(
                                                height: 40,
                                                width: textWidth + 24,
                                                decoration: BoxDecoration(
                                                  color: Color(0x80FFD288),
                                                  borderRadius: BorderRadius.circular(8),
                                                  border: Border.all(
                                                    color: Color(0x80FFD288),
                                                    width: 2,
                                                  ),
                                                ),
                                                child: Center(
                                                  child: Icon(
                                                    Icons.swap_horiz,
                                                    color: Colors.grey[400],
                                                    size: 20,
                                                  ),
                                                ),
                                              ),
                                              child: Center(
                                                child: Text(
                                                  placedWords[index]!,
                                                  style: const TextStyle(
                                                    fontSize: 15,
                                                    fontWeight: FontWeight.w600,
                                                    color: Colors.black,
                                                  ),
                                                ),
                                              ),
                                            ) : SizedBox()
                                        );
                                      },
                                    );
                                  }),
                                ),
                              ),
                              Container(
                                margin: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      Color(0x80FFD288).withOpacity(0.3),
                                      Color(0x80B15600).withOpacity(0.3),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: Color(0x80FFD288),
                                    width: 2,
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.apps,
                                          color: Colors.black,
                                          size: 22,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          'Available Words',
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 16),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 10,
                                      alignment: WrapAlignment.center,
                                      children: jumbledWords.map((word) {
                                        bool isUsed = placedWords.contains(word);
                                        return isUsed
                                            ? const SizedBox.shrink()
                                            : Draggable<DragData>(
                                          data: DragData(word: word, sourceIndex: -1),
                                          feedback: Material(
                                            color: Colors.transparent,
                                            child: _buildWordChip(word, true),
                                          ),
                                          childWhenDragging: Opacity(
                                            opacity: 0.2,
                                            child: _buildWordChip(word, false),
                                          ),
                                          child: _buildWordChip(word, false),
                                        );
                                      }).toList(),
                                    ),
                                  ],
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 16).copyWith(bottom: 16),
                                child: GestureDetector(
                                  onTap: _resetGame,
                                  child: Container(
                                    width: double.infinity,
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [Color(0x80FFD288), Color(0x80B15600)],
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.all(10.0),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(Icons.refresh),
                                          SizedBox(width: 5,),
                                          Text(
                                            'Reset',
                                            style: TextStyle(
                                                color: Colors.black,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 16
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.topCenter,
                    child: ConfettiWidget(
                      confettiController: _confettiController,
                      blastDirectionality: BlastDirectionality.explosive,
                      shouldLoop: false,
                      colors: const [
                        Colors.green,
                        Colors.blue,
                        Colors.pink,
                        Colors.orange,
                        Colors.purple,
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ) : SizedBox();
  }

  Widget commonShowcase({
    required GlobalKey showcaseKey,
    required String title,
    required String description,
    required Widget child,
    required BorderRadius targetBorderRadius,
    required ShapeBorder targetShapeBorder,
    bool disableBarrierInteraction = false,
  }) {
    final showcaseManager = ref.read(showcaseFlowProvider.notifier);

    return Showcase.withWidget(
      key: showcaseKey,
      targetShapeBorder: targetShapeBorder,
      targetBorderRadius: targetBorderRadius,
      overlayColor: Colors.black,
      overlayOpacity: 0.85,
      disableDefaultTargetGestures: true,
      disableMovingAnimation: true,
      disableBarrierInteraction: disableBarrierInteraction,
      container: Container(
        width: MediaQuery.of(context).size.width,
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFFFD288),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: AppTextStyle().commonTextStyle(
                    fontSize: 16,
                    appFontStyle: AppFontStyle.bold,
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    print("ShowcaseViewShowcaseView${ MediaQuery.of(context).size.height}");
                    ShowcaseView.get().dismiss();
                    ref
                        .read(countSheepProvider.notifier)
                        .notifyChanges(
                      CountSheepModel(showCountSheepScreen: false, sheepCount: 0),
                    );
                    showcaseManager.skipAllShowcases(context);
                  },
                  child: Text(
                    "Skip",
                    style: AppTextStyle().commonTextStyle(
                      fontSize: 13,
                      appFontStyle: AppFontStyle.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              description,
              style: AppTextStyle().commonTextStyle(
                fontSize: 14,
                appFontStyle: AppFontStyle.medium,
              ),
            ),
          ],
        ),
      ),
      child: child,
    );
  }

  Widget _buildWordChip(String word, bool isDragging) {
    double textWidth = _calculateTextWidth(word);
    return Container(
      height: 40,
      width: textWidth + 24,
      decoration: BoxDecoration(
        color: Color(0x80B15600),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: Color(0x80FFD288),
          width: 1.5,
        ),
      ),
      child: Center(
        child: Text(
          word,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.3,
          ),
        ),
      ),
    );
  }

  double _calculateTextWidth(String text) {
    final textPainter = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w500,
        ),
      ),
      maxLines: 1,
      textDirection: TextDirection.ltr,
    )..layout();
    return textPainter.width;
  }
}

class DragData {
  final String word;
  final int sourceIndex;

  DragData({required this.word, required this.sourceIndex});
}