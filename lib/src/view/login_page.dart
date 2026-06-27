import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:whiskers_flutter_app/src/styles/utils/app_styles.dart';
import 'package:whiskers_flutter_app/src/viewmodel/data_sync/media_storage.dart';
import 'package:whiskers_flutter_app/src/widgets/oauth/oauth_flow_mixin.dart';
import 'package:whiskers_flutter_app/src/widgets/oauth/social_sign_in_buttons.dart';

import '../common_utility/common_utility.dart';
import '../logger/log_handler.dart';
import '../provider.dart';
import '../styles/resources.dart';
import '../viewmodel/login_screen/login_screen_viewmodel.dart';
import '../widgets/common_widgets/New/continue_button.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  LoginScreenState createState() => LoginScreenState();
}

class LoginScreenState extends ConsumerState<LoginScreen>
    with OAuthFlowMixin<LoginScreen> {
  late final Resources _res;
  late Logger _logger;
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _responsePrinted = false;
  bool _obscurePassword = true;

  final FocusNode emailFocus = FocusNode();
  final FocusNode passwordFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _logger = ref.read(loggerProvider);
    _res = ref.read(resourceProvider);
    // Attach listeners to close keyboard when any field loses focus
    for (final node in [emailFocus, passwordFocus]) {
      node.addListener(() {
        if (!node.hasFocus) FocusScope.of(context).unfocus();
      });
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(statusBarHandler).setStatusBarColor(_res.themes.lightOrange);
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loginViewModel = ref.read(loginProvider.notifier);
    final loginState = ref.watch(loginProvider);

    if (loginState.response != null && !_responsePrinted) {
      _responsePrinted = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _handleLoginResponse(loginState.response!);
      });
    }

    if (loginState.response == null) {
      _responsePrinted = false;
    }

    if (loginState.errorMessage != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              loginState.errorMessage ?? "Server Error, Please try again",
            ),
            backgroundColor: _res.themes.red100,
          ),
        );
        loginViewModel.clearError();
      });
    }

    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: Container(
        decoration: BoxDecoration(
          image: DecorationImage(image: AssetImage(loginBg), fit: BoxFit.cover),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Center(
                  child: AbsorbPointer(
                    absorbing: loginState.loading,
                    child: SingleChildScrollView(
                      padding: EdgeInsets.symmetric(
                        vertical: 32,
                        horizontal: 16,
                      ),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Center(
                              child: Text(
                                "Login",
                                style: AppTextStyle().commonTextStyle(
                                  fontSize: 32,
                                  appFontStyle: AppFontStyle.bold,
                                  textColor: _res.themes.blackPure,
                                ),
                              ),
                            ),

                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              child: _buildEmailField(
                                loginViewModel,
                                !loginState.loading,
                              ),
                            ),

                            _buildPasswordField(
                              loginViewModel,
                              !loginState.loading,
                            ),

                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: loginState.loading
                                    ? null
                                    : () {
                                        FocusScope.of(context).unfocus();
                                        ref
                                            .read(navigationServiceProvider)
                                            .pushNamed(
                                              RoutePaths.forgotPasswordScreen,
                                            );
                                      },
                                style: TextButton.styleFrom(
                                  foregroundColor: _res.themes.darkGolden,
                                ),
                                child: Text(
                                  'Forgot Password?',
                                  style: TextStyle(fontWeight: FontWeight.w500),
                                ),
                              ),
                            ),

                            // Padding(
                            //   padding: const EdgeInsets.only(top: 15, bottom: 50),
                            //   child: _buildTermsCheckbox(),
                            // ),
                            SizedBox(height: 16),

                            ContinueButton(
                              label: loginState.loading
                                  ? "Logging in..."
                                  : "Login",
                              onTap: !loginState.loading && !oauthLoading
                                  ? () => {
                                      FocusScope.of(context).unfocus(),
                                      _login(loginViewModel),
                                    }
                                  : null,
                            ),

                            // Social sign-in buttons
                            SocialSignInButtons(
                              onProviderTap: handleOAuthSignIn,
                              isLoading: loginState.loading || oauthLoading,
                            ),

                            const SizedBox(height: 16),
                            _goToSignUp(_res, () {
                              FocusScope.of(context).unfocus();
                              ref
                                  .read(navigationServiceProvider)
                                  .pushReplacementNamed(
                                    RoutePaths.createAccount,
                                  );
                            }),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // SizedBox(height: 50),
          ],
        ),
      ),
    );
  }

  Widget _buildEmailField(LoginViewModel loginViewModel, bool enabled) {
    return AppRoundedTextField(
      controller: _emailController,
      hintText: "Email",
      res: _res,
      keyboardType: TextInputType.emailAddress,
      validator: validateEmail,
      enabled: enabled,
    );
  }

  Widget _buildPasswordField(LoginViewModel loginViewModel, bool enabled) {
    return AppRoundedTextField(
      controller: _passwordController,
      hintText: "Password",
      res: _res,
      isPassword: _obscurePassword,
      validator: validatePassword,
      enabled: enabled,
      suffixIcon: GestureDetector(
        onTap: enabled
            ? () => setState(() => _obscurePassword = !_obscurePassword)
            : null,
        child: Icon(
          !_obscurePassword
              ? Icons.visibility_off_outlined
              : Icons.visibility_outlined,
          color: const Color(0XFF989898),
        ),
      ),
    );
  }

  Widget _goToSignUp(Resources resources, VoidCallback? onJoinNowPressed) {
    final loginState = ref.watch(loginProvider);
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: loginState.loading ? null : onJoinNowPressed,
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0x15C6A200), // light golden
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
        ),
        child: AutoSizeText.rich(
          TextSpan(
            text: createAccountInstead,
            style: AppTextStyle().commonTextStyle(
              textColor: const Color(0xFF2B2B2B),
              fontSize: 14,
              appFontStyle: AppFontStyle.bold,
            ),
          ),
          textAlign: TextAlign.center,
          maxLines: 2,
        ),
      ),
    );
  }

  Future<void> _login(LoginViewModel viewModel) async {
    final allMedia = await MediaStorage.getAllMedia();
    print("allMediaallMedia$allMedia");
    if (!mounted) return;

    if (!_formKey.currentState!.validate()) {
      _logger.w('Login form validation failed - Email or Password invalid');
      return;
    }

    _logger.i('Login form validation passed');

    viewModel.updatePassword(_passwordController.text);
    viewModel.updateEmail(_emailController.text.trim());

    viewModel
        .login()
        .then((response) {
          _logger.i('Login process completed');
        })
        .catchError((error) {
          _logger.e('Login error: $error');
          _responsePrinted = false;
        });
  }

  void _handleLoginResponse(dynamic response) {
    _logger.i('=== LOGIN RESPONSE ===');
    _logger.i('Response Type: ${response.runtimeType}');

    if (response != null && response is AuthResponse) {
      _logger.i('✅ AuthResponse detected');
    }
    _logger.i('=== END LOGIN RESPONSE ===');
  }
}

