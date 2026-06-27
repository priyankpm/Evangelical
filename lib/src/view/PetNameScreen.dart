import 'dart:convert';

import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:whiskers_flutter_app/src/styles/utils/app_styles.dart';
import 'package:whiskers_flutter_app/src/view/login_page.dart';

import '../common_utility/analytics_provider.dart';

import '../common_utility/common_utility.dart';
import '../logger/log_handler.dart';
import '../provider.dart';
import '../styles/resources.dart';
import '../styles/utils/common_constants.dart';
import '../widgets/common_widgets/New/continue_button.dart';
import '../widgets/common_widgets/back_button.dart';

class PetNameScreen extends ConsumerStatefulWidget {
  const PetNameScreen({super.key, required this.isBackButtonVisible});
  final bool isBackButtonVisible;
  @override
  PetNameScreenState createState() => PetNameScreenState();
}

class PetNameScreenState extends ConsumerState<PetNameScreen> {
  late final Resources _res;
  late Logger _logger;
  final TextEditingController _nameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _logger = ref.read(loggerProvider);
    _res = ref.read(resourceProvider);
    _logger.i('PetNameScreenState: initState called');
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await ref.read(petNameProvider.notifier).loadSavedData();
      final savedName = ref.read(petNameProvider).petName;
      if (savedName != null && savedName.isNotEmpty) {
        _nameController.text = savedName;
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final petNameViewModel = ref.read(petNameProvider.notifier);
    final petNameState = ref.watch(petNameProvider);

    return PopScope(
      canPop: widget.isBackButtonVisible ? true : false,
      onPopInvokedWithResult: (didPop, result) {
        widget.isBackButtonVisible
            ? null
            : ref
                  .read(navigationServiceProvider)
                  .pushReplacementNamed(
                    RoutePaths.selectPetScreen,
                    args: false,
                  );
      },
      child: Scaffold(
        resizeToAvoidBottomInset: true,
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
                  leading: commonBackButton(
                    context,
                    onPressed: () {
                      widget.isBackButtonVisible
                          ? ref
                                .read(navigationServiceProvider)
                                .pushReplacementNamed(
                                  RoutePaths.selectPetScreen,
                                  args: false,
                                )
                          : Navigator.pop(context);
                    },
                  ),
                  centerTitle: true,
                  title: AppTextStyle().appbarText("Name your pet", context),
                ),
                Spacer(),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 30),
                  child: AppRoundedTextField(
                    onChanged: (value) => petNameViewModel.updatePetName(value),
                    controller: _nameController,
                    hintText: "Name (eg. Tommy)",
                    res: _res,
                    keyboardType: TextInputType.emailAddress,
                  ),
                ),
                Spacer(),
                CommonButton(
                  label: "Continue",
                  enabled:
                      petNameState.petName != null &&
                      petNameState.petName!.isNotEmpty,
                  onTap:
                      petNameState.petName != null &&
                          petNameState.petName!.isNotEmpty
                      ? () async {
                          final prefsService = ref.read(
                            sharedPreferencesServiceProvider,
                          );
                          final data = await prefsService.getOnboardingData();
                          Map<String, dynamic> decodedData = data != null
                              ? jsonDecode(data)
                              : {};
                          decodedData.addEntries(
                            {'petName': petNameState.petName}.entries,
                          );
                          prefsService.setOnboardingData(
                            jsonEncode(decodedData),
                          );
                          prefsService.setOnboardingState('on-2');
                          AnalyticsProvider.trackTutorialStage(
                            2,
                            stageName: 'pet_name',
                          );
                          petNameViewModel.navigateToNextScreen();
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
