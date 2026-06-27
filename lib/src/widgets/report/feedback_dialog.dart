import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:whiskers_flutter_app/src/services/SharedPreferencesService.dart';
import 'package:whiskers_flutter_app/src/styles/resources.dart';
import 'package:whiskers_flutter_app/src/styles/utils/app_styles.dart';
import 'package:whiskers_flutter_app/src/util/app_image_helper.dart';
import 'package:whiskers_flutter_app/src/viewmodel/data_sync/media_storage.dart';

import '../../common_utility/route_paths.dart';
import '../../provider.dart';
import '../../provider/providers.dart';
import '../../styles/utils/common_constants.dart';

final Map<int, String> _defaultImages = {
  0:livingRoomImage,
  1:bedRoom,
  2: kitchenImage,
};

class FeedbackDialog extends ConsumerStatefulWidget {
  final bool? isFullScreen;
  final String screeName;
  final String asset;
  final String assetPath;
  final String action;
  final bool? isFromOn;

  const FeedbackDialog({
    super.key,
    this.isFullScreen,
    required this.screeName,
    required this.asset,
    required this.assetPath,
    required this.action,
    this.isFromOn,
  });

  @override
  ConsumerState<FeedbackDialog> createState() => _FeedbackDialogState();
}

class _FeedbackDialogState extends ConsumerState<FeedbackDialog> {
  String? selectedOption = '';
  final TextEditingController _textController = TextEditingController();
  late final Resources _res;
  String petType = '';

  @override
  void initState() {
    super.initState();
    final sharedPreferencesService = ref.read(sharedPreferencesServiceProvider);
    WidgetsBinding.instance.addPostFrameCallback((timeStamp) async {
      petType = await sharedPreferencesService.getPetType() ?? "";
      setState(() {});
    });
    _res = ref.read(resourceProvider);
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return widget.isFullScreen == true
        ? screenView(context)
        : dialogView(context);
  }

