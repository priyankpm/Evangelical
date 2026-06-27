import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:whiskers_flutter_app/src/view/PetGenderScreen.dart';
import 'package:whiskers_flutter_app/src/view/login_page.dart';

import '../../logger/log_handler.dart';
import '../../provider.dart';
import '../../styles/resources.dart';
import '../../styles/utils/common_constants.dart';
import '../common_widgets/New/CommonDropdown.dart';
import '../common_widgets/New/background_paws.dart';
import '../common_widgets/New/continue_button.dart';
import '../common_widgets/back_button.dart';
import '../../styles/res/app_themes.dart';
import '../../styles/utils/app_styles.dart';

class EditPetScreen extends ConsumerStatefulWidget {
  const EditPetScreen({super.key});

  @override
  ConsumerState<EditPetScreen> createState() => _EditPetScreenState();
}

class _EditPetScreenState extends ConsumerState<EditPetScreen> {
  late final Resources _res;
  late Logger _logger;
  final TextEditingController _nameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _logger = ref.read(loggerProvider);
    _res = ref.read(resourceProvider);
    _logger.i('EditPetScreenState: initState called');

    // Load pet data when screen initializes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(editPetProvider.notifier).loadPetData();
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final editPetState = ref.watch(editPetProvider);
    final editPetViewModel = ref.read(editPetProvider.notifier);

    // Initialize text controller with current name
    if (editPetState.petName != null &&
        _nameController.text != editPetState.petName) {
      _nameController.text = editPetState.petName!;
    }

    // Dropdown values
    final months = List.generate(12, (index) => '${index + 1}');
    final days = List.generate(31, (index) => '${index + 1}');
    final currentYear = DateTime.now().year;
    final years = List.generate(100, (index) => '${currentYear - index}');
    final res = ref.read(resourceProvider);
    return Scaffold(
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
            title: AppTextStyle().appbarText('Edit Pet',context),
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
        child: SafeArea(
          child: editPetState.loading && editPetState.petName == null
              ? Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(
                      _res.themes.darkOrange,
                    ),
                  ),
                )
              : Padding(
                  padding: const EdgeInsets.all(30),
                  child: SizedBox(
                    height: MediaQuery.of(context).size.height,
                    child: Column(
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Pet Name Label
                            Text(
                              "Pet Name",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: _res.themes.black120,
                              ),
                            ),

                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              child: AppRoundedTextField(
                                onChanged: (value) =>
                                    editPetViewModel.updatePetName(value),
                                controller: _nameController,
                                hintText: "Name (eg. Tommy)",
                                res: _res,
                                keyboardType: TextInputType.emailAddress,
                              ),
                            ),

                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              child: Text(
                                "Date of Birth",
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: _res.themes.black120,
                                ),
                              ),
                            ),

                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Expanded(
                                  child: CommonDropdown(
                                    hint: "MM",
                                    value: editPetState.month,
                                    items: months,
                                    onChanged: editPetState.loading
                                        ? (v) {}
                                        : (value) => editPetViewModel
                                              .updateMonth(value),
                                    themes: _res.themes,
                                  ),
                                ),
                                const SizedBox(width: 20),
                                Expanded(
                                  child: CommonDropdown(
                                    hint: "DD",
                                    value: editPetState.day,
                                    items: days,
                                    onChanged: editPetState.loading
                                        ? (v) {}
                                        : (value) =>
                                              editPetViewModel.updateDay(value),
                                    themes: _res.themes,
                                  ),
                                ),
                                const SizedBox(width: 20),
                                Expanded(
                                  child: CommonDropdown(
                                    hint: "YYYY",
                                    value: editPetState.year,
                                    items: years,
                                    onChanged: editPetState.loading
                                        ? (v) {}
                                        : (value) => editPetViewModel
                                              .updateYear(value),
                                    themes: _res.themes,
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 16),
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              child: Text(
                                "Gender",
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: _res.themes.black120,
                                ),
                              ),
                            ),

                            Row(
                              mainAxisAlignment: MainAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: GenderOption(
                                    label: "Male",
                                    isSelected: editPetState.gender == "Male",
                                    onTap: editPetState.loading
                                        ? null
                                        : () => editPetViewModel.updateGender(
                                            "Male",
                                          ),
                                    themes: _res.themes,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: GenderOption(
                                    label: "Female",
                                    isSelected: editPetState.gender == "Female",
                                    onTap: editPetState.loading
                                        ? null
                                        : () => editPetViewModel.updateGender(
                                            "Female",
                                          ),
                                    themes: _res.themes,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        Spacer(),
                        ContinueButton(
                          height: 55,
                          label: editPetState.loading ? "Saving..." : "Save",
                          onTap: editPetState.loading
                              ? null
                              : () async {
                                  if (!mounted) return;

                                  final error = await editPetViewModel
                                      .savePetData();

                                  if (!mounted) return;

                                  try {
                                    if (error != null) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text(error),
                                          backgroundColor: Colors.red,
                                          duration: const Duration(seconds: 2),
                                        ),
                                      );
                                    } else {
                                      editPetViewModel.navigateBack();
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'Pet data saved successfully',
                                          ),
                                          backgroundColor: Colors.green,
                                          duration: const Duration(seconds: 2),
                                        ),
                                      );
                                    }
                                  } catch (e) {
                                    // Widget was disposed, ignore SnackBar
                                    _logger.w('Could not show SnackBar: $e');
                                  }
                                },
                          loading: editPetState.loading,
                          enabled: !editPetState.loading,
                        ),
                      ],
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}
