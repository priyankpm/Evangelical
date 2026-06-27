import 'dart:developer';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:whiskers_flutter_app/src/logger/log_handler.dart';
import 'package:whiskers_flutter_app/src/widgets/common_widgets/New/continue_button.dart';

import '../../models/PersonalityQuestion.dart';
import '../../provider.dart';
import '../../provider/providers.dart';
import '../../styles/resources.dart';
import '../../styles/utils/app_styles.dart';
import '../../styles/utils/common_constants.dart';
import '../../viewmodel/edit_pet_personality/edit_pet_personality_viewmodel.dart';
import '../common_widgets/back_button.dart';

final Map<int, String> _defaultImages = {
  0: livingRoomImage,
  1: bedRoom,
  2: kitchenImage,
};

class EditPetPersonalityScreen extends ConsumerStatefulWidget {
  const EditPetPersonalityScreen({super.key});

  @override
  ConsumerState<EditPetPersonalityScreen> createState() =>
      _EditPetPersonalityScreenState();
}

class _EditPetPersonalityScreenState
    extends ConsumerState<EditPetPersonalityScreen> {
  late Resources res;
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _petStackKey = GlobalKey();
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    res = ref.read(resourceProvider);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(editPetPersonalityProvider.notifier).init();
    });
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
    });

    final personalityState = ref.watch(editPetPersonalityProvider);
    final personalityViewModel = ref.read(editPetPersonalityProvider.notifier);

    return Stack(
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
                toolbarHeight: 72,
                surfaceTintColor: Colors.transparent,
                backgroundColor: Colors.transparent,
                elevation: 0,
                systemOverlayStyle: systemUiOverlayStyle,
                scrolledUnderElevation: 0,
                centerTitle: true,
                leading: commonBackButton(context),
                title: AppTextStyle().appbarText(
                  "Edit pet personality",
                  context,
                ),
              ),
            ),
          ),
          body: Container(
            decoration: BoxDecoration(
              image: DecorationImage(
                image: AssetImage(loginBg),
                fit: BoxFit.cover,
              ),
            ),
            child: _buildBody(personalityState, personalityViewModel),
          ),
        ),
      ],
    );
  }

  Widget _buildBody(
    PersonalityState state,
    EditPetPersonalityViewModel viewModel,
  ) {
    if (state.loading) {
      return Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(res.themes.darkOrange),
        ),
      );
    }

    if (state.error != null) {
      return Center(child: Text('Error: ${state.error}'));
    }

    return Padding(
      padding: const EdgeInsets.all(30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildPageIndicator(state),
          const SizedBox(height: 25),

          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ..._buildQuestions(state, viewModel),
                  const SizedBox(height: 50),
                  SafeArea(
                    top: true,
                    child: ContinueButton(
                      height: 55,
                      label: _isSubmitting ? "Saving..." : "Save",
                      onTap: (_isSubmitting || !_hasAnySelectedOptions(state))
                          ? null
                          : () async {
                              await _submitAndNavigate(viewModel);
                            },
                      loading: _isSubmitting,
                      enabled: !_isSubmitting && _hasAnySelectedOptions(state),
                    ),

                    // Container(
                    //   width: double.infinity,
                    //   padding: const EdgeInsets.all(10.0),
                    //   decoration: BoxDecoration(color: res.themes.pureWhite),
                    //   child: _buildContinueButton(state, viewModel),
                    // ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  bool _hasAnySelectedOptions(PersonalityState state) {
    return state.selectedOptions.values.any((options) => options.isNotEmpty);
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
          style: res.themes.appStyle.black60010,
        ),
      ],
    );
  }

  List<Widget> _buildQuestions(
    PersonalityState state,
    EditPetPersonalityViewModel viewModel,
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
      child: Text(title, style: res.themes.appStyle.black60016),
    );
  }

  Widget _buildOptions(
    PersonalityQuestion question,
    Set<String> selectedOptions,
    EditPetPersonalityViewModel viewModel,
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
            child: Text(
              option,
              style: TextStyle(
                color: isDisabled ? Colors.grey[600] : Colors.black,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  // Widget _buildContinueButton(
  //   PersonalityState state,
  //   EditPetPersonalityViewModel viewModel,
  // ) {
  //   return Center(
  //     child: GestureDetector(
  //       onTap: _isSubmitting
  //           ? null
  //           : state.isPageComplete()
  //           ? () async {
  //               if (state.isLastPage()) {
  //                 await _submitAndNavigate(viewModel);
  //               } else {
  //                 viewModel.nextPage();
  //               }
  //             }
  //           : null,
  //       child: Container(
  //         width: 216,
  //         padding: const EdgeInsets.symmetric(vertical: 15.0),
  //         decoration: BoxDecoration(
  //           gradient: state.isPageComplete() && !_isSubmitting
  //               ? const LinearGradient(
  //                   colors: [Color(0xFFFFD288), Color(0xFFB15600)],
  //                   begin: Alignment.topLeft,
  //                   end: Alignment.bottomRight,
  //                 )
  //               : const LinearGradient(
  //                   colors: [Color(0xFFE7E7E7), Color(0xFFE7E7E7)],
  //                   begin: Alignment.topLeft,
  //                   end: Alignment.bottomRight,
  //                 ),
  //           borderRadius: BorderRadius.circular(12),
  //         ),
  //         child: _isSubmitting
  //             ? const Center(
  //                 child: SizedBox(
  //                   height: 20,
  //                   width: 20,
  //                   child: CircularProgressIndicator(
  //                     strokeWidth: 2.5,
  //                     valueColor: AlwaysStoppedAnimation<Color>(Colors.black),
  //                   ),
  //                 ),
  //               )
  //             : Text(
  //                 state.isLastPage() ? 'Update' : 'Continue',
  //                 textAlign: TextAlign.center,
  //                 style: TextStyle(
  //                   fontSize: 16,
  //                   fontWeight: FontWeight.w700,
  //                   color: state.isPageComplete() && !_isSubmitting
  //                       ? Colors.black
  //                       : Colors.grey[600],
  //                 ),
  //               ),
  //       ),
  //     ),
  //   );
  // }

  Future<void> _submitAndNavigate(EditPetPersonalityViewModel viewModel) async {
    setState(() {
      _isSubmitting = true;
    });

    try {
      final success = await viewModel.submitAnswers(context);

      if (!mounted) return;

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Pet personality updated successfully!'),
            backgroundColor: Colors.green,
          ),
        );

        ref.read(navigationServiceProvider).goBack();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              'Failed to update pet personality. Please try again.',
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      log('Error submitting pet personality: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Server Error, Please try again'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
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

  @override
  void initState() {
    super.initState();
    _logger = ref.read(loggerProvider);
    _logger.i('EditPetPersonalityScreenState: initState called');
    _loadPetPortraitUrl();
  }

  Future<void> _loadPetPortraitUrl() async {
    try {
      _logger.i('🖼️ Loading pet portrait URL from SharedPreferences');
      final prefsService = ref.read(sharedPreferencesServiceProvider);
      final url = await prefsService.getPetPortraitUrl();

      if (url != null && url.isNotEmpty) {
        _logger.i('✅ Loaded pet portrait URL: $url');
        setState(() {
          _petPortraitUrl = url;
        });
      } else {
        _logger.w(
          '⚠️ No pet portrait URL found in SharedPreferences, using default image',
        );
      }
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
    final livingRoomImagePath = _getLivingRoomImage();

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
                child: Image.asset(
                  livingRoomImagePath,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(color: const Color(0xFFF5E1C0));
                  },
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
    final res = ref.read(resourceProvider);

    if (_isLoading) {
      return Container(
        width: 300,
        height: 300,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(8)),
        child: Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(res.themes.lightOrange),
          ),
        ),
      );
    }

    if (_petPortraitUrl != null && _petPortraitUrl!.isNotEmpty) {
      return Container(
        width: 300,
        height: 300,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(8)),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.network(
            _petPortraitUrl!,
            width: 300,
            height: 300,
            fit: BoxFit.cover,
            loadingBuilder: (context, child, loadingProgress) {
              final res = ref.read(resourceProvider);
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
                    valueColor: AlwaysStoppedAnimation<Color>(
                      res.themes.lightOrange,
                    ),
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
