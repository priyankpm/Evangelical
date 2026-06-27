import 'dart:developer';
import 'dart:io';
import 'dart:ui';

import 'package:extended_image/extended_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:whiskers_flutter_app/src/logger/log_handler.dart';
import 'package:whiskers_flutter_app/src/models/memory_frame_model.dart';
import 'package:whiskers_flutter_app/src/services/SharedPreferencesService.dart';
import 'package:whiskers_flutter_app/src/styles/utils/app_styles.dart';
import 'package:whiskers_flutter_app/src/util/app_image_helper.dart';
import 'package:whiskers_flutter_app/src/viewmodel/data_sync/media_storage.dart';
import 'package:whiskers_flutter_app/src/widgets/video_screen/activity_screens/memory_wall_screen.dart';

import '../models/PersonalityQuestion.dart';
import '../provider.dart';
import '../provider/providers.dart';
import '../styles/resources.dart';
import '../styles/utils/common_constants.dart';
import '../viewmodel/onboarding_pet_personality/onboarding_pet_personality_viewmodel.dart';
import '../widgets/common_widgets/back_button.dart';

final Map<int, String> _defaultImages = {
  0: 'assets/samples/living.jpg',
  1: 'assets/samples/bedroom.jpg',
  2: 'assets/samples/kitchen.jpg',
};

class OnboardingPetPersonalityScreen extends ConsumerStatefulWidget {
  const OnboardingPetPersonalityScreen({
    super.key,
    required this.isBackButtonVisible,
  });
  final bool isBackButtonVisible;

  @override
  ConsumerState<OnboardingPetPersonalityScreen> createState() =>
      _OnboardingPetPersonalityScreenState();
}

