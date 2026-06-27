import 'dart:io';

import 'package:extended_image/extended_image.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:whiskers_flutter_app/src/styles/utils/app_styles.dart';
import 'package:whiskers_flutter_app/src/util/app_image_helper.dart';

import '../models/PersonalityQuestion.dart';
import '../provider.dart';
import '../provider/providers.dart';
import '../styles/resources.dart';
import '../styles/utils/common_constants.dart';
import '../viewmodel/onboarding_user_personality/onboarding_user_personality_viewmodel.dart';
import '../widgets/common_widgets/back_button.dart';

final Map<int, String> _defaultImages = {
  0: livingRoomImage,
  1: bedRoom,
  2: kitchenImage,
};

class DescribeYourselfScreen extends ConsumerStatefulWidget {
  const DescribeYourselfScreen({super.key, required this.isBackButtonVisible});
  final bool isBackButtonVisible;
  @override
  ConsumerState<DescribeYourselfScreen> createState() =>
      _DescribeYourselfScreenState();
}

class _DescribeYourselfScreenState
    extends ConsumerState<DescribeYourselfScreen> {
  late Resources res;
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _petStackKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    res = ref.read(resourceProvider);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(statusBarHandler).setStatusBarColor(res.themes.pureWhite);
      // Reset navigation state when screen is visible (user may have come back from pet personality)
      ref
          .read(onboardingUserPersonalityProvider.notifier)
          .resetNavigationState();
    });

    final personalityState = ref.watch(onboardingUserPersonalityProvider);
    final personalityViewModel = ref.read(
      onboardingUserPersonalityProvider.notifier,
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        if (personalityState.currentPage > 1) {
          personalityViewModel.previousPage();
        } else {
          final isPreset = await ref.read(sharedPreferencesServiceProvider).getIsPresetPetType();
          if (isPreset) {
            ref.read(navigationServiceProvider).handleOnboardingSystemBack(context, 'on-6');
          } else {
            ref.read(navigationServiceProvider).handleOnboardingSystemBack(context, 'on-7');
          }
        }
      },
      child: Stack(
        children: [
          Visibility(
            visible: true,
            child: RepaintBoundary(
              key: _petStackKey,
              child: SizedBox(
                width: 300,
                height: 300,
                child: FittedBox(
                  fit: BoxFit.none,
                  child: SizedBox(width: 300, height: 300, child: PetStack()),
                ),
              ),
            ),
          ),
          Scaffold(
            backgroundColor: res.themes.appbarColor,
            body: SafeArea(
              bottom: false,
              child: Container(
                decoration: BoxDecoration(
                  image: DecorationImage(
                    image: AssetImage(loginBg),
                    fit: BoxFit.cover,
                  ),
                ),
                child: _buildBody(personalityState, personalityViewModel),
              ),
            ),
          ),
        ],
      ),
    );
  }

  int _getMinPage(List<PersonalityQuestion> questions) {
    if (questions.isEmpty) return 1;
    return questions.fold<int>(
      questions.first.pageNumber,
      (min, q) => q.pageNumber < min ? q.pageNumber : min,
    );
  }

  Widget _buildBody(
    PersonalityState state,
    OnboardingUserPersonalityViewModel viewModel,
  ) {
    if (state.loading) {
      return const Center(
        child: CircularProgressIndicator(
          strokeWidth: 2.5,
          valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFB15600)),
        ),
      );
    }

    if (state.error != null) {
      return Center(child: Text('Error: ${state.error}'));
    }

    final minPage = _getMinPage(state.questions);

    return Column(
      children: [
        AppBar(
          centerTitle: true,
          surfaceTintColor: Colors.transparent,
          backgroundColor: Colors.transparent,
          title: AppTextStyle().appbarText("Describe Yourself", context),
          leading: state.currentPage > minPage
              ? Padding(
                  padding: const EdgeInsets.only(left: 12.0),
                  child: widget.isBackButtonVisible
                      ? commonBackButton(
                          context,
                          onPressed: () {
                            viewModel.previousPage();
                          },
                        )
                      : SizedBox(),
                )
              : Padding(
                  padding: const EdgeInsets.only(left: 12.0),
                  child: widget.isBackButtonVisible
                      ? commonBackButton(
                          context,
                          onPressed: () async {
                            if (Navigator.of(context).canPop()) {
                              Navigator.of(context).pop();
                            } else {
                              final isPreset = await ref.read(sharedPreferencesServiceProvider).getIsPresetPetType();
                              if (isPreset) {
                                ref.read(navigationServiceProvider).navigateToPreviousOnboardingScreen('on-6');
                              } else {
                                ref.read(navigationServiceProvider).navigateToPreviousOnboardingScreen('on-7');
                              }
                            }
                          },
                        )
                      : SizedBox(),
                ),
        ),
        // Scrollable content area
        Expanded(
          child: SingleChildScrollView(
            controller: _scrollController,
            padding: EdgeInsets.fromLTRB(
              35,
              MediaQuery.of(context).size.height * 0.025,
              35,
              0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildPageIndicator(state),
                SizedBox(height: MediaQuery.of(context).size.height * 0.025),
                ..._buildQuestions(state, viewModel),
                SizedBox(height: MediaQuery.of(context).size.height * 0.03),
              ],
            ),
          ),
        ),

        // Sticky bottom button
        SafeArea(child: _buildContinueButton(state, viewModel)),
        SizedBox(height: MediaQuery.of(context).size.height * 0.05),
      ],
    );
  }

  Widget _buildPageIndicator(PersonalityState state) {
    final _ = state.questions.fold<int>(
      0,
      (max, q) => q.pageNumber > max ? q.pageNumber : max,
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        Text(
          'Select all that apply to you',
          style: AppTextStyle().commonTextStyle(
            fontSize: 18,
            appFontStyle: AppFontStyle.semibold,
          ),
        ),
      ],
    );
  }

  List<Widget> _buildQuestions(
    PersonalityState state,
    OnboardingUserPersonalityViewModel viewModel,
  ) {
    final pageQuestions = state.getCurrentPageQuestions();

    return pageQuestions.map((question) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle(question.question),
          const SizedBox(height: 5),
          _buildOptions(
            question,
            state.selectedOptions[question.prefix] ?? {},
            viewModel,
          ),
          const SizedBox(height: 20),
        ],
      );
    }).toList();
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Text(
        title,
        style: AppTextStyle().commonTextStyle(
          fontSize: 15,
          appFontStyle: AppFontStyle.medium,
        ),
      ),
    );
  }

  Widget _buildOptions(
    PersonalityQuestion question,
    Set<String> selectedOptions,
    OnboardingUserPersonalityViewModel viewModel,
  ) {
    return Wrap(
      spacing: 8.0,
      runSpacing: 8.0,
      children: question.options.map((option) {
        final isSelected = selectedOptions.contains(option);
        // Fix: Handle null maxSelections (no limit)
        final isDisabled =
            !isSelected &&
            question.maxSelections != null &&
            selectedOptions.length >= question.maxSelections!;

        return GestureDetector(
          onTap: isDisabled
              ? null
              : () => viewModel.toggleOption(question.prefix, option),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12.0,
              vertical: 8.0,
            ),
            decoration: BoxDecoration(
              color: isDisabled
                  ? Colors.grey[300]
                  : (isSelected ? null : const Color(0xFFE7E7E7)),
              gradient: isSelected && !isDisabled
                  ? const LinearGradient(
                      colors: [Color(0x80FFD288), Color(0x80B15600)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                  : null,
              borderRadius: BorderRadius.circular(20.0),
            ),
            child: Builder(
              builder: (context) {
                String newUpdatedText =
                    option.substring(0, 1).toUpperCase() +
                    option.substring(1).toLowerCase();
                return Text(
                  newUpdatedText,
                  style: TextStyle(
                    fontSize: 12,
                    color: isDisabled ? Colors.grey[600] : Colors.black,
                  ),
                );
              },
            ),
          ),
        );
      }).toList(),
    );
  }

  bool _isAnyOptionSelected(PersonalityState state) {
    final pageQuestions = state.getCurrentPageQuestions();
    return pageQuestions.any((q) => state.selectedOptions[q.prefix]?.isNotEmpty ?? false);
  }

  bool _isSubmitting = false;

  Widget _buildContinueButton(
    PersonalityState state,
    OnboardingUserPersonalityViewModel viewModel,
  ) {
    final bool isPageComplete = state.isPageComplete() && _isAnyOptionSelected(state);

    return Center(
      child: GestureDetector(
        onTap: (_isSubmitting || !isPageComplete)
            ? null
            : () async {
                setState(() => _isSubmitting = true);
                try {
                  await viewModel.nextPage();
                } finally {
                  setState(() => _isSubmitting = false);
                }
              },
        child: Container(
          width: 216,
          padding: const EdgeInsets.symmetric(vertical: 15.0),
          decoration: BoxDecoration(
            gradient: _isSubmitting
                ? LinearGradient(colors: [Color(0xffD9D9D9), Color(0xffD9D9D9)])
                : (isPageComplete
                      ? const LinearGradient(
                          colors: [Color(0x80FFD288), Color(0x80B15600)],
                        )
                      : const LinearGradient(
                          colors: [Color(0xFFE7E7E7), Color(0xFFE7E7E7)],
                        )),
            borderRadius: BorderRadius.circular(12),
          ),
          child: _isSubmitting
              ? Center(
                  child: const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.black),
                    ),
                  ),
                )
              : Text(
                  'Continue',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: isPageComplete
                        ? Colors.black
                        : Colors.grey[600],
                  ),
                ),
        ),
      ),
    );
  }
}

