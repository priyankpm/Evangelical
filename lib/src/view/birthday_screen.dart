import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:whiskers_flutter_app/src/styles/utils/app_styles.dart';

import '../common_utility/common_utility.dart';
import '../logger/log_handler.dart';
import '../provider.dart';
import '../styles/resources.dart';
import '../widgets/common_widgets/New/CommonDropdown.dart';
import '../widgets/common_widgets/New/background_paws.dart';
import '../widgets/common_widgets/New/continue_button.dart';
import '../widgets/common_widgets/back_button.dart';

class BirthdayScreen extends ConsumerStatefulWidget {
  const BirthdayScreen({super.key});

  @override
  BirthdayScreenState createState() => BirthdayScreenState();
}

class BirthdayScreenState extends ConsumerState<BirthdayScreen> {
  String? selectedMonth;
  String? selectedDay;
  String? selectedYear;
  late final Resources _res;
  late Logger _logger;

  @override
  void initState() {
    super.initState();
    _logger = ref.read(loggerProvider);
    _logger.i('BirthdayScreenState: initState called');
    _res = ref.read(resourceProvider);
  }

  @override
  Widget build(BuildContext context) {
    final birthdayViewModel = ref.watch(birthdayViewModelProvider);

    return Scaffold(

      body: Container(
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
                  Navigator.of(context).pop();
                },
              ),
              centerTitle: true,
              title: Text(
                "Your Birthday",
                style: AppTextStyle().commonTextStyle(
                  fontSize: 20,
                  appFontStyle: AppFontStyle.bold,
                ),
              ),
            ),
            SizedBox(height: 20),
            Spacer(),
            Text(
              "What is your birthdate?",
              style: AppTextStyle().commonTextStyle(
                fontSize: 16,
                appFontStyle: AppFontStyle.bold,
              ),
            ),

            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CommonDropdown(
                    hint: "MM",
                    value: selectedMonth,
                    items: List.generate(12, (i) => "${i + 1}"),
                    onChanged: birthdayViewModel.loading
                        ? null
                        : (val) => setState(() => selectedMonth = val),
                    themes: _res.themes,
                  ),
                  const SizedBox(width: 20),
                  CommonDropdown(
                    hint: "DD",
                    value: selectedDay,
                    items: List.generate(31, (i) => "${i + 1}"),
                    onChanged: birthdayViewModel.loading
                        ? null
                        : (val) => setState(() => selectedDay = val),
                    themes: _res.themes,
                  ),
                  const SizedBox(width: 20),
                  CommonDropdown(
                    hint: "YYYY",
                    value: selectedYear,
                    items: List.generate(
                      100,
                      (i) => "${DateTime.now().year - 17 - i}",
                    ),
                    onChanged: birthdayViewModel.loading
                        ? null
                        : (val) => setState(() => selectedYear = val),
                    themes: _res.themes,
                  ),
                ],
              ),
            ),

            if (birthdayViewModel.errorMessage != null)
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: _res.themes.red100.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: _res.themes.red100),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.error_outline,
                      color: _res.themes.red100,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        birthdayViewModel.errorMessage!,
                        style: TextStyle(
                          color: _res.themes.red100,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    if (!birthdayViewModel.loading)
                      IconButton(
                        icon: Icon(
                          Icons.close,
                          size: 16,
                          color: _res.themes.red100,
                        ),
                        onPressed: () => birthdayViewModel.clearError(),
                      ),
                  ],
                ),
              ),

            CommonButton(
              label: birthdayViewModel.loading ? "Saving..." : "Continue",
              onTap: birthdayViewModel.loading
                  ? null
                  : () {
                      if (birthdayViewModel.validateBirthday(
                        selectedMonth,
                        selectedDay,
                        selectedYear,
                      )) {
                        birthdayViewModel.saveBirthdayAndNavigate(
                          month: selectedMonth!,
                          day: selectedDay!,
                          year: selectedYear!,
                        );
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Please select a valid birthday',
                              style: TextStyle(color: _res.themes.pureWhite),
                            ),
                            backgroundColor: _res.themes.red100,
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      }
                    },
              loading: birthdayViewModel.loading,
              enabled:
                  !birthdayViewModel.loading &&
                  birthdayViewModel.validateBirthday(
                    selectedMonth,
                    selectedDay,
                    selectedYear,
                  ),
            ),

            SafeArea(
              child: AnimatedOpacity(
                opacity: birthdayViewModel.loading ? 0.5 : 1.0,
                duration: const Duration(milliseconds: 300),
                child: Image.asset(
                  birthdayImage,
                  height: 320,
                  width: 320,
                  fit: BoxFit.contain,
                ),
              ),
            )
          ],
        ),
      ),
    );
  }
}
