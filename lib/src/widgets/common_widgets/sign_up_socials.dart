import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:whiskers_flutter_app/src/provider.dart';
import 'package:whiskers_flutter_app/src/styles/resources.dart';
import 'package:whiskers_flutter_app/src/styles/utils/app_styles.dart';

import '../../common_utility/common_utility.dart';

class SignUpSocials extends ConsumerWidget {
  const SignUpSocials(
    this.googleCallback,
    this.appleCallback,
    this.facebookCallback, {
    super.key,
  });

  final VoidCallback googleCallback;
  final VoidCallback appleCallback;
  final VoidCallback facebookCallback;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Resources resources = ref.read(resourceProvider);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const SizedBox(height: 16),
        Center(
          child: Text(
            signUpWithString,
            style: AppTextStyle().commonTextStyle(
              textColor: const Color(0XFF989898),
              fontSize: 14,
              appFontStyle: AppFontStyle.bold,
            ),
          ),
        ),

        const SizedBox(height: 16),

        // Row of Social Buttons
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 50),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _socialButton(googleLogoSvg, resources, googleCallback),
              _socialButton(appleLogoSvg, resources, appleCallback),
              _socialButton(facebookLogoSvg, resources, facebookCallback),
            ],
          ),
        ),
      ],
    );
  }

  Widget _socialButton(
    String assetPath,
    Resources resources,
    VoidCallback callback,
  ) {
    return GestureDetector(
      onTap: callback,
      child: Container(
        width: 60,
        height: 50,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          gradient: LinearGradient(
            colors: [Color(0x80FFD288), Color(0x80B15600)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: SvgPicture.asset(
          assetPath,
          fit: BoxFit.contain,
          color: Colors.black,
          width: 55,
          height: 55,
        ),
      ),
    );
  }
}
