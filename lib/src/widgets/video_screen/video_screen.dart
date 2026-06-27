import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:iconify_flutter/iconify_flutter.dart';
import 'package:iconify_flutter/icons/ic.dart';
import 'package:showcaseview/showcaseview.dart';
import 'package:whiskers_flutter_app/src/models/activity_model.dart';
import 'package:whiskers_flutter_app/src/provider.dart';
import 'package:whiskers_flutter_app/src/styles/resources.dart';
import 'package:whiskers_flutter_app/src/styles/utils/app_styles.dart';
import 'package:whiskers_flutter_app/src/viewmodel/video/gif_controller.dart';
import 'package:whiskers_flutter_app/src/widgets/common_widgets/back_button.dart';
import 'package:whiskers_flutter_app/src/widgets/report/feedback_dialog.dart';
import '../../common_utility/background_remover.dart';
import '../../common_utility/common_utility.dart';
import '../../enum/pet_activity_enum.dart';
import '../../models/count_sheep_model.dart';
import '../../models/video_bottom_bar_model.dart';
import '../common_widgets/count_sheep_screen.dart';
import '../common_widgets/video_bottom_navigation_bar.dart';
import 'animation_player/animation_player.dart';

class VideoScreen extends ConsumerStatefulWidget {
  const VideoScreen({super.key});

  @override
  VideoScreenState createState() => VideoScreenState();
}

class VideoScreenState extends ConsumerState<VideoScreen> {
  final List<Map<String, dynamic>> samples = <Map<String, dynamic>>[
    {
      'name': 'cat 1',
      'widget':
          '/data/user/0/com.onesol.pet.whiskers_flutter_app/cache/output_1756231186552.mp4',
    },
  ];

  late Resources res;
  String lastFlow = "";