class PetStack extends ConsumerStatefulWidget {
  const PetStack({super.key});

  @override
  ConsumerState<PetStack> createState() => _PetStackState();
}

class _PetStackState extends ConsumerState<PetStack> {
  String? _petPortraitUrl;
  bool _isLoading = true;

  String _getLivingRoomImage() {
    final backgroundState = ref.read(useBackgroundImageProvider);
    if (backgroundState.isNotEmpty && backgroundState.imageExistsAt(0)) {
      final livingRoomPath = backgroundState.getImageAt(0)!;
      if (!livingRoomPath.startsWith('assets/')) {
        final file = File(livingRoomPath);
        if (file.existsSync()) {
          return livingRoomPath;
        }
      } else {
        return livingRoomPath;
      }
    }
    return _defaultImages[0]!;
  }

  @override
  Widget build(BuildContext context) {
    return _buildPetImageWithBackgroundFrame();
  }

  Widget _buildPetImageWithBackgroundFrame() {
    return Center(
      child: Container(
        width: 300,
        height: 300,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          boxShadow: [],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Stack(
            children: [
              Positioned.fill(
                child: AppImageHelper.buildImage(
                  _getLivingRoomImage(),
                  boxFit: BoxFit.cover,
                ),
              ),

              Center(child: _buildPetImageContent()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPetImageContent() {
    if (_isLoading) {
      return Container(
        width: 300,
        height: 300,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(8)),
        child: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_petPortraitUrl != null && _petPortraitUrl!.isNotEmpty) {
      return Container(
        width: 300,
        height: 300,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(8)),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: _petPortraitUrl!.startsWith('http')
              ? Image.network(
                  _petPortraitUrl!,
                  width: 300,
                  height: 300,
                  fit: BoxFit.cover,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Container(
                      width: 300,
                      height: 300,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        color: Colors.white.withValues(alpha: 0.8),
                      ),
                      child: Center(
                        child: CircularProgressIndicator(
                          value: loadingProgress.expectedTotalBytes != null
                              ? loadingProgress.cumulativeBytesLoaded /
                                    loadingProgress.expectedTotalBytes!
                              : null,
                        ),
                      ),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) {
                    return _buildDefaultImageContent();
                  },
                )
              : ExtendedImage.file(
                  File(_petPortraitUrl!),
                  width: 300,
                  height: 300,
                  fit: BoxFit.cover,
                ),
        ),
      );
    }

    return _buildDefaultImageContent();
  }

  Widget _buildDefaultImageContent() {
    return Container(
      width: 300,
      height: 300,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: Colors.white.withValues(alpha: 0.9),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 8,
            spreadRadius: 1,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.asset(
          catSImage,
          width: 300,
          height: 300,
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}
