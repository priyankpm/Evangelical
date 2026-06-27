import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:whiskers_flutter_app/src/styles/utils/app_styles.dart';

import '../common_utility/analytics_provider.dart';
import '../common_utility/common_utility.dart';
import '../logger/log_handler.dart';
import '../provider.dart';
import '../styles/resources.dart';
import '../widgets/common_widgets/New/continue_button.dart';

class PetTypeScreen extends ConsumerStatefulWidget {
  const PetTypeScreen({super.key, required this.isBackButtonVisible});
  final bool isBackButtonVisible;

  @override
  PetTypeScreenState createState() => PetTypeScreenState();
}

class PetTypeScreenState extends ConsumerState<PetTypeScreen> {
  late final Resources _res;
  late Logger _logger;

  final List<Map<String, String>> pets = [
    {"name": "Dog", "image": dogImage},
    {"name": "Cat", "image": catImage},
    {"name": "Dalmatian", "image": dalmatianPet},
    {"name": "Golden Retriever", "image": goldenRetrieverPet},
    {"name": "Tabby Cat", "image": orangePet},
    {"name": "Bengal Cat", "image": brownPet},
  ];

  @override
  void initState() {
    super.initState();
    // ref.read(personalityProvider.notifier).updateStage(context, "stage-7");
    _logger = ref.read(loggerProvider);
    _logger.i('PetTypeScreenState: initState called');
    _res = ref.read(resourceProvider);
    setData();
  }

  Future<void> setData() async {
    await ref.read(petTypeProvider.notifier).loadPreviousPetType();
  }