class AppRoundedTextField extends StatefulWidget {
  final TextEditingController controller;
  final String hintText;
  final bool isPassword;
  final Function(String)? onChanged;
  final VoidCallback? onTap;
  final TextInputType? keyboardType;
  final dynamic res;
  final Widget? suffixIcon;
  final String? Function(String?)? validator;
  final Function(PointerDownEvent)? onTapOutside;
  final bool enabled;

  const AppRoundedTextField({
    super.key,
    required this.controller,
    required this.hintText,
    this.isPassword = false,
    this.onChanged,
    this.onTap,
    this.onTapOutside,
    this.keyboardType,
    required this.res,
    this.suffixIcon,
    this.validator,
    this.enabled = true,
  });

  @override
  State<AppRoundedTextField> createState() => _AppRoundedTextFieldState();
}

class _AppRoundedTextFieldState extends State<AppRoundedTextField> {
  @override
  Widget build(BuildContext context) {
    final res = widget.res;

    return TextFormField(
      controller: widget.controller,
      obscureText: widget.isPassword,
      keyboardType: widget.keyboardType,
      validator: widget.validator,
      enabled: widget.enabled,
      onTapOutside: widget.onTapOutside,
      decoration: InputDecoration(
        hintText: widget.hintText,
        hintStyle: AppTextStyle().commonTextStyle(
          textColor: const Color(0XFF989898),
          fontSize: 15,
          appFontStyle: AppFontStyle.semibold,
        ),
        filled: true,
        fillColor: const Color(0XFFDEDEDE),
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
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        suffixIcon: widget.suffixIcon,
        errorStyle: AppTextStyle().commonTextStyle(
          textColor: Colors.red,
          fontSize: 12,
          appFontStyle: AppFontStyle.medium,
        ),
      ),
      style: AppTextStyle().commonTextStyle(
        textColor: res.themes.blackPure,
        fontSize: 15,
        appFontStyle: AppFontStyle.semibold,
      ),
      onChanged: widget.onChanged,
      onTap: widget.onTap,
    );
  }
}
