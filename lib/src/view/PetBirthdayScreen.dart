import 'dart:convert';
import 'dart:io';

import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:whiskers_flutter_app/src/styles/utils/app_styles.dart';
import '../common_utility/common_utility.dart';
import '../logger/log_handler.dart';
import '../provider.dart';
import '../services/SharedPreferencesService.dart';
import '../styles/resources.dart';
import '../widgets/common_widgets/New/CommonDropdown.dart';
import '../widgets/common_widgets/New/background_paws.dart';
import '../widgets/common_widgets/New/continue_button.dart';
import 'package:whiskers_flutter_app/src/widgets/common_widgets/back_button.dart';

import '../common_utility/analytics_provider.dart';

class PetBirthdayScreen extends ConsumerStatefulWidget {
  const PetBirthdayScreen({super.key, required this.isBackButtonVisible});
  final bool isBackButtonVisible;

  @override
  PetBirthdayScreenState createState() => PetBirthdayScreenState();
}

class PetBirthdayScreenState extends ConsumerState<PetBirthdayScreen> {
  late final Resources _res;
  late Logger _logger;
  String? petName;

  @override
  void initState() {
    super.initState();
    _logger = ref.read(loggerProvider);
    _logger.i('PetBirthdayScreenState: initState called');
    _res = ref.read(resourceProvider);
    _loadPetName();
    
    // Load saved birthday data when navigating back to this screen
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await ref.read(petBirthdayProvider.notifier).loadSavedData();
    });
  }

  // Load pet name from SharedPreferences
  Future<void> _loadPetName() async {
    final name = await SharedPreferencesService().getPetName();
    setState(() {
      petName = name;
    });
  }

  @override
  Widget build(BuildContext context) {
    final petBirthdayViewModel = ref.read(petBirthdayProvider.notifier);
    final petBirthdayState = ref.watch(petBirthdayProvider);

    // Dropdown values
    final months = List.generate(12, (index) => '${index + 1}');
    final days = List.generate(31, (index) => '${index + 1}');
    final currentYear = DateTime.now().year;
    final years = List.generate(100, (index) => '${currentYear - index}');

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        ref.read(navigationServiceProvider).handleOnboardingSystemBack(context, 'on-2');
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
                            // Navigate to previous onboarding screen (on-2 -> petNameScreen)
                            ref.read(navigationServiceProvider).navigateToPreviousOnboardingScreen('on-2');
                          }
                        },
                      )
                    : SizedBox(),
                centerTitle: true,
                title: AppTextStyle().appbarText(
                  "${petName ?? "Your Pet"}'s Birthday",context
                ),
              ),
              Spacer(),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CommonDropdown(
                      hint: "MM",
                      value: petBirthdayState.month,
                      items: months,
                      onChanged: (value) =>
                          petBirthdayViewModel.updateMonth(value),
                      themes: _res.themes,
                    ),
                    const SizedBox(width: 20),
                    CommonDropdown(
                      hint: "DD",
                      value: petBirthdayState.day,
                      items: days,
                      onChanged: (value) =>
                          petBirthdayViewModel.updateDay(value),
                      themes: _res.themes,
                    ),
                    const SizedBox(width: 20),
                    CommonDropdown(
                      hint: "YYYY",
                      value: petBirthdayState.year,
                      items: years,
                      onChanged: (value) =>
                          petBirthdayViewModel.updateYear(value),
                      themes: _res.themes,
                    ),
                  ],
                ),
              ),

              Spacer(),
              CommonButton(
                label: "Continue",
                enabled: petBirthdayState.isComplete == true,
                onTap: petBirthdayState.isComplete
                    ? () async {
                        final prefsService = ref.read(
                          sharedPreferencesServiceProvider,
                        );
                        final data = await prefsService.getOnboardingData();
                        Map<String, dynamic> decodedData = data != null
                            ? jsonDecode(data)
                            : {};
                        decodedData.addEntries(
                          {
                            'petBirthday':
                                "${petBirthdayState.day}:${petBirthdayState.month}:${petBirthdayState.year}",
                          }.entries,
                        );
                        prefsService.setOnboardingData(jsonEncode(decodedData));
                        prefsService.setOnboardingState('on-3');
                        AnalyticsProvider.trackTutorialStage(
                          3,
                          stageName: 'pet_birthday',
                        );
                        petBirthdayViewModel.navigateToNextScreen();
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
