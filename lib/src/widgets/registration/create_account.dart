import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:whiskers_flutter_app/src/models/terms_accepted_model.dart';
import 'package:whiskers_flutter_app/src/provider.dart';
import 'package:whiskers_flutter_app/src/styles/resources.dart';
import 'package:whiskers_flutter_app/src/styles/utils/app_styles.dart';
import 'package:whiskers_flutter_app/src/view/login_page.dart';
import 'package:whiskers_flutter_app/src/viewmodel/create_account/create_account_viewmodel.dart';
import 'package:whiskers_flutter_app/src/viewmodel/terms_and_condition_viewmodel.dart';
import 'package:whiskers_flutter_app/src/widgets/oauth/oauth_flow_mixin.dart';
import 'package:whiskers_flutter_app/src/widgets/oauth/social_sign_in_buttons.dart';

import '../../common_utility/common_utility.dart';
import '../../logger/log_handler.dart';
import '../common_widgets/sign_up_widget.dart';
import '../common_widgets/terms_and_condition_widget.dart';

class CreateAccount extends ConsumerStatefulWidget {
  const CreateAccount({super.key});

  @override
  CreateAccountState createState() => CreateAccountState();
}

class CreateAccountState extends ConsumerState<CreateAccount>
    with OAuthFlowMixin<CreateAccount> {
  late Resources res;
  late Logger logger;
  late TermsAndConditionViewModel termsAndConditionViewModel;
  late CreateAccountViewModel createAccountViewModel;

  final TextEditingController nameController = TextEditingController();
  final TextEditingController emailPhoneController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController dobController = TextEditingController();
  final TextEditingController genderController = TextEditingController();
  final TextEditingController debugNumberController = TextEditingController();

  final FocusNode nameFocus = FocusNode();
  final FocusNode emailFocus = FocusNode();
  final FocusNode passwordFocus = FocusNode();

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  bool isLoading = false;
  bool obscurePassword = true;
  // Enables form autovalidation once we detect a failed validation attempt.
  bool _autoValidate = false;

  String? selectedGender;
  DateTime? selectedDateOfBirth;

  @override
  void initState() {
    super.initState();
    res = ref.read(resourceProvider);
    logger = ref.read(loggerProvider);
    createAccountViewModel = ref.read(createAccountProvider.notifier);
    termsAndConditionViewModel = ref.read(termsAndConditionProvider.notifier);
    // Attach listeners to close keyboard when any field loses focus
    for (final node in [nameFocus, emailFocus, passwordFocus]) {
      node.addListener(() {
        if (!node.hasFocus) FocusScope.of(context).unfocus();
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(statusBarHandler).setStatusBarColor(res.themes.lightOrange);
    });
  }

  @override
  void dispose() {
    nameController.dispose();
    emailPhoneController.dispose();
    passwordController.dispose();
    dobController.dispose();
    genderController.dispose();
    debugNumberController.dispose();
    super.dispose();
  }

  Future<void> _selectDateOfBirth() async {
    if (isLoading) return; // Prevent date picker during API call
    FocusScope.of(context).unfocus();

    final DateTime? picked = await showDatePicker(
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

  Future<void> _signUpWithSupabase() async {
    // Always close keyboard when button is pressed
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      setState(() {
        // Once validation fails, enable autovalidation for quicker feedback.
        _autoValidate = true;
      });
      // Inform the user about incomplete/invalid fields before leaving.
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please ensure all fields are filled correctly"),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (!termsAndConditionViewModel.isTermsAccepted()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please accept the terms and conditions"),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final emailOrPhone = emailPhoneController.text.trim();
    final password = passwordController.text.trim();
    final fullName = nameController.text.trim();

    setState(() => isLoading = true);

    try {
      AuthResponse response;
      if (emailOrPhone.contains('@')) {
        response = await Supabase.instance.client.auth.signUp(
          email: emailOrPhone,
          password: password,
          data: {
            'full_name': fullName,
            'gender': selectedGender,
            'birthday': selectedDateOfBirth!.toIso8601String(),
          },
          emailRedirectTo: "https://whiskersaipet.com/appopen/login/",
        );
      } else {
        response = await Supabase.instance.client.auth.signUp(
          phone: emailOrPhone,
          password: password,
          data: {
            'full_name': fullName,
            'gender': selectedGender,
            'birthday': selectedDateOfBirth!.toIso8601String(),
          },
        );
      }

      if (response.user != null) {
        final userId = response.user!.id;
        logger.d('User created: $userId');

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                response.session == null
                    ? "Account created! Please confirm your email."
                    : "Account created successfully!",
              ),
              backgroundColor: Colors.green,
            ),
          );
        }

        if (response.session != null) {
          // Session exists - AuthStateService will handle navigation
          // via auth state listener, no need to navigate here
          logger.i(
            'Account created with session - AuthStateService will handle navigation',
          );
        } else {
          // No session (email confirmation required) - navigate to login
          ref
              .read(navigationServiceProvider)
              .pushReplacementNamed(RoutePaths.loginScreen);
        }
      }
    } on AuthException catch (e) {
      logger.e('Signup error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Server Error, Please try again"),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      logger.e('Unexpected error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('An unexpected error occurred'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  // Future<void> _signInWithGoogleSupabase() async {
  //   setState(() => isLoading = true);
  //
  //   try {
  //     final GoogleSignIn signIn = GoogleSignIn.instance;
  //
  //     await signIn.initialize();
  //
  //     final googleAccount = await signIn.authenticate();
  //     final googleAuthorization = await googleAccount.authorizationClient
  //         .authorizationForScopes([]);
  //     final googleAuthentication = googleAccount.authentication;
  //     final idToken = googleAuthentication.idToken;
  //     final accessToken = googleAuthorization?.accessToken;
  //
  //     if (idToken == null) {
  //       throw 'No ID Token found.';
  //     }
  //
  //     final response = await Supabase.instance.client.auth.signInWithIdToken(
  //       provider: OAuthProvider.google,
  //       idToken: idToken,
  //       accessToken: accessToken,
  //     );
  //
  //     if (response.user != null) {
  //       logger.d('Google user logged in: ${response.user!.email}');
  //
  //       if (mounted) {
  //         ScaffoldMessenger.of(context).showSnackBar(
  //           const SnackBar(
  //             content: Text('Google login successful!'),
  //             backgroundColor: Colors.green,
  //           ),
  //         );
  //       }
  //
  //       ref
  //           .read(navigationServiceProvider)
  //           .pushNamed(RoutePaths.selectPetScreen);
  //     } else {
  //       throw Exception('No user returned from Supabase after Google login');
  //     }
  //   } on AuthException catch (e) {
  //     logger.e('Supabase AuthException: ${e.message}');
  //     if (mounted) {
  //       ScaffoldMessenger.of(context).showSnackBar(
  //         SnackBar(content: Text(e.message), backgroundColor: Colors.red),
  //       );
  //     }
  //   } catch (e) {
  //     logger.e('Unexpected Google sign-in error: $e');
  //     if (mounted) {
  //       ScaffoldMessenger.of(context).showSnackBar(
  //         const SnackBar(
  //           content: Text('An unexpected error occurred'),
  //           backgroundColor: Colors.red,
  //         ),
  //       );
  //     }
  //   } finally {
  //     if (mounted) setState(() => isLoading = false);
  //   }
  // }

  void _populateDebugData() {
    final text = debugNumberController.text.trim();
    if (text.isEmpty) return;

    final number = int.tryParse(text);
    if (number == null) return;

    final debugData = getDebugDummyData(number);

    setState(() {
      nameController.text = debugData['name'];
      emailPhoneController.text = debugData['email'];
      passwordController.text = debugData['password'];
      selectedGender = debugData['gender'];
      genderController.text = debugData['gender'];

      // Parse DOB
      final dobParts = (debugData['dob'] as String).split('/');
      if (dobParts.length == 3) {
        final day = int.tryParse(dobParts[0]);
        final month = int.tryParse(dobParts[1]);
        final year = int.tryParse(dobParts[2]);
        if (day != null && month != null && year != null) {
          selectedDateOfBirth = DateTime(year, month, day);
          dobController.text = debugData['dob'];
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final scaffold = Scaffold(
      resizeToAvoidBottomInset: true,
      body: Container(
        decoration: BoxDecoration(
          image: DecorationImage(image: AssetImage(loginBg), fit: BoxFit.cover),
        ),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Form(
              key: _formKey,
              // Toggle autovalidation after the first failed submit.
              autovalidateMode: _autoValidate
                  ? AutovalidateMode.onUserInteraction
                  : AutovalidateMode.disabled,
              child: AbsorbPointer(
                absorbing:
                    isLoading, // Disable all interactions during API call
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(vertical: 64, horizontal: 16),
                  physics: const ClampingScrollPhysics(),
                  child: Column(
                    children: [
                      Center(
                        child: AutoSizeText(
                          "Create Account",
                          maxLines: 1,
                          style: AppTextStyle().commonTextStyle(
                            fontSize: 32,
                            appFontStyle: AppFontStyle.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 32),
                      _buildNameField(),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: _buildEmailPhoneField(),
                      ),
                      _buildGenderField(),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: _buildDateOfBirthField(),
                      ),
                      _buildPasswordField(),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: AbsorbPointer(
                          absorbing:
                              isLoading, // Disable interaction when loading
                          child: TermsAndConditionWidget((bool value) {
                            if (isLoading)
                              return; // Prevent changes during loading
                            FocusScope.of(context).unfocus();
                            termsAndConditionViewModel.notifyChanges(
                              TermsAcceptedModel(
                                isTermsAccepted: !termsAndConditionViewModel
                                    .isTermsAccepted(),
                              ),
                            );
                            setState(() {});
                          }),
                        ),
                      ),

                      // const SizedBox(height: 0),
                      SignUpWidget(
                        verticalPadding: 0,
                        onSignUpPressed: () async {
                          await _signUpWithSupabase();
                        },
                        onJoinNowPressed: () {
                          ref
                              .read(navigationServiceProvider)
                              .pushReplacementNamed(RoutePaths.loginScreen);
                        },
                        isLoading: isLoading || oauthLoading,
                      ),

                      // Social sign-in buttons
                      SocialSignInButtons(
                        onProviderTap: handleOAuthSignIn,
                        isLoading: isLoading || oauthLoading,
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    if (kDebugMode && false) {
      return Stack(
        children: [
          scaffold,
          Positioned(
            top: 50,
            left: 20,
            right: 20,
            child: Material(
              elevation: 8,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.95),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: debugNumberController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          hintText: 'Debug number',
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: _populateDebugData,
                      child: const Text('Fill Debug Data'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    }

    return scaffold;
  }

  Widget _buildNameField() {
    return AppRoundedTextField(
      controller: nameController,
      hintText: "First Name",
      res: res,
      keyboardType: TextInputType.emailAddress,
      validator: validateName,
      enabled: !isLoading,
    );
  }

  Widget _buildEmailPhoneField() {
    return AppRoundedTextField(
      controller: emailPhoneController,
      hintText: "Email",
      res: res,
      keyboardType: TextInputType.emailAddress,
      validator: validateEmail,
      enabled: !isLoading,
    );
  }

  Widget _buildGenderField() {
    return DropdownButtonFormField<String>(
      initialValue: selectedGender,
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
        errorStyle: TextStyle(color: Colors.red),
      ),
      dropdownColor: Colors.white,
      icon: const Icon(Icons.arrow_drop_down),
      isExpanded: true,
      style: const TextStyle(color: Colors.black87, fontSize: 16),
      items: ['Male', 'Female'].map((String value) {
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
          : (String? newValue) {
              FocusScope.of(context).unfocus();
              setState(() {
                selectedGender = newValue;
                genderController.text = newValue ?? '';
              });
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
          suffixIcon: Icon(
            Icons.calendar_today,
            color: const Color(0XFF989898),
          ),
        ),
      ),
    );
  }

  Widget _buildPasswordField() {
    return AppRoundedTextField(
      controller: passwordController,
      hintText: "Password",
      res: res,
      isPassword: obscurePassword,
      validator: validatePassword,
      enabled: !isLoading,
      suffixIcon: GestureDetector(
        onTap: isLoading
            ? null
            : () => setState(() => obscurePassword = !obscurePassword),
        child: Icon(
          !obscurePassword
              ? Icons.visibility_off_outlined
              : Icons.visibility_outlined,
          color: const Color(0XFF989898),
        ),
      ),
    );
  }
}

Map<String, dynamic> getDebugDummyData(int aliasNumber) {
  return {
    "name": "Adi BG $aliasNumber",
    "email": "thebadgames+wh${aliasNumber}@proton.me",
    "password": "asdf1234",
    "gender": "Male",
    "dob": "15/08/1995",
  };
}
