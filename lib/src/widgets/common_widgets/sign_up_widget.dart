  import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/cupertino.dart';
  import 'package:flutter/material.dart';
  import 'package:hooks_riverpod/hooks_riverpod.dart';
  import 'package:whiskers_flutter_app/src/provider.dart';
  import 'package:whiskers_flutter_app/src/styles/resources.dart';
  import 'package:whiskers_flutter_app/src/styles/utils/app_styles.dart';
  import 'package:whiskers_flutter_app/src/widgets/common_widgets/New/continue_button.dart';

  import '../../common_utility/common_utility.dart';

  class SignUpWidget extends ConsumerWidget {
    const SignUpWidget({
      super.key,
      required this.onSignUpPressed,
      this.onJoinNowPressed,
      this.isLoading = false,
      this.buttonWidth = 229,
      this.buttonHeight = 47,
      this.verticalPadding = 20,
      this.horizontalPadding = 20,
      this.spacing = 16,
    });

    final VoidCallback onSignUpPressed;
    final VoidCallback? onJoinNowPressed;
    final bool isLoading;
    final double buttonWidth;
    final double buttonHeight;
    final double verticalPadding;
    final double horizontalPadding;
    final double spacing;

    @override
    Widget build(BuildContext context, WidgetRef ref) {
      final Resources resources = ref.read(resourceProvider);

      return Padding(
        padding: EdgeInsets.symmetric(
          vertical: verticalPadding,
          horizontal: horizontalPadding,
        ),
        child: Center(
          child: Column(
            children: [
              _buildSignUpButton(resources),
              SizedBox(height: spacing),
              _buildAccountSection(resources),
            ],
          ),
        ),
      );
    }

    Widget _buildSignUpButton(Resources resources) {
      return ContinueButton(
        label: isLoading ? "Creating account ..." : signUpString,
        onTap: isLoading ? null : onSignUpPressed,
      );
    }

    Widget _buildAccountSection(Resources resources) {
      return SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: isLoading ? null : onJoinNowPressed,
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0x15C6A200), // light golden
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
          ),
          child: AutoSizeText.rich(
            TextSpan(
              text: alreadyHaveAnAccountString + ' ',
              style: AppTextStyle().commonTextStyle(
                textColor: const Color(0xFF2B2B2B),
                fontSize: 14,
                appFontStyle: AppFontStyle.bold,
              ),
              children: [
                TextSpan(
                  text: joinNowString,
                  style: AppTextStyle().commonTextStyle(
                    textColor: Colors.black,
                    fontSize: 14,
                    appFontStyle: AppFontStyle.bold,
                  ),
                ),
              ],
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
          ),
        ),
      );
    }


  }
