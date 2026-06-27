import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:whiskers_flutter_app/src/common_utility/route_paths.dart';
import 'package:whiskers_flutter_app/src/common_utility/toast_utility.dart';
import 'package:whiskers_flutter_app/src/styles/utils/app_styles.dart';
import 'package:whiskers_flutter_app/src/view/login_page.dart';
import 'package:whiskers_flutter_app/src/widgets/common_widgets/back_button.dart';
import '../common_utility/common_utility.dart';
import '../logger/log_handler.dart';
import '../provider.dart';
import '../styles/resources.dart';
import '../widgets/common_widgets/New/continue_button.dart';

/// Screen for setting a new password (used for both forgot password and reset password flows)
class SetNewPasswordScreen extends ConsumerStatefulWidget {
  const SetNewPasswordScreen({super.key});

  @override
  SetNewPasswordScreenState createState() => SetNewPasswordScreenState();
}

class SetNewPasswordScreenState extends ConsumerState<SetNewPasswordScreen> {
  late final Resources _res;
  late Logger _logger;
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _logger = ref.read(loggerProvider);
    _res = ref.read(resourceProvider);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(statusBarHandler).setStatusBarColor(_res.themes.lightOrange);
    });
  }

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  String? _validatePassword(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Password is required';
    }
    if (value.length < 6) {
      return 'Password must be at least 6 characters';
    }
    return null;
  }

  String? _validateConfirmPassword(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please confirm your password';
    }
    if (value != _passwordController.text) {
      return 'Passwords do not match';
    }
    return null;
  }

  Future<void> _setNewPassword() async {
    FocusScope.of(context).unfocus();
    if (!mounted) return;

    if (!_formKey.currentState!.validate()) {
      _logger.w('Password validation failed');
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Update password using Supabase
      await Supabase.instance.client.auth.updateUser(
        UserAttributes(password: _passwordController.text.trim()),
      );

      _logger.i('Password updated successfully');

      if (!mounted) return;

      ToastUtility.showSuccessToast(context, 'Password updated successfully!');

      // Sign out the user and navigate to login
      await _signOutAndNavigateToLogin();
    } on AuthException catch (e) {
      setState(() => _isLoading = false);
      _logger.e('Auth error updating password: ${e.message}');

      if (!mounted) return;

      String errorMessage = 'Failed to update password';
      if (e.message.contains('expired') || e.message.contains('invalid')) {
        errorMessage =
            'Session expired. Please request a new password reset link.';
      } else if (e.message.contains('weak')) {
        errorMessage =
            'Password is too weak. Please choose a stronger password.';
      } else {
        errorMessage = e.message;
      }

      ToastUtility.showErrorToast(context, errorMessage);
    } catch (e) {
      setState(() => _isLoading = false);
      _logger.e('Error updating password: $e');

      if (!mounted) return;

      ToastUtility.showErrorToast(context, 'Server error. Please try again.');
    }
  }

  Future<void> _signOutAndNavigateToLogin() async {
    try {
      // Sign out the user
      await Supabase.instance.client.auth.signOut();
      _logger.i('User signed out after password change');
    } catch (e) {
      _logger.e('Error signing out: $e');
      // Continue to login screen even if signout fails
    }

    if (!mounted) return;

    // Small delay for toast visibility
    await Future.delayed(const Duration(milliseconds: 500));

    if (!mounted) return;

    // Navigate to login screen and clear stack
    Navigator.of(
      context,
    ).pushNamedAndRemoveUntil(RoutePaths.loginScreen, (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    final keyboardHeight = MediaQuery.of(context).viewInsets.bottom;
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Container(
        decoration: BoxDecoration(
          image: DecorationImage(image: AssetImage(loginBg), fit: BoxFit.cover),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                commonBackButton(context),
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      physics: const ClampingScrollPhysics(),
                      padding: EdgeInsets.only(
                        bottom: keyboardHeight > 0 ? keyboardHeight + 20 : 40,
                      ),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Text(
                              "Set New Password",
                              style: AppTextStyle().commonTextStyle(
                                fontSize: 32,
                                appFontStyle: AppFontStyle.bold,
                                textColor: _res.themes.blackPure,
                              ),
                              textAlign: TextAlign.center,
                            ),

                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 35,
                              ),
                              child: Text(
                                "Enter your new password below. You'll be signed out after updating.",
                                style: AppTextStyle().commonTextStyle(
                                  fontSize: 15,
                                  appFontStyle: AppFontStyle.medium,
                                  textColor: const Color(0XFF6B6B6B),
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),

                            AppRoundedTextField(
                              controller: _passwordController,
                              hintText: "New password",
                              res: _res,
                              onTapOutside: (w) =>
                                  FocusScope.of(context).unfocus(),
                              keyboardType: TextInputType.visiblePassword,
                              isPassword: true,
                              validator: _validatePassword,
                            ),

                            const SizedBox(height: 16),

                            AppRoundedTextField(
                              controller: _confirmPasswordController,
                              hintText: "Confirm new password",
                              res: _res,
                              onTapOutside: (w) =>
                                  FocusScope.of(context).unfocus(),
                              keyboardType: TextInputType.visiblePassword,
                              isPassword: true,
                              validator: _validateConfirmPassword,
                            ),

                            const SizedBox(height: 40),

                            ContinueButton(
                              label: _isLoading
                                  ? "Updating..."
                                  : "Update Password",
                              onTap: !_isLoading ? _setNewPassword : null,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