  // GlobalKey for chat button showcase
  final GlobalKey _chatButtonKey = GlobalKey();
  final GlobalKey _eatButtonKey = GlobalKey();
  final GlobalKey _sleepButtonKey = GlobalKey();
  final GlobalKey _memoryButtonKey = GlobalKey();
  @override
  void initState() {
    super.initState();
    res = ref.read(resourceProvider);

    // Show showcase after first build
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await _loadLastFlow();
      await ref.read(editAccountProvider.notifier).loadUserData(context);
    });
  }

  Future<void> _loadLastFlow() async {
    final prefsService = ref.read(sharedPreferencesServiceProvider);
    lastFlow = await prefsService.getLastOpenFlow() ?? "";
    if (!mounted) return;
    setState(() {});

    if (lastFlow != 'stage-7') {
      if (!mounted) return;
      await Future.delayed(Duration(milliseconds: 200));
      if (!mounted) return;
      _checkAndShowShowcase();
    }
  }

  Future<void> _checkAndShowShowcase() async {
    final showcaseNotifier = ref.read(showcaseFlowProvider.notifier);

    if (showcaseNotifier.shouldShowChatButtonShowcase()) {
      ShowcaseView.get().startShowCase([_chatButtonKey]);
    }
    if (!mounted) return;
    ref
        .read(videoScreenActivityProvider.notifier)
        .notifyChanges(
          ActivityModel(
            petCurrentState: PetActivityEnum.uploadImage,
            previousPetState: PetActivityEnum.none,
          ),
        );
  }

  // Future<String> removeBackground() async {
  //   final processed = await BackgroundRemover.replaceGreenScreen(
  //     inputAsset: neutralToHappy,
  //     backgroundAsset: cat1IMG,
  //   );
  //   WidgetsBinding.instance.addPostFrameCallback((_) {
  //     setState(() {
  //       samples.add({'name': 'cat 1', 'widget': processed?.path});
  //     });
  //   });
  //   return processed?.path ?? '';
  // }

  int selectedIndex = 0;

  void changeSample(int index) {
    setState(() {
      selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final PetActivityEnum activityEnum =
        ref.watch(videoScreenActivityProvider).petCurrentState ??
        PetActivityEnum.uploadImage;
    final PetActivityEnum previousActivityEnum =
        ref.watch(videoScreenActivityProvider).previousPetState ??
        PetActivityEnum.none;

    final videoController = ref.watch(videoControllerProvider);
    return Stack(
      children: [
        WillPopScope(
          onWillPop: () async {
            final showcaseState = ref.watch(showcaseFlowProvider);
            final bool isShowcaseRunning = showcaseState.isShowcaseRunning;
            if (isShowcaseRunning) {
              return false;
            }

            if (previousActivityEnum == PetActivityEnum.none) {
              bottomTabsCallback(
                PetActivityEnum.uploadImage,
                PetActivityEnum.none,
              );
              return false;
            }
            bottomTabsCallback(previousActivityEnum, PetActivityEnum.none);
            return false;
          },
          child: Scaffold(
            bottomNavigationBar: activityEnum == PetActivityEnum.chat
                ? const SizedBox.shrink()
                : VideoBottomNavigationBar(
                    models: [
                      VideoBottomBarModel(pawVideoSvg, () {
                        bottomTabsCallback(
                          PetActivityEnum.uploadImage,
                          PetActivityEnum.none,
                        );
                      }, PetActivityEnum.uploadImage),
                      VideoBottomBarModel(
                        chattingVideoSvg,
                        () {
                          bottomTabsCallback(
                            PetActivityEnum.chat,
                            activityEnum,
                          );
                        },
                        PetActivityEnum.chat,
                        showcaseKey: _chatButtonKey,
                      ),
                      VideoBottomBarModel(
                        mealVideoSvg,
                        () {
                          // if (lastFlow.isNotEmpty) {
                          //   _showLockScreenDialog(PetActivityEnum.eat);
                          // } else {
                          bottomTabsCallback(PetActivityEnum.eat, activityEnum);
                          // }
                        },
                        PetActivityEnum.eat,
                        showcaseKey: _eatButtonKey,
                      ),
                      VideoBottomBarModel(
                        cloudVideoSvg,
                        () {
                          // if (lastFlow.isNotEmpty) {
                          //   _showLockScreenDialog(PetActivityEnum.sleep);
                          // } else {
                          bottomTabsCallback(
                            PetActivityEnum.sleep,
                            activityEnum,
                          );
                          // }
                        },
                        PetActivityEnum.sleep,
                        showcaseKey: _sleepButtonKey,
                      ),
                      VideoBottomBarModel(
                        memoryWallVideoSvg,
                        () {
                          // if (lastFlow.isNotEmpty) {
                          //   _showLockScreenDialog(PetActivityEnum.memoryWall);
                          // } else {
                          bottomTabsCallback(
                            PetActivityEnum.memoryWall,
                            activityEnum,
                          );
                          // }
                        },
                        PetActivityEnum.memoryWall,
                        showcaseKey: _memoryButtonKey,
                      ),
                    ],
                  ),
            appBar: PreferredSize(
              preferredSize: Size.fromHeight(72),
              child: Container(
                decoration: BoxDecoration(
                  image: DecorationImage(
                    image: AssetImage(appbarBg),
                    fit: BoxFit.fill,
                  ),
                ),
                child: AppBar(
                  automaticallyImplyLeading: false,
                  centerTitle: true,
                  surfaceTintColor: Colors.transparent,
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  toolbarHeight: 72,
                  systemOverlayStyle: systemUiOverlayStyle,
                  title: AppTextStyle().appbarText(
                    PetActivityEnum.none == activityEnum
                        ? 'Home'
                        : activityEnum.name,context
                  ),
                  leading: Padding(
                    padding: const EdgeInsets.only(left: 12.0),
                    child:
                        (PetActivityEnum.uploadImage == activityEnum ||
                            PetActivityEnum.none == activityEnum)
                        ? Padding(
                            padding: EdgeInsetsGeometry.symmetric(
                              horizontal: 12,
                            ),
                            child: GestureDetector(
                              onTap: () {
                                ref
                                    .read(navigationServiceProvider)
                                    .pushNamed(RoutePaths.accountScreen);
                              },
                              child: SvgPicture.asset(
                                profileSvg,
                                height: 25,
                                width: 25,
                              ),
                            ),
                          )
                        : PetActivityEnum.chat == activityEnum
                        ? commonBackButton(
                            context,
                            onPressed: () {
                              final targetActivity =
                                  previousActivityEnum == PetActivityEnum.none
                                  ? PetActivityEnum.uploadImage
                                  : previousActivityEnum;
                              bottomTabsCallback(
                                targetActivity,
                                PetActivityEnum.none,
                              );
                            },
                          )
                        : SizedBox(),
                  ),
                  actions: [
                    // GestureDetector(
                    //   onTap: () {
                    //     final assetPath =
                    //         activityEnum != PetActivityEnum.memoryWall
                    //         ? videoController.currentGifPath
                    //         : '';

                    //     showDialog(
                    //       context: context,
                    //       builder: (context) => FeedbackDialog(
                    //         screeName: activityEnum.name,
                    //         asset: activityEnum.name,
                    //         assetPath: assetPath,
                    //         action: videoController.currentState,
                    //       ),
                    //     );
                    //   },
                    //   child: Padding(
                    //     padding: const EdgeInsets.only(right: 12.0),
                    //     child: SizedBox(
                    //       width: 30,
                    //       child: Iconify(Ic.baseline_warning_amber),
                    //     ),
                    //   ),
                    // ),
                  ],
                ),
              ),
            ),
            backgroundColor: Color.fromRGBO(246, 245, 250, 1),
            body: samples.isNotEmpty
                ? _buildMobileView(activityEnum)
                : SizedBox.shrink(),
          ),
        ),
        const CountSheepScreen(),
      ],
    );
  }

  void bottomTabsCallback(
    PetActivityEnum newActivity,
    PetActivityEnum previousActivity,
  ) {
    if (!mounted) return;

    ref
        .read(videoScreenActivityProvider.notifier)
        .notifyChanges(
          ActivityModel(
            petCurrentState: newActivity,
            previousPetState: previousActivity,
          ),
        );
  }

  Widget _buildMobileView(PetActivityEnum activityEnum) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerUp: (PointerUpEvent event) {
        // if (activityEnum != PetActivityEnum.sleep) {
        //   return;
        // }
        //
        // final renderBox = context.findRenderObject() as RenderBox?;
        // if (renderBox == null) {
        //   return;
        // }
        //
        // final localPosition = renderBox.globalToLocal(event.position);
        // final double height = renderBox.size.height;
        //
        // final bool tappedPetRegion = localPosition.dy >= height * 0.4;
        // if (!tappedPetRegion) {
        //   return;
        // }
        // ref
        //     .read(countSheepProvider.notifier)
        //     .notifyChanges(
        //       CountSheepModel(showCountSheepScreen: true, sheepCount: 0),
        //     );
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Expanded(
            child: AnimationPlayer(
              path: samples[selectedIndex]['widget'],
              refresh: () {
                setState(() {});
              },
            ),
          ),
        ],
      ),
    );
  }

  // void _showLockScreenDialog(PetActivityEnum targetActivity) {
  //   showDialog(
  //     context: context,
  //     barrierDismissible: false,
  //     builder: (context) => LockScreenDialog(
  //       lastFlow: lastFlow,
  //       onCancel: () {
  //         Navigator.pop(context);
  //       },
  //     ),
  //   );
  // }
}
