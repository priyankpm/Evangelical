import 'dart:convert';

import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:whiskers_flutter_app/src/styles/utils/app_styles.dart';

import '../common_utility/analytics_provider.dart';
import '../common_utility/common_utility.dart';
import '../logger/log_handler.dart';
import '../provider.dart';
import '../services/SharedPreferencesService.dart';
import '../styles/res/app_themes.dart';
import '../styles/resources.dart';
import '../widgets/common_widgets/New/background_paws.dart';
import '../widgets/common_widgets/New/continue_button.dart';
import '../widgets/common_widgets/back_button.dart';

class PetGenderScreen extends ConsumerStatefulWidget {
  const PetGenderScreen({super.key, required this.isBackButtonVisible});
  final bool isBackButtonVisible;

  @override
  PetGenderScreenState createState() => PetGenderScreenState();
}

class PetGenderScreenState extends ConsumerState<PetGenderScreen> {
  late final Resources _res;
  late Logger _logger;
  String? petName;

  @override
  void initState() {
    super.initState();
    _logger = ref.read(loggerProvider);
    _logger.i('PetGenderScreenState: initState called');
    _res = ref.read(resourceProvider);
    _loadPetName();
    
    // Load saved gender data when navigating back to this screen
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await ref.read(petGenderProvider.notifier).loadSavedData();
    });
  }

  Future<void> _loadPetName() async {
    final name = await SharedPreferencesService().getPetName();
    setState(() {
      petName = name;
    });
  }

  @override
  Widget build(BuildContext context) {
    final petGenderState = ref.watch(petGenderProvider);
    final petGenderViewModel = ref.read(petGenderProvider.notifier);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        ref.read(navigationServiceProvider).handleOnboardingSystemBack(context, 'on-3');
      },
      child: Scaffold(
        backgroundColor: _res.themes.appbarColor,

        body: SafeArea(
          bottom: false,
          child: Container(
          decoration: BoxDecoration(
            image: DecorationImage(
              image: AssetImage(loginBg),
              fit: BoxFit.cover,
            ),
          ),
          child: Column(
            children: [
              AppBar(
                backgroundColor: Colors.transparent,
                elevation: 0,
                leading: widget.isBackButtonVisible
                    ? commonBackButton(
                        context,
                        onPressed: () {
                          if (Navigator.of(context).canPop()) {
                            Navigator.of(context).pop();
                          } else {
                            // Navigate to previous onboarding screen (on-3 -> petBirthdayScreen)
                            ref.read(navigationServiceProvider).navigateToPreviousOnboardingScreen('on-3');
                          }
                        },
                      )
                    : SizedBox(),
                centerTitle: true,
                title: AppTextStyle().appbarText("$petName's Gender",context),
              ),
              const Spacer(),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Center(
                    child: GenderOption(
                      label: "Male",
                      isSelected: petGenderState.gender == "Male",
                      onTap: petGenderState.loading
                          ? null
                          : () => petGenderViewModel.updateGender("Male"),
                      themes: _res.themes,
                    ),
                  ),
                  const SizedBox(height: 32),
                  Center(
                    child: GenderOption(
                      label: "Female",
                      isSelected: petGenderState.gender == "Female",
                      onTap: petGenderState.loading
                          ? null
                          : () => petGenderViewModel.updateGender("Female"),
                      themes: _res.themes,
                    ),
                  ),
                ],
              ),

              if (petGenderState.errorMessage != null) ...[
                const Spacer(),
                Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(maxHeight: 60),
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: _res.themes.red100.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: _res.themes.red100),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.error_outline,
                            color: _res.themes.red100,
                            size: 16,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Error',
                            style: TextStyle(
                              color: _res.themes.red100,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Spacer(),
                          if (!petGenderState.loading)
                            IconButton(
                              icon: Icon(
                                Icons.close,
                                size: 16,
                                color: _res.themes.red100,
                              ),
                              onPressed: () => petGenderViewModel.clearError(),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 24,
                                minHeight: 24,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          child: Text(
                            petGenderState.errorMessage!,
                            style: TextStyle(
                              color: _res.themes.red100,
                              fontSize: 13,
                            ),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],

              const Spacer(),
              CommonButton(
                loading: petGenderState.loading,
                label: "Continue",
                enabled: !petGenderState.loading && petGenderState.isComplete,
                onTap: !petGenderState.loading
                    ? () async {
                        final prefsService = ref.read(
                          sharedPreferencesServiceProvider,
                        );
                        final data = await prefsService.getOnboardingData();
                        Map<String, dynamic> decodedData = data != null
                            ? jsonDecode(data)
                            : {};
                        decodedData.addEntries(
                          {'petGender': petGenderState.gender}.entries,
                        );
                        prefsService.setOnboardingData(jsonEncode(decodedData));
                        prefsService.setOnboardingState('on-4');
                        AnalyticsProvider.trackTutorialStage(
                          4,
                          stageName: 'pet_gender',
                        );
                        petGenderViewModel.savePetAndNavigate();
                      }
                    : null,
              ),
              SizedBox(height: MediaQuery.of(context).size.height * 0.06),
            ],
          ),
        ),
      ),
    ),
    );
  }
}

class GenderOption extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback? onTap;
  final AppThemes themes;

  const GenderOption({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
    required this.themes,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 215,
        height: 55,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isSelected
                ? [Color(0x80FFD288), Color(0x80B15600)]
                : [Color(0xffD9D9D9), Color(0xffD9D9D9)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: Text(
            label,
            style: AppTextStyle().commonTextStyle(
              fontSize: 16,
              appFontStyle: AppFontStyle.bold,
              textColor: isSelected ? Colors.black : Colors.black54,
            ),
          ),
        ),
      ),
    );
  }
}
