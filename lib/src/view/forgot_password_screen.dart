import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:whiskers_flutter_app/src/styles/utils/app_styles.dart';
import 'package:whiskers_flutter_app/src/view/login_page.dart';
import 'package:whiskers_flutter_app/src/widgets/common_widgets/back_button.dart';
import '../common_utility/common_utility.dart';
import '../logger/log_handler.dart';
import '../provider.dart';
import '../styles/resources.dart';
import '../widgets/common_widgets/New/continue_button.dart';

/// Screen for requesting password reset email.
/// Supports two modes:
/// - Forgot Password: For logged-out users (email field empty)
/// - Reset Password: For logged-in users (email pre-filled, isResetMode = true)
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  /// When true, indicates this is for a logged-in user changing their password
  final bool isResetMode;

  const ForgotPasswordScreen({super.key, this.isResetMode = false});

  @override
  ForgotPasswordScreenState createState() => ForgotPasswordScreenState();
}

class ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  late final Resources _res;
  late Logger _logger;
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  bool _isLoading = false;
  bool _emailSent = false;
  String? _sentEmail;
  bool _isResetMode = false;

  @override
  void initState() {
    super.initState();
    _logger = ref.read(loggerProvider);
    _res = ref.read(resourceProvider);
    _isResetMode = widget.isResetMode;

    // Pre-fill email if in reset mode (user is logged in)
    if (_isResetMode) {
      _loadUserEmail();
    }

    // Listen to email changes - if user edits email after sending, reset the state
    _emailController.addListener(() {
      if (_emailSent && _sentEmail != null) {
        final currentEmail = _emailController.text.trim();
        if (currentEmail != _sentEmail) {
          setState(() {
            _emailSent = false;
            _sentEmail = null;
          });
        }
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(statusBarHandler).setStatusBarColor(_res.themes.lightOrange);
    });
  }

  Future<void> _loadUserEmail() async {
    try {
      final sharedPrefs = ref.read(sharedPreferencesServiceProvider);
      final email = await sharedPrefs.getUserEmail();
      if (email != null && email.isNotEmpty && mounted) {
        setState(() {
          _emailController.text = email;
        });
      }
    } catch (e) {
      _logger.e('Error loading user email: $e');
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  String? _validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email is required';
    }
    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );
    if (!emailRegex.hasMatch(value.trim())) {
      return 'Please enter a valid email';
    }
    return null;
  }

  Future<void> _sendResetEmail() async {
    FocusScope.of(context).unfocus();
    if (!mounted) return;

    if (!_formKey.currentState!.validate()) {
      _logger.w('Email validation failed');
      return;
    }

    setState(() => _isLoading = true);

    try {
      await Supabase.instance.client.auth.resetPasswordForEmail(
        _emailController.text.trim(),
        redirectTo: "https://whiskersaipet.com/appopen/forgotpassword",
      );

      setState(() {
        _isLoading = false;
        _emailSent = true;
        _sentEmail = _emailController.text.trim();
      });

      _logger.i('Password reset email sent successfully');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Password reset link sent to your email'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      setState(() => _isLoading = false);
      _logger.e('Error sending reset email: $e');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Server Error, Please try again'),
            backgroundColor: _res.themes.red100,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final keyboardHeight = MediaQuery.of(context).viewInsets.bottom;

    // Dynamic content based on mode
    final title = _isResetMode ? "Change Password" : "Forgot Password?";
    final subtitle = _emailSent
        ? "Check your email for the password reset link. For security, please open it on this device."
        : _isResetMode
        ? "We'll send a secure link to your email. For added security, open the link on this device to change your password."
        : "Enter your email address and we'll send you a link to reset your password.";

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
                              title,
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
                                subtitle,
                                style: AppTextStyle().commonTextStyle(
                                  fontSize: 15,
                                  appFontStyle: AppFontStyle.medium,
                                  textColor: const Color(0XFF6B6B6B),
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),

                            AppRoundedTextField(
                              controller: _emailController,
                              hintText: "Enter your email",
                              res: _res,
                              onTapOutside: (w) =>
                                  FocusScope.of(context).unfocus(),
                              keyboardType: TextInputType.emailAddress,
                              validator: _validateEmail,
                              enabled:
                                  !_emailSent, // Disable editing after sent
                            ),

                            const SizedBox(height: 40),

                            if (!_emailSent)
                              ContinueButton(
                                label: _isLoading
                                    ? "Sending..."
                                    : "Send Reset Link",
                                onTap: !_isLoading ? _sendResetEmail : null,
                              ),

                            if (_emailSent)
                              ContinueButton(
                                label: _isResetMode ? "Done" : "Back to Login",
                                onTap: () {
                                  FocusScope.of(context).unfocus();
                                  Navigator.pop(context);
                                },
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
