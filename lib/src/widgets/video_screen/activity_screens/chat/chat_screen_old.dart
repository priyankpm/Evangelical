// import 'dart:developer';
// import 'dart:io';
// import 'dart:ui' as ui;
//
// import 'package:flutter/material.dart';
// import 'package:hooks_riverpod/hooks_riverpod.dart';
// import 'package:jumping_dot/jumping_dot.dart';
// import 'package:showcaseview/showcaseview.dart';
// import 'package:whiskers_flutter_app/src/enum/pet_activity_enum.dart';
// import 'package:whiskers_flutter_app/src/logger/log_handler.dart';
// import 'package:whiskers_flutter_app/src/models/activity_model.dart';
// import 'package:whiskers_flutter_app/src/provider.dart';
// import 'package:whiskers_flutter_app/src/services/SharedPreferencesService.dart';
// import 'package:whiskers_flutter_app/src/styles/resources.dart';
// import 'package:whiskers_flutter_app/src/styles/utils/app_styles.dart';
// import 'package:whiskers_flutter_app/src/util/app_image_helper.dart';
// import 'package:whiskers_flutter_app/src/util/app_showcase.dart';
// import 'package:whiskers_flutter_app/src/viewmodel/personality_screen/personality_viewmodel.dart';
// import 'package:whiskers_flutter_app/src/widgets/video_screen/activity_screens/chat/chat_extra_option.dart';
// import 'package:whiskers_flutter_app/src/widgets/video_screen/activity_screens/chat/chat_gif_controller.dart';
//
// import '../../../../common_utility/common_utility.dart';
// import '../../../../models/chat_message_model.dart';
// import '../../../../provider/providers.dart';
// import '../../../../viewmodel/video/gif_controller.dart';
//
// final Map<int, String> _defaultImages = {
//   0: 'assets/samples/living.jpg',
//   1: 'assets/samples/bedroom.jpg',
//   2: 'assets/samples/kitchen.jpg',
// };
//
// class ChatScreen extends ConsumerStatefulWidget {
//   const ChatScreen({super.key});
//
//   @override
//   ConsumerState<ChatScreen> createState() => _ChatScreenState();
// }
//
// class _ChatScreenState extends ConsumerState<ChatScreen>
//     with WidgetsBindingObserver {
//   final TextEditingController _chatController = TextEditingController();
//   DraggableScrollableController? _sheetController;
//   ScrollController? _listScrollController;
//   bool _isInitialLoading = true;
//
//   late Resources res;
//   bool _isExpanded = true;
//   bool _sheetVisible = true;
//   double _lastSheetSize = 1.0;
//   Offset _petOffset = const Offset(20, 80);
//   int _gifKey = 0;
//
//   final GlobalKey _textFieldKey = GlobalKey();
//   final GlobalKey _sendButtonKey = GlobalKey();
//
//   // Tracks previous bottom inset to detect keyboard open/close changes
//   double _prevViewInsetsBottom = 0.0;
//
//   bool _showcaseShown = false;
//   String _petName = "Pet";
//   String _petType = "";
//
//   @override
//   void initState() {
//     super.initState();
//     // Register for metrics changes to detect keyboard visibility reliably
//     WidgetsBinding.instance.addObserver(this);
//     res = ref.read(resourceProvider);
//     ref.read(chatViewModelProvider.notifier).init();
//
//     _sheetController = DraggableScrollableController();
//     _chatController.addListener(() {
//       setState(() {});
//     });
//
//     WidgetsBinding.instance.addPostFrameCallback((_) async {
//       ref.read(videoControllerProvider.notifier).updateCurrentScreen('chat');
//       _sheetController?.addListener(_onSheetChanged);
//       _petType = await SharedPreferencesService().getPetType() ?? 'dog';
//
//       await _loadPetName();
//       await ref
//           .read(chatViewModelProvider.notifier)
//           .syncMessagesFromServer(context);
//       await Future.delayed(const Duration(milliseconds: 400));
//
//       await _scrollToBottom(jumpIfFirst: true);
//       if (mounted) {
//         await _scrollToBottom(jumpIfFirst: true);
//         setState(() => _isInitialLoading = false);
//         _checkAndShowShowcase();
//       }
//     });
//   }
//
//   @override
//   void didChangeMetrics() {
//     super.didChangeMetrics();
//     // Use the window insets (physical pixels) converted to logical pixels
//     final bottomLogical =
//         ui.window.viewInsets.bottom / ui.window.devicePixelRatio;
//
//     // Detect state transitions: closed (0) -> opened (>0) and opened -> closed
//     if (bottomLogical > 0 && _prevViewInsetsBottom == 0) {
//       // keyboard opened
//       mlog.d('keyboard opened');
//
//       // If sheet is visible, hide it when keyboard opens.
//       if (_sheetVisible) {
//         WidgetsBinding.instance.addPostFrameCallback((_) {
//           if (mounted && _sheetVisible) {
//             try {
//               _showOrHideSheet();
//             } catch (e, st) {
//               mlog.e('Error hiding sheet on keyboard open: $e\n$st');
//             }
//           }
//         });
//       }
//     } else if (bottomLogical == 0 && _prevViewInsetsBottom > 0) {
//       // keyboard closed
//       mlog.d('keyboard closed');
//
//       // If sheet was hidden, show it back when keyboard closes.
//       if (!_sheetVisible) {
//         WidgetsBinding.instance.addPostFrameCallback((_) {
//           if (mounted && !_sheetVisible) {
//             try {
//               _showOrHideSheet();
//             } catch (e, st) {
//               mlog.e('Error showing sheet on keyboard close: $e\n$st');
//             }
//           }
//         });
//       }
//     }
//
//     _prevViewInsetsBottom = bottomLogical;
//   }
//
//   Future<void> _loadPetName() async {
//     final prefsService = ref.read(sharedPreferencesServiceProvider);
//     final name = await prefsService.getPetName() ?? "Pet";
//     setState(() {
//       _petName = name;
//     });
//   }
//
//   Future<void> _checkAndShowShowcase() async {
//     final messages = ref.read(chatViewModelProvider);
//     final showcaseManager = ref.read(showcaseFlowProvider.notifier);
//     if (messages.isEmpty &&
//         showcaseManager.shouldShowChatScreenShowcase() &&
//         !_showcaseShown) {
//       _chatController.text = "Hi $_petName";
//       await Future.delayed(const Duration(milliseconds: 500));
//       if (mounted) {
//         _showcaseShown = true;
//         showcaseManager.setShowcaseRunning(true);
//         ShowcaseView.get().startShowCase([_textFieldKey, _sendButtonKey]);
//       }
//     }
//   }
//
//   void _onSheetChanged() {
//     if (!mounted || _sheetController == null) return;
//
//     final size = _sheetController!.size;
//     if (_sheetVisible) {
//       _lastSheetSize = size;
//     }
//     final newExpanded = size >= 0.95;
//     if (_isExpanded != newExpanded) {
//       setState(() {
//         _isExpanded = newExpanded;
//         _gifKey++;
//       });
//     }
//   }
//
//   String _getLivingRoomImage() {
//     final backgroundState = ref.read(useBackgroundImageProvider);
//     if (backgroundState.isNotEmpty &&
//         backgroundState.imageExistsAt(backgroundState.currentIndex)) {
//       final livingRoomPath = backgroundState.getImageAt(
//         backgroundState.currentIndex,
//       )!;
//       if (!livingRoomPath.startsWith('assets/')) {
//         final file = File(livingRoomPath);
//         if (file.existsSync()) {
//           return livingRoomPath;
//         }
//       } else {
//         return livingRoomPath;
//       }
//     }
//
//     return _defaultImages[_defaultImages.length < 3
//         ? backgroundState.currentIndex
//         : 0]!;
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
//     return AppImageHelper.buildImage(imagePath, boxFit: fit);
//   }
//
//   Future<void> _sendMessage() async {
//     final message = _chatController.text.trim();
//     if (message.isEmpty) return;
//     _chatController.clear();
//
//     await ref
//         .read(chatViewModelProvider.notifier)
//         .sendMessage(message, context);
//
//     final messages = ref.read(chatViewModelProvider);
//     if (messages.length <= 2) {
//       final showcaseManager = ref.read(showcaseFlowProvider.notifier);
//       await showcaseManager.completeChatScreenShowcase(context);
//       log("Chat screen showcase completed, updated to stage-2");
//     }
//
//     await Future.delayed(const Duration(milliseconds: 100));
//     _scrollToBottom(jumpIfFirst: false);
//   }
//
//   Future<void> _scrollToBottom({bool jumpIfFirst = false}) async {
//     if (!mounted || _listScrollController == null) return;
//
//     await Future.delayed(const Duration(milliseconds: 150));
//     if (!mounted || !_listScrollController!.hasClients) return;
//
//     final position = _listScrollController!.position;
//     final maxExtent = position.maxScrollExtent;
//
//     if (jumpIfFirst) {
//       WidgetsBinding.instance.addPostFrameCallback((_) {
//         if (mounted && _listScrollController!.hasClients) {
//           try {
//             _listScrollController!.jumpTo(maxExtent);
//           } catch (_) {}
//         }
//       });
//     } else {
//       _listScrollController!.animateTo(
//         maxExtent,
//         duration: const Duration(milliseconds: 300),
//         curve: Curves.easeOutCubic,
//       );
//     }
//   }
//
//   void _toggleSheetExpansion() {
//     if (_sheetController == null) return;
//
//     final currentSize = _sheetController!.size;
//     final targetSize = currentSize >= 0.95 ? 0.5 : 1.0;
//
//     _sheetController!.animateTo(
//       targetSize,
//       duration: const Duration(milliseconds: 400),
//       curve: Curves.easeInOutCubic,
//     );
//   }
//
//   void _showOrHideSheet() {
//     if (_sheetVisible) {
//       // hiding
//       setState(() {
//         _sheetVisible = false;
//       });
//       WidgetsBinding.instance.addPostFrameCallback((_) {
//         _sheetController
//             ?.animateTo(
//               0.0,
//               duration: const Duration(milliseconds: 400),
//               curve: Curves.easeInOutCubic,
//             )
//             .then((_) {
//               if (mounted) {
//                 _sheetController?.removeListener(_onSheetChanged);
//                 _sheetController?.dispose();
//                 setState(() {
//                   _sheetController = null;
//                 });
//               }
//             });
//       });
//     } else {
//       // showing
//       setState(() {
//         _sheetVisible = true;
//         _sheetController = DraggableScrollableController();
//       });
//       WidgetsBinding.instance.addPostFrameCallback((_) {
//         _sheetController?.addListener(_onSheetChanged);
//         _sheetController?.animateTo(
//           _lastSheetSize,
//           duration: const Duration(milliseconds: 400),
//           curve: Curves.easeInOutCubic,
//         );
//         _scrollToBottom();
//       });
//     }
//   }
//
//   final GlobalKey _petWithBackgroundKey = GlobalKey();
//
//   @override
//   void dispose() {
//     _sheetController?.removeListener(_onSheetChanged);
//     _chatController.dispose();
//     _sheetController?.dispose();
//     WidgetsBinding.instance.removeObserver(this);
//     super.dispose();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final messages = ref.watch(chatViewModelProvider);
//     final isTyping = ref.read(chatViewModelProvider.notifier).isTyping;
//     final videoController = ref.read(videoControllerProvider);
//     final screenHeight = MediaQuery.of(context).size.height;
//     final screenWidth = MediaQuery.of(context).size.width;
//     ref.watch(personalityProvider);
//     final personalityViewModel = ref.read(personalityProvider.notifier);
//     final isTablet = MediaQuery.of(context).size.shortestSide >= 600;
//
//     return Scaffold(
//       backgroundColor: const Color(0xFFF5E1C0),
//       bottomNavigationBar: _buildSendMsgRow(
//         context,
//         personalityViewModel,
//         messages,
//       ),
//       body: Stack(
//         children: [
//           if (!_isExpanded)
//             Positioned.fill(
//               child: _buildSafeImage(
//                 _getLivingRoomImage(),
//                 height: screenHeight,
//                 width: screenWidth,
//                 fit: BoxFit.cover,
//               ),
//             ),
//
//           if (!_isExpanded)
//             Positioned.fill(
//               child: BackdropFilter(
//                 filter: ui.ImageFilter.blur(sigmaX: 0.0, sigmaY: 0.0),
//                 child: Container(color: Colors.transparent),
//               ),
//             ),
//
//           if (!_isExpanded)
//             Positioned(
//               left: 0,
//               right: 0,
//               top: isTablet ? 0 : MediaQuery.of(context).size.height * 0.03,
//               child: isTablet
//                   ? Container(
//                       height: MediaQuery.of(context).size.height * 0.45,
//                       alignment: Alignment.topCenter,
//                       child: Center(
//                         child: KeyedSubtree(
//                           key: ValueKey(
//                             'main_gif_${ref.read(chatGifControllerProvider.notifier).currentGifPath}_$_gifKey',
//                           ),
//                           child:
//                               videoController.currentState ==
//                                   stateSleeping
//                               ? SizedBox()
//                               : AppImageHelper.buildImage(
//                                   ref
//                                       .read(chatGifControllerProvider.notifier)
//                                       .currentGifPath,
//                                 ),
//                         ),
//                       ),
//                     )
//                   : Container(
//                       height: MediaQuery.of(context).size.height * 0.40,
//                       alignment: Alignment.topCenter,
//                       child: KeyedSubtree(
//                         key: ValueKey(
//                           'main_gif_${ref.read(chatGifControllerProvider.notifier).currentGifPath}_$_gifKey',
//                         ),
//                         child:
//                             videoController.currentState ==
//                                 stateSleeping
//                             ? SizedBox()
//                             : AppImageHelper.buildImage(
//                                 ref
//                                     .read(chatGifControllerProvider.notifier)
//                                     .currentGifPath,
//                               ),
//                       ),
//                     ),
//             ),
//
//           // Screenshot content (hidden off-screen)
//           screenShotContent(
//             screenWidth,
//             screenHeight,
//             _getLivingRoomImage(),
//             videoController,
//           ),
//           DraggableScrollableSheet(
//             key: const ValueKey('draggable_sheet'),
//             controller: _sheetController,
//             initialChildSize: _sheetVisible ? (_lastSheetSize) : 0.0,
//             minChildSize: _sheetVisible ? (0.45) : 0.0,
//             maxChildSize: 1,
//             snap: true,
//             builder: (context, scrollController) {
//               return _buildChatPanel(messages, isTyping, scrollController);
//             },
//           ),
//           // Positioned(
//           //   top: 50,
//           //   right: 20,
//           //   child: ElevatedButton(
//           //     onPressed: _showOrHideSheet,
//           //     child: const Text('Toggle Sheet'),
//           //   ),
//           // ),
//           if (_isExpanded)
//             _buildFloatingPet(
//               videoController,
//               screenWidth,
//               _getLivingRoomImage(),
//             ),
//         ],
//       ),
//     );
//   }
//
//   Widget screenShotContent(
//     double screenWidth,
//     double screenHeight,
//     String livingRoomImagePath,
//     VideoControllerState videoController,
//   ) {
//     return Positioned(
//       top: -10000,
//       left: (screenWidth - screenHeight * 0.33) / 2,
//       child: RepaintBoundary(
//         key: _petWithBackgroundKey,
//         child: Container(
//           width: screenHeight * 0.33,
//           height: screenHeight * 0.33,
//           clipBehavior: Clip.hardEdge,
//           decoration: BoxDecoration(borderRadius: BorderRadius.circular(0)),
//           child: Stack(
//             children: [
//               Positioned.fill(
//                 child: _buildSafeImage(
//                   _getLivingRoomImage(),
//                   height: screenHeight,
//                   width: screenWidth,
//                   fit: BoxFit.cover,
//                 ),
//               ),
//               Positioned.fill(
//                 child: BackdropFilter(
//                   filter: ui.ImageFilter.blur(sigmaX: 0.0, sigmaY: 0.0),
//                   child: Container(color: Colors.transparent),
//                 ),
//               ),
//               Positioned.fill(
//                 child: Builder(
//                   builder: (context) {
//                     return videoController.currentState ==
//                             stateSleeping
//                         ? SizedBox()
//                         : AppImageHelper.buildImage(
//                             ref
//                                 .read(chatGifControllerProvider.notifier)
//                                 .currentGifPath,
//                           );
//                   },
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
//
//   Widget _buildSendMsgRow(
//     BuildContext context,
//     PersonalityViewModel viewModel,
//     List<ChatMessageModel> messages,
//   ) {
//     final gestureInset = MediaQuery.of(context).systemGestureInsets.bottom;
//     final chatViewModel = ref.watch(chatViewModelProvider.notifier);
//     final isSendingMessage = chatViewModel.isSendingMessage;
//     final showcaseState = ref.read(showcaseFlowProvider);
//     return Container(
//       color: const Color(0xFFF6F6F6),
//       child: IntrinsicHeight(
//         child: Column(
//           children: [
//             const Divider(color: Color(0XFFD1D1D6), height: 0),
//             Padding(
//               padding: EdgeInsets.only(
//                 left: 16,
//                 right: 16,
//                 top: 12,
//                 bottom: MediaQuery.of(context).viewInsets.bottom > 0
//                     ? 12
//                     : gestureInset + 10,
//               ),
//               child:
//                   ref.watch(videoControllerProvider).currentState ==
//                       stateSleeping
//                   ? GestureDetector(
//                       onTap: () {
//                         ref
//                             .read(videoScreenActivityProvider.notifier)
//                             .notifyChanges(
//                               ActivityModel(
//                                 petCurrentState: PetActivityEnum.sleep,
//                                 previousPetState: PetActivityEnum.chat,
//                               ),
//                             );
//                       },
//                       child: Row(
//                         crossAxisAlignment: CrossAxisAlignment.center,
//                         mainAxisAlignment: MainAxisAlignment.center,
//                         children: [
//                           Text(
//                             'Wake up the pet to chat.',
//                             style: AppTextStyle().commonTextStyle(
//                               textColor: Colors.black,
//                               fontSize: 16,
//                             ),
//                           ),
//                           Icon(Icons.navigate_next),
//                         ],
//                       ),
//                     )
//                   : Row(
//                       children: [
//                         Expanded(
//                           child: AppShowcase.commonShowcase(
//                             context: context,
//                             ref: ref,
//                             showcaseKey: _textFieldKey,
//                             title: 'Type Your Message',
//                             description:
//                                 'Start by typing "Hi $_petName" to greet your pet! You can type any message here to chat.',
//                             targetBorderRadius: BorderRadius.circular(50),
//                             targetShapeBorder: RoundedRectangleBorder(
//                               borderRadius: BorderRadius.circular(50),
//                             ),
//                             onNext: () {
//                               ShowcaseView.get().next();
//                             },
//                             child: TextField(
//                               controller: _chatController,
//                               maxLength: 1500,
//                               readOnly:
//                                   showcaseState.isShowcaseRunning &&
//                                       _showcaseShown
//                                   ? true
//                                   : false,
//                               decoration: InputDecoration(
//                                 hintStyle: TextStyle(color: Colors.grey),
//                                 hintText: isSendingMessage
//                                     ? 'Sending...'
//                                     : messages.isNotEmpty || _isInitialLoading
//                                     ? 'Type a message...'
//                                     : 'Say hi to $_petName...',
//                                 fillColor: Colors.white,
//                                 border: OutlineInputBorder(
//                                   borderRadius: BorderRadius.circular(50),
//                                   borderSide: const BorderSide(
//                                     color: Color(0XFFD1D1D6),
//                                   ),
//                                 ),
//                                 enabledBorder: OutlineInputBorder(
//                                   borderRadius: BorderRadius.circular(50),
//                                   borderSide: const BorderSide(
//                                     color: Color(0XFFD1D1D6),
//                                   ),
//                                 ),
//                                 focusedBorder: OutlineInputBorder(
//                                   borderRadius: BorderRadius.circular(50),
//                                   borderSide: const BorderSide(
//                                     color: Color(0XFFD1D1D6),
//                                   ),
//                                 ),
//                                 filled: true,
//                                 contentPadding: const EdgeInsets.symmetric(
//                                   horizontal: 16,
//                                   vertical: 12,
//                                 ),
//                                 counterText: '',
//                               ),
//                               enabled: !isSendingMessage,
//                               onSubmitted: (_) => _sendMessage(),
//                             ),
//                           ),
//                         ),
//                         const SizedBox(width: 8),
//                         AppShowcase.commonShowcase(
//                           context: context,
//                           ref: ref,
//                           showcaseKey: _sendButtonKey,
//                           title: 'Send Message',
//                           description:
//                               'Tap here to send your message to $_petName! You must send this first message to continue.',
//                           targetBorderRadius: BorderRadius.circular(50),
//                           targetShapeBorder: const CircleBorder(),
//                           disableBarrierInteraction: true,
//                           child: IconButton(
//                             icon: Icon(
//                               Icons.send,
//                               color:
//                                   (_chatController.text.trim().isNotEmpty &&
//                                       !isSendingMessage)
//                                   ? const Color(0XFF7A7A7A)
//                                   : Colors.grey,
//                               size: 28,
//                             ),
//                             onPressed:
//                                 (_chatController.text.trim().isNotEmpty &&
//                                     !isSendingMessage)
//                                 ? () async {
//                                     final showcaseState = ref.read(
//                                       showcaseFlowProvider,
//                                     );
//                                     if (showcaseState.isShowcaseRunning &&
//                                         _showcaseShown) {
//                                       try {
//                                         ShowcaseView.get().dismiss();
//                                         setState(() => _showcaseShown = false);
//                                         await Future.delayed(
//                                           const Duration(milliseconds: 150),
//                                         );
//                                       } catch (e) {
//                                         debugPrint(
//                                           'Error dismissing showcase: $e',
//                                         );
//                                       }
//                                     }
//                                     await _sendMessage();
//                                   }
//                                 : null,
//                           ),
//                         ),
//                       ],
//                     ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
//
//   Widget _buildFloatingPet(
//     VideoControllerState videoController,
//     double screenWidth,
//     String livingRoomImagePath,
//   ) {
//     return Positioned(
//       left: _petOffset.dx,
//       top: _petOffset.dy,
//       child: GestureDetector(
//         onTap: _toggleSheetExpansion,
//         onPanUpdate: (details) {
//           setState(() => _petOffset += details.delta);
//         },
//         onPanEnd: (details) {
//           final screenSize = MediaQuery.of(context).size;
//           const petWidth = 160.0, petHeight = 90.0;
//
//           final dx = _petOffset.dx < screenSize.width / 2
//               ? 20.0
//               : screenSize.width - petWidth - 20.0;
//           final dy = _petOffset.dy.clamp(
//             80.0,
//             screenSize.height - petHeight - 80.0,
//           );
//
//           if (!mounted) return;
//           setState(() => _petOffset = Offset(dx, dy));
//         },
//         child: AnimatedContainer(
//           duration: const Duration(milliseconds: 200),
//           width: 160,
//           height: 160,
//           decoration: BoxDecoration(
//             borderRadius: BorderRadius.circular(16),
//             boxShadow: [
//               BoxShadow(
//                 color: Colors.black.withValues(alpha: 0.3),
//                 blurRadius: 10,
//                 offset: const Offset(2, 4),
//               ),
//             ],
//           ),
//           child: Stack(
//             children: [
//               ClipRRect(
//                 borderRadius: BorderRadius.circular(16),
//                 child: Stack(
//                   children: [
//                     SizedBox(
//                       height: 160,
//                       width: 160,
//                       child: AppImageHelper.buildImage(
//                         livingRoomImagePath,
//                         boxFit: BoxFit.cover,
//                       ),
//                     ),
//                     Positioned.fill(
//                       child: BackdropFilter(
//                         filter: ui.ImageFilter.blur(sigmaX: 0.0, sigmaY: 0.0),
//                         child: Container(color: Colors.transparent),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//               ClipRRect(
//                 borderRadius: BorderRadius.circular(16),
//                 child: videoController.currentState == stateSleeping
//                     ? SizedBox()
//                     : KeyedSubtree(
//                         key: ValueKey(
//                           'floating_gif_${videoController.currentGifPath}_$_gifKey',
//                         ),
//                         child: AppImageHelper.buildImage(
//                           ref
//                               .read(chatGifControllerProvider.notifier)
//                               .currentGifPath,
//                         ),
//                       ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
//
//   Widget _buildChatPanel(
//     List<ChatMessageModel> messages,
//     bool isTyping,
//     ScrollController sc,
//   ) {
//     _listScrollController = sc;
//
//     if (isTyping) {
//       WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
//     }
//
//     return Container(
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.only(
//           topLeft: Radius.circular(_isExpanded ? 0 : 18),
//           topRight: Radius.circular(_isExpanded ? 0 : 18),
//         ),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withValues(alpha: 0.2),
//             blurRadius: 20,
//             offset: const Offset(0, -5),
//           ),
//         ],
//       ),
//       child: Column(
//         children: [
//           GestureDetector(
//             onTap: _toggleSheetExpansion,
//             child: Container(
//               width: double.infinity,
//               padding: const EdgeInsets.symmetric(vertical: 12),
//               color: Colors.transparent,
//               child: Center(
//                 child: AnimatedContainer(
//                   duration: const Duration(milliseconds: 200),
//                   width: _isExpanded ? 50 : 40,
//                   height: _isExpanded ? 5 : 4,
//                   decoration: BoxDecoration(
//                     color: _isExpanded ? Colors.grey[500] : Colors.grey[400],
//                     borderRadius: BorderRadius.circular(2),
//                   ),
//                 ),
//               ),
//             ),
//           ),
//           const SizedBox(height: 10),
//           Expanded(
//             child: Container(
//               decoration: const BoxDecoration(
//                 image: DecorationImage(
//                   image: AssetImage(chatScreenBg),
//                   fit: BoxFit.cover,
//                 ),
//                 color: Colors.white,
//                 borderRadius: BorderRadius.only(
//                   topLeft: Radius.circular(24),
//                   topRight: Radius.circular(24),
//                 ),
//               ),
//               child: Stack(
//                 children: [
//                   messages.isEmpty
//                       ? Center(
//                           child: Column(
//                             mainAxisAlignment: MainAxisAlignment.center,
//                             children: [
//                               Icon(
//                                 Icons.message,
//                                 size: 80,
//                                 color: Color(0XFFb3b3b3),
//                               ),
//                               SizedBox(height: 5),
//                               Text(
//                                 "No Chat History Found!",
//                                 style: AppTextStyle().commonTextStyle(
//                                   fontSize: 14,
//                                   textColor: Color(0XFF7A7A7A),
//                                 ),
//                               ),
//                               SizedBox(height: 5),
//                               Text(
//                                 "Say hi to chat with your pet.",
//                                 style: AppTextStyle().commonTextStyle(
//                                   fontSize: 12,
//                                   textColor: Color(0XFF7A7A7A),
//                                 ),
//                               ),
//                               SizedBox(
//                                 height:
//                                     MediaQuery.of(context).size.height * 0.025,
//                               ),
//                             ],
//                           ),
//                         )
//                       : ListView.builder(
//                           physics: const ClampingScrollPhysics(),
//                           controller: sc,
//                           padding: const EdgeInsets.symmetric(horizontal: 12),
//                           itemCount: messages.length + (isTyping ? 1 : 0),
//                           itemBuilder: (context, index) {
//                             if (isTyping && index == messages.length) {
//                               return Container(
//                                 margin: const EdgeInsets.only(bottom: 12),
//                                 child: Row(
//                                   mainAxisAlignment: MainAxisAlignment.start,
//                                   crossAxisAlignment: CrossAxisAlignment.start,
//                                   children: [
//                                     _buildAvatar(
//                                       ref
//                                           .read(
//                                             videoControllerProvider.notifier,
//                                           )
//                                           .portraitImage(),
//                                       isPet: true,
//                                     ),
//
//                               const SizedBox(width: 8),
//                               Container(
//                                 padding: const EdgeInsets.all(12),
//                                 decoration: BoxDecoration(
//                                   color: const Color(0xFFFFF3E0),
//                                   borderRadius: BorderRadius.circular(10),
//                                 ),
//                                 child: Center(
//                                   child: JumpingDots(
//                                     verticalOffset: -5,
//                                     color: res.themes.darkOrange,
//                                     radius: 8,
//                                     numberOfDots: 3,
//                                     animationDuration: const Duration(
//                                       milliseconds: 200,
//                                     ),
//                                   ),
//                                 ),
//                               ),
//                             ],
//                           ),
//                         );
//                       }
//
//                       final msg = messages[index];
//                       final prev = index > 0 ? messages[index - 1] : null;
//                       final showDate =
//                           prev == null ||
//                           !isSameDay(prev.timestamp, msg.timestamp);
//
//                             return Column(
//                               crossAxisAlignment: CrossAxisAlignment.start,
//                               children: [
//                                 if (showDate)
//                                   Padding(
//                                     padding: const EdgeInsets.symmetric(
//                                       vertical: 12,
//                                     ),
//                                     child: Center(
//                                       child: Container(
//                                         padding: const EdgeInsets.symmetric(
//                                           horizontal: 12,
//                                           vertical: 4,
//                                         ),
//                                         decoration: BoxDecoration(
//                                           color: Colors.grey[300],
//                                           borderRadius: BorderRadius.circular(
//                                             12,
//                                           ),
//                                         ),
//                                         child: Text(
//                                           formatDate(msg.timestamp),
//                                           style: AppTextStyle().commonTextStyle(
//                                             textColor: Colors.black,
//                                             fontSize: 10,
//                                           ),
//                                         ),
//                                       ),
//                                     ),
//                                   ),
//                                 Container(
//                                   margin: const EdgeInsets.only(bottom: 12),
//                                   child: Row(
//                                     mainAxisAlignment: msg.isUser
//                                         ? MainAxisAlignment.end
//                                         : MainAxisAlignment.start,
//                                     crossAxisAlignment:
//                                         CrossAxisAlignment.start,
//                                     children: [
//                                       if (!msg.isUser) ...[
//                                         _buildAvatar(
//                                           ref
//                                               .read(
//                                                 videoControllerProvider
//                                                     .notifier,
//                                               )
//                                               .portraitImage(),
//                                           isPet: true,
//                                         ),
//                                         const SizedBox(width: 8),
//                                       ],
//                                       Flexible(
//                                         child: Column(
//                                           crossAxisAlignment: msg.isUser
//                                               ? CrossAxisAlignment.end
//                                               : CrossAxisAlignment.start,
//                                           children: [
//                                             Opacity(
//                                               opacity: 0.85,
//                                               child: Container(
//                                                 margin: EdgeInsets.only(
//                                                   right: msg.isUser ? 0 : 80,
//                                                   left: msg.isUser ? 80 : 0,
//                                                 ),
//                                                 padding:
//                                                     const EdgeInsets.symmetric(
//                                                       horizontal: 14,
//                                                       vertical: 10,
//                                                     ),
//                                                 decoration: BoxDecoration(
//                                                   color: msg.isUser
//                                                       ? Colors.grey.shade300
//                                                       : const Color(0xFFFFF3E0),
//                                                   borderRadius:
//                                                       BorderRadius.circular(10),
//                                                 ),
//                                                 child: Text(
//                                                   msg.text,
//                                                   style: AppTextStyle()
//                                                       .commonTextStyle(
//                                                         textColor: res
//                                                             .themes
//                                                             .blackPure,
//                                                         appFontStyle:
//                                                             AppFontStyle
//                                                                 .regular,
//                                                       ),
//                                                 ),
//                                               ),
//                                             ),
//                                             if (messages.length == index + 1)
//                                               ChatExtraOption(
//                                                 msg: msg,
//                                                 res: res,
//                                                 petWithBackgroundKey:
//                                                     _petWithBackgroundKey,
//                                               ),
//                                             if (messages.length == index + 1)
//                                               Padding(
//                                                 padding: const EdgeInsets.only(
//                                                   top: 5,
//                                                 ),
//                                                 child: MoreReplayButton(
//                                                   onTap: () {
//                                                     _chatController.text =
//                                                         "More";
//                                                     setState(() {});
//                                                     _sendMessage();
//                                                   },
//                                                   msg: msg,
//                                                   res: res,
//                                                   petWithBackgroundKey:
//                                                       _petWithBackgroundKey,
//                                                 ),
//                                               ),
//                                           ],
//                                         ),
//                                       ),
//                                     ],
//                                   ),
//                                 ),
//                               ],
//                             );
//                           },
//                         ),
//                   if (_isInitialLoading)
//                     Positioned.fill(
//                       child: Container(
//                         color: Colors.white,
//                         child: const Center(
//                           child: SizedBox(
//                             width: 30,
//                             height: 30,
//                             child: CircularProgressIndicator(
//                               color: Color(0XFFB15600),
//                               strokeWidth: 3,
//                             ),
//                           ),
//                         ),
//                       ),
//                     ),
//                 ],
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
//
//   Widget _buildAvatar(String imagePath, {required bool isPet}) {
//     return Container(
//       width: 32,
//       height: 32,
//       decoration: const BoxDecoration(shape: BoxShape.circle),
//       child: Stack(
//         children: [
//           if (isPet)
//             ClipRRect(
//               borderRadius: BorderRadius.circular(100),
//               child: Container(
//                 decoration: BoxDecoration(
//                   shape: BoxShape.circle,
//                   color: const Color(0xFFFFF3E0),
//                 ),
//               ),
//             ),
//           Padding(
//             padding: const EdgeInsets.all(2),
//             child: ClipOval(
//               child: imagePath.endsWith('.gif')
//                   ? Image.asset(
//                       imagePath,
//                       fit: BoxFit.cover,
//                       errorBuilder: (context, error, stackTrace) {
//                         return Image.asset(
//                           _petType.toLowerCase() == 'dog' ? dogImage : catImage,
//                           fit: BoxFit.cover,
//                         );
//                       },
//                     )
//                   : imagePath.startsWith('assets/')
//                   ? Image.asset(
//                       imagePath,
//                       fit: BoxFit.cover,
//                       errorBuilder: (context, error, stackTrace) {
//                         return Icon(
//                           isPet ? Icons.pets : Icons.person,
//                           size: 20,
//                           color: Colors.grey,
//                         );
//                       },
//                     )
//                   : Image.file(
//                       File(imagePath),
//                       fit: BoxFit.cover,
//                       errorBuilder: (context, error, stackTrace) {
//                         return Icon(
//                           isPet ? Icons.pets : Icons.person,
//                           size: 20,
//                           color: Colors.grey,
//                         );
//                       },
//                     ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
//
// bool isSameDay(DateTime date1, DateTime date2) {
//   return date1.year == date2.year &&
//       date1.month == date2.month &&
//       date1.day == date2.day;
// }
//
// String formatDate(DateTime date) {
//   final now = DateTime.now();
//   final today = DateTime(now.year, now.month, now.day);
//   final yesterday = today.subtract(const Duration(days: 1));
//   final dateToCheck = DateTime(date.year, date.month, date.day);
//
//   if (dateToCheck == today) {
//     return 'Today';
//   } else if (dateToCheck == yesterday) {
//     return 'Yesterday';
//   } else {
//     final months = [
//       'Jan',
//       'Feb',
//       'Mar',
//       'Apr',
//       'May',
//       'Jun',
//       'Jul',
//       'Aug',
//       'Sep',
//       'Oct',
//       'Nov',
//       'Dec',
//     ];
//     return '${months[date.month - 1]} ${date.day}, ${date.year}';
//   }
// }
