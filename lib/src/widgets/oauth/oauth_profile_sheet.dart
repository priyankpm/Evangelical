import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:whiskers_flutter_app/src/models/terms_accepted_model.dart';
import 'package:whiskers_flutter_app/src/provider.dart';
import 'package:whiskers_flutter_app/src/services/oauth_service.dart';
import 'package:whiskers_flutter_app/src/styles/resources.dart';
import 'package:whiskers_flutter_app/src/styles/utils/app_styles.dart';
import 'package:whiskers_flutter_app/src/view/login_page.dart';
import 'package:whiskers_flutter_app/src/widgets/common_widgets/New/continue_button.dart';
import 'package:whiskers_flutter_app/src/widgets/common_widgets/terms_and_condition_widget.dart';

import '../../common_utility/common_utility.dart';

/// Result from OAuth profile completion flow
class OAuthProfileResult {
  final String? displayName;
  final String gender;
  final DateTime birthday;
  final bool termsAccepted;

  const OAuthProfileResult({
    this.displayName,
    required this.gender,
    required this.birthday,
    required this.termsAccepted,
  });
}

/// Bottom sheet for collecting missing profile info after OAuth sign-in
class OAuthProfileSheet extends ConsumerStatefulWidget {
  final OAuthResult oauthResult;
  final VoidCallback onCancel;
  final void Function(OAuthProfileResult) onComplete;

  const OAuthProfileSheet({
    super.key,
    required this.oauthResult,
    required this.onCancel,
    required this.onComplete,
  });

  /// Show the profile completion sheet
  static Future<OAuthProfileResult?> show({
    required BuildContext context,
    required OAuthResult oauthResult,
  }) async {
    return showModalBottomSheet<OAuthProfileResult>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (ctx) => OAuthProfileSheet(
        oauthResult: oauthResult,
        onCancel: () => Navigator.of(ctx).pop(null),
        onComplete: (result) => Navigator.of(ctx).pop(result),
      ),
    );
  }

  @override
  ConsumerState<OAuthProfileSheet> createState() => _OAuthProfileSheetState();
}

class _OAuthProfileSheetState extends ConsumerState<OAuthProfileSheet> {
  late final Resources res;
  final _formKey = GlobalKey<FormState>();

  final TextEditingController nameController = TextEditingController();
  final TextEditingController dobController = TextEditingController();

  String? selectedGender;
  DateTime? selectedDateOfBirth;
  bool isLoading = false;
  bool _autoValidate = false;