  @override
  Widget build(BuildContext context) {
    final petTypeViewModel = ref.read(petTypeProvider.notifier);
    final petTypeState = ref.watch(petTypeProvider);
    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        SystemNavigator.pop();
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
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  AppBar(
                    surfaceTintColor: Colors.transparent,
                    backgroundColor: Colors.transparent,
                    elevation: 0,
                    centerTitle: true,
                    leading: SizedBox(),
                    title: AppTextStyle().appbarText("Pick your pet", context),
                  ),
                  SizedBox(height: MediaQuery.of(context).size.height * 0.02),

                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: MediaQuery.of(context).size.width * 0.1,
                      vertical: MediaQuery.of(context).size.height * 0.03,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Create Your Pet",
                          style: AppTextStyle().commonTextStyle(
                            fontSize: 18,
                            appFontStyle: AppFontStyle.bold,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          "upload a pet's photo and we will bring that pet to life.",
                          style: AppTextStyle().commonTextStyle(
                            fontSize: 14,
                            textColor: Colors.grey[600],
                            appFontStyle: AppFontStyle.regular,
                          ),
                        ),
                      ],
                    ),
                  ),

                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: MediaQuery.of(context).size.width * 0.1,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: pets.take(2).map((pet) {
                        final isSelected =
                            petTypeState.selectedPet == pet["name"];
                        return GestureDetector(
                          onTap: () => petTypeViewModel.selectPet(pet["name"]!),
                          child: Column(
                            children: [
                              Container(
                                height:
                                    MediaQuery.of(context).size.height * 0.15,
                                width:
                                    MediaQuery.of(context).size.height * 0.15,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: isSelected
                                        ? _res.themes.darkGolden
                                        : Colors.transparent,
                                    width: 2,
                                  ),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(16),
                                  child: Center(
                                    child: Image.asset(
                                      height:
                                          MediaQuery.of(context).size.height *
                                          0.15,
                                      width:
                                          MediaQuery.of(context).size.height *
                                          0.15,
                                      pet["image"]!,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(
                                height:
                                    MediaQuery.of(context).size.height * 0.005,
                              ),
                              Text(
                                pet["name"]!,
                                textAlign: TextAlign.center,
                                style: AppTextStyle().commonTextStyle(
                                  fontSize: 16,
                                  appFontStyle: AppFontStyle.bold,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),

                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: MediaQuery.of(context).size.width * 0.1,
                      vertical: MediaQuery.of(context).size.height * 0.03,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Pick a Pet",
                          style: AppTextStyle().commonTextStyle(
                            fontSize: 18,
                            appFontStyle: AppFontStyle.bold,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          "Choose a pet we’ve already designed. No photo needed!",
                          style: AppTextStyle().commonTextStyle(
                            fontSize: 14,
                            textColor: Colors.grey[600],
                            appFontStyle: AppFontStyle.regular,
                          ),
                        ),
                      ],
                    ),
                  ),

                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: MediaQuery.of(context).size.width * 0.1,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: pets.skip(2).take(2).map((pet) {
                            final isSelected =
                                petTypeState.selectedPet == pet["name"];
                            return GestureDetector(
                              onTap: () =>
                                  petTypeViewModel.selectPet(pet["name"]!),
                              child: Column(
                                children: [
                                  Container(
                                    height:
                                        MediaQuery.of(context).size.height *
                                        0.15,
                                    width:
                                        MediaQuery.of(context).size.height *
                                        0.15,
                                    decoration: BoxDecoration(
                                      image: DecorationImage(
                                        image: AssetImage(
                                          pet["name"] == "Dalmatian"
                                              ? "assets/samples/good_living.png"
                                              : "assets/samples/living.jpg",
                                        ),
                                        fit: BoxFit.cover,
                                      ),
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(
                                        color: isSelected
                                            ? _res.themes.darkGolden
                                            : Colors.transparent,
                                        width: 2,
                                      ),
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(16),
                                      child: Center(
                                        child: Image.asset(
                                          height:
                                              MediaQuery.of(
                                                context,
                                              ).size.height *
                                              0.15,
                                          width:
                                              MediaQuery.of(
                                                context,
                                              ).size.height *
                                              0.15,
                                          pet["image"]!,
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                    ),
                                  ),
                                  SizedBox(
                                    height:
                                        MediaQuery.of(context).size.height *
                                        0.005,
                                  ),
                                  Text(
                                    pet["name"]!,
                                    textAlign: TextAlign.center,
                                    style: AppTextStyle().commonTextStyle(
                                      fontSize: 16,
                                      appFontStyle: AppFontStyle.bold,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      SizedBox(
                        height: MediaQuery.of(context).size.height * 0.035,
                      ),

                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: MediaQuery.of(context).size.width * 0.1,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: pets.skip(4).take(2).map((pet) {
                            final isSelected =
                                petTypeState.selectedPet == pet["name"];
                            return GestureDetector(
                              onTap: () =>
                                  petTypeViewModel.selectPet(pet["name"]!),
                              child: Column(
                                children: [
                                  Container(
                                    height:
                                        MediaQuery.of(context).size.height *
                                        0.15,
                                    width:
                                        MediaQuery.of(context).size.height *
                                        0.15,
                                    decoration: BoxDecoration(
                                      image: DecorationImage(
                                        image: AssetImage(
                                          pet["name"] == "Tabby Cat"
                                              ? "assets/samples/good_living.png"
                                              : "assets/samples/living.jpg",
                                        ),
                                        fit: BoxFit.cover,
                                      ),
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(
                                        color: isSelected
                                            ? _res.themes.darkGolden
                                            : Colors.transparent,
                                        width: 2,
                                      ),
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(16),
                                      child: Center(
                                        child: Image.asset(
                                          height:
                                              MediaQuery.of(
                                                context,
                                              ).size.height *
                                              0.15,
                                          width:
                                              MediaQuery.of(
                                                context,
                                              ).size.height *
                                              0.15,
                                          pet["image"]!,
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                    ),
                                  ),
                                  SizedBox(
                                    height:
                                        MediaQuery.of(context).size.height *
                                        0.005,
                                  ),
                                  Text(
                                    pet["name"]!,
                                    textAlign: TextAlign.center,
                                    style: AppTextStyle().commonTextStyle(
                                      fontSize: 16,
                                      appFontStyle: AppFontStyle.bold,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      // GridView.builder(
                      //   shrinkWrap: true,
                      //   physics: NeverScrollableScrollPhysics(),
                      //   gridDelegate:
                      //       SliverGridDelegateWithFixedCrossAxisCount(
                      //         crossAxisCount: 2,
                      //         crossAxisSpacing:
                      //             MediaQuery.of(context).size.width * 0.03,
                      //
                      //         childAspectRatio: .83,
                      //       ),
                      //   itemCount: pets.length - 2, // Only preset types
                      //   itemBuilder: (context, index) {
                      //     final pet = pets[index + 2];
                      //     final isSelected =
                      //         petTypeState.selectedPet == pet["name"];
                      //     return GestureDetector(
                      //       onTap: () =>
                      //           petTypeViewModel.selectPet(pet["name"]!),
                      //       child: Column(
                      //         children: [
                      //           Container(
                      //             height:
                      //                 MediaQuery.of(context).size.height *
                      //                 0.15,
                      //             width:
                      //                 MediaQuery.of(context).size.height *
                      //                 0.15,
                      //             decoration: BoxDecoration(
                      //               image: DecorationImage(
                      //                 image: AssetImage(
                      //                   index == 0
                      //                       ? "assets/samples/good_living.png"
                      //                       : index == 1
                      //                       ? "assets/samples/kitchen.jpg"
                      //                       : index == 2
                      //                       ? "assets/samples/good_kitchen.png"
                      //                       : "assets/samples/living.jpg",
                      //                 ),
                      //                 fit: BoxFit.cover,
                      //               ),
                      //               borderRadius: BorderRadius.circular(18),
                      //               border: Border.all(
                      //                 color: isSelected
                      //                     ? _res.themes.darkGolden
                      //                     : Colors.transparent,
                      //                 width: isSelected ? 2 : 0,
                      //               ),
                      //             ),
                      //             child: ClipRRect(
                      //               borderRadius: BorderRadius.circular(16),
                      //               child: Center(
                      //                 child: Image.asset(
                      //                   height:
                      //                       MediaQuery.of(
                      //                         context,
                      //                       ).size.height *
                      //                       0.15,
                      //                   width:
                      //                       MediaQuery.of(
                      //                         context,
                      //                       ).size.height *
                      //                       0.15,
                      //                   pet["image"]!,
                      //                   fit: BoxFit.cover,
                      //                 ),
                      //               ),
                      //             ),
                      //           ),
                      //           SizedBox(
                      //             height:
                      //                 MediaQuery.of(context).size.height *
                      //                 0.005,
                      //           ),
                      //           Text(
                      //             pet["name"]!,
                      //             textAlign: TextAlign.center,
                      //             style: AppTextStyle().commonTextStyle(
                      //               fontSize: 16,
                      //               appFontStyle: AppFontStyle.bold,
                      //             ),
                      //           ),
                      //         ],
                      //       ),
                      //     );
                      //   },
                      // ),
                    ],
                  ),

                  SizedBox(height: MediaQuery.of(context).size.height * 0.08),

                  CommonButton(
                    label: "Continue",
                    enabled: petTypeState.selectedPet != null,
                    onTap: petTypeState.selectedPet == null
                        ? null
                        : () {
                            final prefsService = ref.read(
                              sharedPreferencesServiceProvider,
                            );
                            prefsService.setOnboardingData(
                              jsonEncode({
                                'petType': petTypeState.selectedPet!,
                              }),
                            );
                            prefsService.setOnboardingState('on-1');
                            AnalyticsProvider.trackTutorialStage(
                              1,
                              stageName: 'pet_type',
                            );
                            petTypeViewModel.navigateToUploadHouseScreen();
                          },
                  ),
                  SizedBox(height: MediaQuery.of(context).size.height * 0.06),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
