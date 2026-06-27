import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:whiskers_flutter_app/src/provider.dart';
import 'package:whiskers_flutter_app/src/styles/resources.dart';

import '../../logger/log_handler.dart';
import '../../models/speaker_model.dart';
import '../common_widgets/New/ThoughtBubble.dart' as home_bubble;
import '../common_widgets/home_app_bar_widget.dart';
import '../common_widgets/home_screen_bottom_navigator.dart';
import '../common_widgets/home_screen_dog_paw_widget.dart';
import '../common_widgets/swapping_buttons.dart';
import '../../viewmodel/home_screen/home_viewmodel.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  HomeScreenState createState() => HomeScreenState();
}

class HomeScreenState extends ConsumerState<HomeScreen> {
  late Resources resources;
  late Logger logger;
  final TextEditingController textEditingController = TextEditingController();
  final GlobalKey<FormState> textGlobalKey = GlobalKey<FormState>();
  final ScrollController scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    resources = ref.read(resourceProvider);
    logger = ref.read(loggerProvider);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(statusBarHandler).setStatusBarColor(resources.themes.paleYellow);
    });
  }

  @override
  Widget build(BuildContext context) {
    final petThoughtBubble = ref.watch(petThoughtBubbleControllerProvider);
    final bubble = petThoughtBubble;
    final bool showThoughtBubble = bubble?.hasMessage == true;
    List<Widget> widgets = getListOfWidgets();

    return Material(
      color: resources.themes.paleYellow,
      child: SafeArea(
        child: Stack(
          children: <Widget>[
            if (showThoughtBubble && bubble != null)
              Positioned(
                top: 32,
                left: 16,
                right: 16,
                child: home_bubble.ThoughtBubble(
                  text: bubble.message,
                  displayDuration: Duration.zero,
                  showCloseButton: false,
                  type: _mapThoughtBubbleType(bubble.type),
                  onTap: () => _handleThoughtBubbleAction(bubble.action),
                ),
              ),
            ListView.builder(
              controller: scrollController,
              itemCount: widgets.length,
              padding: const EdgeInsets.only(top: 0),
              itemBuilder: (context, index) => widgets[index],
            ),
            HomeScreenDogPawWidget(resources),
            HomeScreenBottomNavigator(
              resources,
              textGlobalKey,
              textEditingController,
              () {
                logger.d('dog paw callback');
              },
              () {
                logger.d('micro phone callback');
              },
              scrollController,
            ),
            SwappingButtons(leftCallback: () {}, rightCallback: () {}),
          ],
        ),
      ),
    );
  }

  List<Widget> getListOfWidgets() {
    return <Widget>[
      HomeAppBarWidget(
        speakerCallback: () {
          logger.d('speakerCallback');
          final bool showMuteIcon = ref
              .read(speakerStateProvider.notifier)
              .showMuteIcon();
          ref
              .read(speakerStateProvider.notifier)
              .notifyChanges(SpeakerModel(showMuteIcon: !showMuteIcon));
        },
        settingsCallback: () {
          logger.d('settingsCallback');
        },
      ),
    ];
  }

  home_bubble.ThoughtBubbleType _mapThoughtBubbleType(String? type) {
    final normalized = type?.toLowerCase().trim();
    switch (normalized) {
      case 'thought':
        return home_bubble.ThoughtBubbleType.thought;
      case 'memory':
        return home_bubble.ThoughtBubbleType.memory;
      case 'question':
        return home_bubble.ThoughtBubbleType.question;
      case 'reminder':
        return home_bubble.ThoughtBubbleType.reminder;
      default:
        return home_bubble.ThoughtBubbleType.speech;
    }
  }

  void _handleThoughtBubbleAction(String? action) {
    logger.d('Thought bubble action: $action');
  }
}