  @override
  void initState() {
    super.initState();
    res = ref.read(resourceProvider);

    // Pre-fill name from OAuth if available
    if (widget.oauthResult.displayName != null) {
      nameController.text = widget.oauthResult.displayName!;
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    dobController.dispose();
    super.dispose();
  }

  Future<void> _selectDateOfBirth() async {
    if (isLoading) return;
    FocusScope.of(context).unfocus();

    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDateOfBirth ?? DateTime(2000, 1, 1),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: const Color(0xFFD7A86E),
              onPrimary: Colors.white,
              surface: res.themes.paleGrey,
              onSurface: res.themes.blackPure,
            ),
            dialogTheme: DialogThemeData(backgroundColor: res.themes.paleGrey),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && picked != selectedDateOfBirth) {
      setState(() {
        selectedDateOfBirth = picked;
        dobController.text = "${picked.day}/${picked.month}/${picked.year}";
      });
    }
  }

  void _onSubmit() {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      setState(() => _autoValidate = true);
      return;
    }

    final termsViewModel = ref.read(termsAndConditionProvider.notifier);
    if (!termsViewModel.isTermsAccepted()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please accept the terms and conditions"),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    widget.onComplete(
      OAuthProfileResult(
        displayName: nameController.text.trim().isNotEmpty
            ? nameController.text.trim()
            : widget.oauthResult.displayName,
        gender: selectedGender!,
        birthday: selectedDateOfBirth!,
        termsAccepted: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
          child: Form(
            key: _formKey,
            autovalidateMode: _autoValidate
                ? AutovalidateMode.onUserInteraction
                : AutovalidateMode.disabled,
            child: AbsorbPointer(
              absorbing: isLoading,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Handle bar
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Title
                  Text(
                    "Complete Your Profile",
                    style: AppTextStyle().commonTextStyle(
                      fontSize: 24,
                      appFontStyle: AppFontStyle.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),

                  // Subtitle with email
                  if (widget.oauthResult.email != null)
                    Text(
                      "Signing in as ${widget.oauthResult.email}",
                      style: AppTextStyle().commonTextStyle(
                        fontSize: 14,
                        textColor: Colors.grey[600],
                        appFontStyle: AppFontStyle.regular,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  const SizedBox(height: 24),

                  // Name field (pre-filled but editable)
                  _buildNameField(),
                  const SizedBox(height: 16),

                  // Gender dropdown
                  _buildGenderField(),
                  const SizedBox(height: 16),

                  // Date of birth
                  _buildDateOfBirthField(),
                  const SizedBox(height: 16),

                  // Terms & conditions
                  TermsAndConditionWidget((value) {
                    if (isLoading) return;
                    FocusScope.of(context).unfocus();
                    final termsViewModel = ref.read(
                      termsAndConditionProvider.notifier,
                    );
                    termsViewModel.notifyChanges(
                      TermsAcceptedModel(
                        isTermsAccepted: !termsViewModel.isTermsAccepted(),
                      ),
                    );
                    setState(() {});
                  }),
                  const SizedBox(height: 24),

                  // Continue button
                  ContinueButton(
                    label: isLoading ? "Please wait..." : "Continue",
                    onTap: isLoading ? null : _onSubmit,
                  ),
                  const SizedBox(height: 12),

                  // Cancel button
                  TextButton(
                    onPressed: isLoading ? null : widget.onCancel,
                    child: Text(
                      "Cancel",
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNameField() {
    return AppRoundedTextField(
      controller: nameController,
      hintText: "First Name",
      res: res,
      keyboardType: TextInputType.name,
      validator: validateName,
      enabled: !isLoading,
    );
  }

  Widget _buildGenderField() {
    return DropdownButtonFormField<String>(
      value: selectedGender,
      validator: validateGender,
      hint: Text(
        "Select Gender",
        style: AppTextStyle().commonTextStyle(
          textColor: const Color(0XFF989898),
          fontSize: 15,
          appFontStyle: AppFontStyle.semibold,
        ),
      ),
      decoration: InputDecoration(
        filled: true,
        fillColor: const Color(0XFFDEDEDE),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Colors.red, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Colors.red, width: 1.5),
        ),
        errorStyle: const TextStyle(color: Colors.red),
      ),
      dropdownColor: Colors.white,
      icon: const Icon(Icons.arrow_drop_down),
      isExpanded: true,
      style: const TextStyle(color: Colors.black87, fontSize: 16),
      items: ['Male', 'Female'].map((value) {
        return DropdownMenuItem<String>(
          value: value,
          child: Text(
            value,
            style: AppTextStyle().commonTextStyle(
              textColor: res.themes.blackPure,
              fontSize: 15,
              appFontStyle: AppFontStyle.semibold,
            ),
          ),
        );
      }).toList(),
      onChanged: isLoading
          ? null
          : (value) {
              FocusScope.of(context).unfocus();
              setState(() => selectedGender = value);
            },
    );
  }

  Widget _buildDateOfBirthField() {
    return GestureDetector(
      onTap: isLoading ? null : _selectDateOfBirth,
      child: AbsorbPointer(
        child: AppRoundedTextField(
          controller: dobController,
          hintText: "Date of Birth",
          res: res,
          enabled: !isLoading,
          validator: validateAge,
          suffixIcon: const Icon(
            Icons.calendar_today,
            color: Color(0XFF989898),
          ),
        ),
      ),
    );
  }
}
