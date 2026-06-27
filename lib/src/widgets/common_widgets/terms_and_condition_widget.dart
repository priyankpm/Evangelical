import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:whiskers_flutter_app/src/provider.dart';
import 'package:whiskers_flutter_app/src/styles/resources.dart';
import 'package:whiskers_flutter_app/src/styles/utils/app_styles.dart';

import '../../common_utility/common_utility.dart';

class TermsAndConditionWidget extends ConsumerWidget {
  const TermsAndConditionWidget(this.voidCallback, {super.key});

  final BoolCallback voidCallback;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Resources resources = ref.read(resourceProvider);
    final bool checkBoxTicked =
        ref.watch(termsAndConditionProvider).isTermsAccepted ?? false;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        GestureDetector(
          onTap: () {
            voidCallback(!checkBoxTicked);
          },
          child: Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: checkBoxTicked ? const Color(0XFFC4C4C4) : Colors.white,
              border: Border.all(color: const Color(0XFFC4C4C4), width: 2),
              borderRadius: BorderRadius.circular(4),
            ),
            child: checkBoxTicked
                ? const Icon(Icons.check, size: 16, color: Colors.black)
                : null,
          ),
        ),

        const SizedBox(width: 8),
        Expanded(
          child: Text.rich(
            style: AppTextStyle().commonTextStyle(
              textColor: const Color(0XFF989898),
              fontSize: 13,
              appFontStyle: AppFontStyle.bold,
            ),
            TextSpan(
              children: [
                const TextSpan(text: "I agree to the "),
                TextSpan(
                  text: "Terms & Conditions",
                  style: AppTextStyle().commonTextStyle(
                    textColor: Colors.black,
                    fontSize: 13,
                    appFontStyle: AppFontStyle.bold,
                  ),
                  recognizer: TapGestureRecognizer()
                    ..onTap = () {
                      // TODO: Navigate to Terms page
                    },
                ),
                 TextSpan(
                  text: " and ",
                  style: AppTextStyle().commonTextStyle(
                    textColor: const Color(0XFF989898),
                    fontSize: 13,
                    appFontStyle: AppFontStyle.bold,
                  ),
                ),
                TextSpan(
                  text: "Privacy Policy",
                  style: AppTextStyle().commonTextStyle(
                    textColor: Colors.black,
                    fontSize: 13,
                    appFontStyle: AppFontStyle.bold,
                  ),
                  recognizer: TapGestureRecognizer()
                    ..onTap = () {
                      // TODO: Navigate to Privacy page
                    },
                ),
              ],
            ),
            textAlign: TextAlign.left,
          ),
        ),
      ],
    );
  }
}

typedef BoolCallback = void Function(bool);