  Widget screenView(BuildContext context) {
    final kitchenImagePath = _getKitchenImage();

    return Scaffold(
      backgroundColor: _res.themes.appbarColor,
      body: SafeArea(
        bottom: false,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 34),
          decoration: BoxDecoration(
            image: DecorationImage(
              image: AssetImage(loginBg),
              fit: BoxFit.cover,
            ),
          ),
          child: Center(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    "We're sorry to hear you are facing issues.",
                    style: AppTextStyle().commonTextStyle(
                      textColor: _res.themes.blackPure,
                      fontSize: 18,
                      appFontStyle: AppFontStyle.bold,
                    ),
                    textAlign: TextAlign.start,
                  ),
                  Padding(
                    padding: EdgeInsets.only(
                      top: MediaQuery.of(context).size.height * 0.02,
                    ),
                    child: Text(
                      'Please let us know what went wrong so we are able to make the necessary changes.',
                      style: AppTextStyle().commonTextStyle(
                        textColor: _res.themes.blackPure,
                        fontSize: 14,
                        appFontStyle: AppFontStyle.medium,
                      ),
                      textAlign: TextAlign.start,
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(
                      vertical: MediaQuery.of(context).size.height * 0.03,
                    ),
                    child: widget.assetPath.isNotEmpty
                        ? Center(
                            child: Container(
                              height: MediaQuery.of(context).size.height * 0.25,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                image: DecorationImage(
                                  image: kitchenImagePath.startsWith('assets/')
                                      ? AssetImage(kitchenImagePath) as ImageProvider
                                      : FileImage(File(kitchenImagePath)) as ImageProvider,
                                  fit: BoxFit.cover,
                                ),
                                border: Border.all(
                                  color: _res.themes.checkBoxColor,
                                  width: 2,
                                ),
                              ),
                              child: IntrinsicWidth(
                                child: Align(
                                  alignment: Alignment.bottomCenter,
                                  child: AppImageHelper.buildImage(
                                    widget.assetPath,
                                  ),
                                ),
                              ),
                            ),
                          )
                        : const SizedBox(),
                  ),
                  _buildRadioOption('App Crashed & Freezing'),
                  const SizedBox(height: 3),
                  _buildRadioOption('Incorrect Pet'),
                  const SizedBox(height: 3),
                  _buildRadioOption('Cannot see pet on screen'),
                  const SizedBox(height: 3),
                  _buildRadioOption('Cannot understand what to do next'),
                  const SizedBox(height: 3),
                  _buildRadioOption('I cannot see my pet on the home screen'),
                  const SizedBox(height: 3),
                  _buildRadioOption('I cannot see my pet while feeding it'),
                  const SizedBox(height: 3),
                  _buildRadioOption('I cannot see my pet in the food screen'),
                  const SizedBox(height: 3),
                  _buildRadioOption('I cannot see my pet when chatting'),
                  const SizedBox(height: 3),
                  _buildRadioOption('My pet disappears when I touch the screen on the home screen'),
                  const SizedBox(height: 3),
                  _buildRadioOption('I cannot see my pet when I put my pet to sleep after playing the sheep game'),
                  const SizedBox(height: 3),
                  _buildRadioOption('I cannot see my pet when I am on the sleep screen'),
                  const SizedBox(height: 3),
                  _buildRadioOption('Some filters are empty when I take a selfie with my digital pet'),
                  const SizedBox(height: 3),
                  _buildRadioOption('Some filters do not look like my pet when I take a selfie with my digital pet'),
                  const SizedBox(height: 3),
                  _buildRadioOption('Some filters are weird / cut off when I take a selfie with my digital pet'),
                  const SizedBox(height: 3),
                  _buildRadioOption('My pet looks weird on the home screen'),
                  const SizedBox(height: 3),
                  _buildRadioOption('My pet looks weird when I pet it'),
                  const SizedBox(height: 3),
                  _buildRadioOption('My pet looks weird when it\'s waiting for food'),
                  const SizedBox(height: 3),
                  _buildRadioOption('My pet looks weird when I feed it'),
                  const SizedBox(height: 3),
                  _buildRadioOption('My pet looks weird when I go into the sleep screen'),
                  const SizedBox(height: 3),
                  _buildRadioOption('My pet looks weird when I put it to sleep after playing the sheep game'),
                  const SizedBox(height: 3),
                  _buildRadioOption('My pet looks weird in chat'),
                  const SizedBox(height: 3),
                  _buildRadioOption('The generated pet looks completely different from my real pet'),
                  const SizedBox(height: 3),
                  _buildRadioOption('The generated pet on the home screen does not look like my pet'),
                  const SizedBox(height: 3),
                  _buildRadioOption('The generated pet does not look like my pet when I\'m petting it'),
                  const SizedBox(height: 3),
                  _buildRadioOption('The generated pet does not look like my pet when I\'m trying to feed it'),
                  const SizedBox(height: 3),
                  _buildRadioOption('The generated pet does not look like my pet when I\'m trying to put it to sleep'),
                  const SizedBox(height: 3),
                  _buildRadioOption('The generated pet does not look like my pet when I\'m on the sleep screen'),
                  const SizedBox(height: 3),
                  _buildRadioOption('The generated pet does not look like my pet when I\'m chatting with it'),
                  const SizedBox(height: 3),
                  _buildRadioOption('The generated pet seems to be stuttering on the home screen'),
                  const SizedBox(height: 3),
                  _buildRadioOption('The generated pet seems to be stuttering when I pet it'),
                  const SizedBox(height: 3),
                  _buildRadioOption('The generated pet seems to be stuttering when I go to feed it'),
                  const SizedBox(height: 3),
                  _buildRadioOption('The generated pet seems to be stuttering when I feed it'),
                  const SizedBox(height: 3),
                  _buildRadioOption('The generated pet seems to be stuttering when I chat with my pet'),
                  const SizedBox(height: 3),
                  _buildRadioOption('The generated pet seems to be stuttering when I put my pet to sleep'),
                  const SizedBox(height: 3),
                  _buildRadioOption('The generated pet seems to be stuttering when yawning'),
                  const SizedBox(height: 3),
                  _buildRadioOption('The hands look weird when I try to pet my pet'),
                  const SizedBox(height: 3),
                  _buildRadioOption('Other'),
                  const SizedBox(height: 12),
                  selectedOption == "Other" ? _describeText() : const SizedBox(),
                  SizedBox(height: MediaQuery.of(context).size.height * 0.012),
                  _submitButton(context, widget.isFullScreen ?? false),
                  SizedBox(height: MediaQuery.of(context).size.height * 0.01),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget dialogView(BuildContext context) {
    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
      child: Dialog(
        insetPadding: EdgeInsets.symmetric(horizontal: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: Colors.white,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 16),
                Align(
                  alignment: AlignmentGeometry.centerRight,
                  child: GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      padding: EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.05),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.close,
                        size: 18,
                        color: Color(0xFF666666),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  "We're sorry to hear you are facing issues.",
                  style: AppTextStyle().commonTextStyle(
                    textColor: _res.themes.blackPure,
                    fontSize: 16,
                    appFontStyle: AppFontStyle.bold,
                  ),
                  textAlign: TextAlign.start,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Text(
                    'Please let us know what went wrong so we are able to make the necessary changes.',
                    style: AppTextStyle().commonTextStyle(
                      textColor: _res.themes.blackPure,
                      fontSize: 14,
                      appFontStyle: AppFontStyle.medium,
                    ),
                    textAlign: TextAlign.start,
                  ),
                ),
                const SizedBox(height: 20),
                _buildRadioOption('App Crashed & Freezing'),
                const SizedBox(height: 3),
                _buildRadioOption('Incorrect Pet'),
                const SizedBox(height: 3),
                _buildRadioOption('Cannot see pet on screen'),
                const SizedBox(height: 3),
                _buildRadioOption('Cannot understand what to do next'),
                const SizedBox(height: 3),
                _buildRadioOption('I cannot see my pet on the home screen'),
                const SizedBox(height: 3),
                _buildRadioOption('I cannot see my pet while feeding it'),
                const SizedBox(height: 3),
                _buildRadioOption('I cannot see my pet in the food screen'),
                const SizedBox(height: 3),
                _buildRadioOption('I cannot see my pet when chatting'),
                const SizedBox(height: 3),
                _buildRadioOption('My pet disappears when I touch the screen on the home screen'),
                const SizedBox(height: 3),
                _buildRadioOption('I cannot see my pet when I put my pet to sleep after playing the sheep game'),
                const SizedBox(height: 3),
                _buildRadioOption('I cannot see my pet when I am on the sleep screen'),
                const SizedBox(height: 3),
                _buildRadioOption('Some filters are empty when I take a selfie with my digital pet'),
                const SizedBox(height: 3),
                _buildRadioOption('Some filters do not look like my pet when I take a selfie with my digital pet'),
                const SizedBox(height: 3),
                _buildRadioOption('Some filters are weird / cut off when I take a selfie with my digital pet'),
                const SizedBox(height: 3),
                _buildRadioOption('My pet looks weird on the home screen'),
                const SizedBox(height: 3),
                _buildRadioOption('My pet looks weird when I pet it'),
                const SizedBox(height: 3),
                _buildRadioOption('My pet looks weird when it\'s waiting for food'),
                const SizedBox(height: 3),
                _buildRadioOption('My pet looks weird when I feed it'),
                const SizedBox(height: 3),
                _buildRadioOption('My pet looks weird when I go into the sleep screen'),
                const SizedBox(height: 3),
                _buildRadioOption('My pet looks weird when I put it to sleep after playing the sheep game'),
                const SizedBox(height: 3),
                _buildRadioOption('My pet looks weird in chat'),
                const SizedBox(height: 3),
                _buildRadioOption('The generated pet looks completely different from my real pet'),
                const SizedBox(height: 3),
                _buildRadioOption('The generated pet on the home screen does not look like my pet'),
                const SizedBox(height: 3),
                _buildRadioOption('The generated pet does not look like my pet when I\'m petting it'),
                const SizedBox(height: 3),
                _buildRadioOption('The generated pet does not look like my pet when I\'m trying to feed it'),
                const SizedBox(height: 3),
                _buildRadioOption('The generated pet does not look like my pet when I\'m trying to put it to sleep'),
                const SizedBox(height: 3),
                _buildRadioOption('The generated pet does not look like my pet when I\'m on the sleep screen'),
                const SizedBox(height: 3),
                _buildRadioOption('The generated pet does not look like my pet when I\'m chatting with it'),
                const SizedBox(height: 3),
                _buildRadioOption('The generated pet seems to be stuttering on the home screen'),
                const SizedBox(height: 3),
                _buildRadioOption('The generated pet seems to be stuttering when I pet it'),
                const SizedBox(height: 3),
                _buildRadioOption('The generated pet seems to be stuttering when I go to feed it'),
                const SizedBox(height: 3),
                _buildRadioOption('The generated pet seems to be stuttering when I feed it'),
                const SizedBox(height: 3),
                _buildRadioOption('The generated pet seems to be stuttering when I chat with my pet'),
                const SizedBox(height: 3),
                _buildRadioOption('The generated pet seems to be stuttering when I put my pet to sleep'),
                const SizedBox(height: 3),
                _buildRadioOption('The generated pet seems to be stuttering when yawning'),
                const SizedBox(height: 3),
                _buildRadioOption('The hands look weird when I try to pet my pet'),
                const SizedBox(height: 3),
                _buildRadioOption('Other'),
                const SizedBox(height: 3),
                selectedOption == "Other" ? _describeText() : const SizedBox(),
                const SizedBox(height: 15),
                _submitButton(context, widget.isFullScreen ?? false, true),
                if (petType.toLowerCase() == "dog" ||
                    petType.toLowerCase() == "cat") ...[
                  const SizedBox(height: 10),
                  _regenerateButton(context, widget.isFullScreen ?? false),
                ],
                const SizedBox(height: 26),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRadioOption(String text) {
    final isSelected = selectedOption == text;
    return GestureDetector(
      onTap: () {
        setState(() {
          selectedOption = text;
        });
      },
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: Color(0xffF4F4F4),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _res.themes.checkBoxColor, width: 1),
        ),
        child: Row(
          children: [
            Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected ? _res.themes.creamPrimary : Colors.transparent,
                border: Border.all(
                  color: isSelected ? _res.themes.creamPrimary : Color(0XFF7A7A7A),
                ),
              ),
              child: isSelected
                  ? Center(
                      child: Icon(Icons.done, color: Colors.white, size: 15),
                    )
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                text,
                style: AppTextStyle().commonTextStyle(
                  textColor: _res.themes.blackPure,
                  fontSize: 13,
                  appFontStyle: AppFontStyle.regular,
                ),
                overflow: TextOverflow.ellipsis,
                maxLines: 2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _describeText() {
    return TextField(
      controller: _textController,
      maxLines: 3,
      style: AppTextStyle().commonTextStyle(
        textColor: _res.themes.blackPure,
        fontSize: 13,
        appFontStyle: AppFontStyle.regular,
      ),
      decoration: InputDecoration(
        hintText: 'Describe your experience here',
        hintStyle: AppTextStyle().commonTextStyle(
          textColor: _res.themes.blackPure,
          fontSize: 13,
          appFontStyle: AppFontStyle.regular,
        ),
        filled: true,
        fillColor: Color(0xffF4F4F4),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: _res.themes.checkBoxColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: _res.themes.checkBoxColor),
        ),
      ),
    );
  }

  Widget _submitButton(
    BuildContext context,
    bool isFullScreen, [
    bool passingEmptyString = false,
  ]) {
    final feedbackState = ref.watch(feedbackViewModelProvider);

    return GestureDetector(
      onTap:
          (selectedOption!.isNotEmpty && selectedOption != "Other") ||
              (selectedOption == "Other" && _textController.text.isNotEmpty)
          ? () => _addReport(context, isFullScreen, passingEmptyString)
          : null,
      child: Container(
        height: 53,
        decoration: BoxDecoration(
          gradient:
              (selectedOption!.isNotEmpty && selectedOption != "Other") ||
                  (selectedOption == "Other" && _textController.text.isNotEmpty)
              ? _res.themes.buttonGradient
              : LinearGradient(
                  colors: [Colors.grey.shade200, Colors.grey.shade200],
                ),
          borderRadius: BorderRadius.circular(12),
        ),
        width: double.infinity,
        child: Center(
          child: feedbackState.isLoading
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: CircularProgressIndicator(
                    color: _res.themes.blackPure,
                    strokeWidth: 3,
                  ),
                )
              : const Text(
                  'Submit Feedback',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
        ),
      ),
    );
  }

  Widget _regenerateButton(BuildContext context, bool isFullScreen) {
    return GestureDetector(
      onTap: () {
        Navigator.pop(context);
        ref.read(navigationServiceProvider).pushNamed(RoutePaths.myPlans);
      },
      child: Container(
        height: 53,
        decoration: BoxDecoration(
          gradient: _res.themes.buttonGradient,
          borderRadius: BorderRadius.circular(12),
        ),
        width: double.infinity,
        child: const Center(
          child: Text(
            'Regenerate Pet',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }

  String _getKitchenImage() {
    final backgroundState = ref.read(useBackgroundImageProvider);
    if (backgroundState.isNotEmpty && backgroundState.imageExistsAt(0)) {
      final kitchenPath = backgroundState.getImageAt(0)!;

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

  Future<void> _addReport(
    BuildContext context,
    bool isFullScreen,
    bool passingEmptyString,
  ) async {
    final service = ref.read(feedbackViewModelProvider.notifier);

    final reason = selectedOption == "Other"
        ? _textController.text.trim()
        : selectedOption!;

    final localId = await SharedPreferencesService().getPetId();
    String petId = await MediaStorage.getPetId() ?? localId ?? "";

    try {
      await service.submitFeedback(
        context: context,
        reason: reason,
        screenName: widget.screeName,
        asset: passingEmptyString ? "" : widget.action,
        petId: petId,
      );

      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!context.mounted) return;

        if (widget.isFullScreen == true) {
          final prefsService = ref.read(sharedPreferencesServiceProvider);
          final currentOnboardingState = await prefsService.getOnboardingState();

          if (currentOnboardingState == 'on-6') {
            prefsService.setOnboardingState('on-4');
            ref
                .read(navigationServiceProvider)
                .pushReplacementNamed(
                  RoutePaths.petImageUploadScreen,
                  args: true,
                );
            return;
          }

          Navigator.pop(context);
          if (context.mounted) {
            Navigator.pop(context);
          }
        } else {
          Navigator.pop(context);
        }

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Feedback submitted successfully!"),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
            ),
          );
        }
      });
    } catch (e) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          Navigator.pop(context);
        }
      });
    }
  }
}