class _OnboardingPetPersonalityScreenState
    extends ConsumerState<OnboardingPetPersonalityScreen> {
  late Resources res;
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _petStackKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    res = ref.read(resourceProvider);
    _printAccessToken();
  }

  Future<void> _printAccessToken() async {
    try {
      final sharedPreferencesService = ref.read(
        sharedPreferencesServiceProvider,
      );
      final accessToken = await sharedPreferencesService.getAccessToken();
      print('🔐 Access Token: $accessToken');
    } catch (e) {
      print('❌ Error getting access token: $e');
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  int _getMinPage(List<PersonalityQuestion> questions) {
    if (questions.isEmpty) return 1;
    return questions.fold<int>(
      questions.first.pageNumber,
      (min, q) => q.pageNumber < min ? q.pageNumber : min,
    );
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(statusBarHandler).setStatusBarColor(res.themes.pureWhite);
    });

    final personalityState = ref.watch(onboardingPetPersonalityProvider);
    final personalityViewModel = ref.read(
      onboardingPetPersonalityProvider.notifier,
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        final minPage = _getMinPage(personalityState.questions);
        if (personalityState.currentPage > minPage) {
          personalityViewModel.previousPage();
        } else {
          ref
              .read(navigationServiceProvider)
              .handleOnboardingSystemBack(context, 'on-8');
        }
      },
      child: Stack(
        children: [
          RepaintBoundary(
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

  Widget _buildBody(
    PersonalityState state,
    OnboardingPetPersonalityViewModel viewModel,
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
          title: AppTextStyle().appbarText("Describe Your Pet", context),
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
                          onPressed: () {
                            if (Navigator.of(context).canPop()) {
                              Navigator.of(context).pop();
                            } else {
                              ref
                                  .read(navigationServiceProvider)
                                  .navigateToPreviousOnboardingScreen('on-8');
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
          'Select all that apply to your pet',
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
    OnboardingPetPersonalityViewModel viewModel,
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
    OnboardingPetPersonalityViewModel viewModel,
  ) {
    return Wrap(
      spacing: 8.0,
      runSpacing: 8.0,
      children: question.options.map((option) {
        final isSelected = selectedOptions.contains(option);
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

  Future<void> _createMemoryFromCurrentView(String caption) async {
    try {
      RenderRepaintBoundary boundary =
          _petStackKey.currentContext!.findRenderObject()
              as RenderRepaintBoundary;
      final imageData = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await imageData.toByteData(format: ImageByteFormat.png);
      if (byteData == null) return;

      final pngBytes = byteData.buffer.asUint8List();
      final tempDir = await getTemporaryDirectory();
      final file = File(
        '${tempDir.path}/memory_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await file.writeAsBytes(pngBytes);
      final bytes = await file.readAsBytes();
      final image = await decodeImageFromList(bytes);
      final aspectRatio = image.width / image.height;

      final category = FrameSelector.getAspectRatioCategory(aspectRatio);

      final allFrames = ref.read(memoryFrameProvider);

      final countForThisAspectRatio =
          FrameSelector.countFramesWithSameAspectRatio(allFrames, category);
      final frameConfig = FrameSelector.selectFrameByCount(
        aspectRatio,
        countForThisAspectRatio,
      );
      final service = SharedPreferencesService();
      final userId = await service.getUserId();
      final petId = await service.getPetId();
      final frameId = DateTime.now().millisecondsSinceEpoch.toString();

      final memoryFrame = MemoryFrameModel(
        id: frameId,
        title: caption,
        imagePath: file.path,
        framePath: frameConfig.framePath,
        memoryFrameType: frameConfig.frameType.name,
        shares: 0,
        imageId: userId,
        petId: petId,
        IsFromApp: true,
        createdAt: DateTime.now(),
      );

      await ref
          .read(memoryFrameProvider.notifier)
          .addOrUpdateFrame(memoryFrame, context);
    } catch (e) {
      log("Error capturing memory: $e");
    }
  }

  bool _isAnyOptionSelected(PersonalityState state) {
    final pageQuestions = state.getCurrentPageQuestions();
    return pageQuestions.any(
      (q) => state.selectedOptions[q.prefix]?.isNotEmpty ?? false,
    );
  }

  bool _isSubmitting = false;

  Widget _buildContinueButton(
    PersonalityState state,
    OnboardingPetPersonalityViewModel viewModel,
  ) {
    final bool isPageComplete =
        state.isPageComplete() && _isAnyOptionSelected(state);
    return Center(
      child: GestureDetector(
        onTap: (!isPageComplete || _isSubmitting)
            ? null
            : () async {
                setState(() => _isSubmitting = true);
                try {
                  if (state.isLastPage()) {
                    await _createMemoryFromCurrentView("Your new pet");
                    await viewModel.updateStage(context, "stage-1");
                    final prefsService = ref.read(
                      sharedPreferencesServiceProvider,
                    );
                    prefsService.clearStage();
                  }
                  viewModel.nextPage();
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
                  state.isLastPage() ? 'Submit' : 'Continue',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: isPageComplete ? Colors.black : Colors.grey[600],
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
  late Logger _logger;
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

  String _getPresetAsset(String petType) {
    print('objectttttt${petType}');
    switch (petType.toLowerCase()) {
      case 'dalmatian':
      case 'dog-preset-dalmatian':
        return dalmatianPet;
      case 'golden retriever':
      case 'golden-retriever':
      case 'dog-preset-golden-retriever':
        return goldenRetrieverPet;
      case 'tabby cat':
      case 'tabby-cat':
      case 'cat-preset-orange-cat':
        return orangePet;
      case 'bengal cat':
      case 'bengal-cat':
      case 'cat-preset-brown-cat':
        return brownPet;
      default:
        return '';
    }
  }

  @override
  void initState() {
    super.initState();
    _logger = ref.read(loggerProvider);

    _logger.i('PetStackState: initState called');
    WidgetsBinding.instance.addPostFrameCallback(
      (timeStamp) async => await _loadPetPortraitUrl(),
    );
  }

  Future<void> _loadPetPortraitUrl() async {
    try {
      _logger.i('🖼️ PetStack background stack: calling _loadPetPortraitUrl');

      final portraitData = await MediaStorage.getMediaByKey("portrait");

      final portraitPath = portraitData?.downloadedAssetPath;

      if (portraitPath != null && portraitPath.isNotEmpty) {
        if (await File(portraitPath).exists()) {
          _logger.i('✅ Loaded pet portrait from gif_controller: $portraitPath');
          setState(() {
            _petPortraitUrl = portraitPath;
          });
          return;
        } else {
          _logger.w(
            '⚠️ Portrait path from gif_controller does not exist: $portraitPath',
          );
        }
      }

      _logger.i('🖼️ No portrait in gif_controller, trying SharedPreferences');
      final prefsService = ref.read(sharedPreferencesServiceProvider);
      final url = await prefsService.getPetPortraitUrl();

      if (url != null && url.isNotEmpty) {
        _logger.i('✅ Loaded pet portrait URL from SharedPreferences: $url');
        setState(() {
          _petPortraitUrl = url;
        });
        return;
      }

      final isPreset = await prefsService.getIsPresetPetType();
      _logger.i('🖼️ isPreset from SharedPreferences: $isPreset');
      if (isPreset) {
        final petType = await prefsService.getPetType();
        _logger.i('🖼️ petType from SharedPreferences: $petType');
        final assetPath = _getPresetAsset(petType ?? '');
        _logger.i('🖼️ Mapped asset path: $assetPath');
        if (assetPath.isNotEmpty) {
          _logger.i(
            '✅ Using preset asset fallback in background stack: $assetPath',
          );
          setState(() {
            _petPortraitUrl = assetPath;
          });
          return;
        }
      }

      _logger.w('⚠️ No pet portrait found, using default image');
    } catch (e) {
      _logger.e('💥 Error loading pet portrait URL: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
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
    _logger.i(
      '🖼️ Building PetStack image content. _petPortraitUrl: $_petPortraitUrl, _isLoading: $_isLoading',
    );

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
              : (_petPortraitUrl!.startsWith('assets/')
                    ? Image.asset(
                        _petPortraitUrl!,
                        width: 300,
                        height: 300,
                        fit: BoxFit.cover,
                      )
                    : ExtendedImage.file(
                        File(_petPortraitUrl!),
                        width: 300,
                        height: 300,
                        fit: BoxFit.cover,
                      )),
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
