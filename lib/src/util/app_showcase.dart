import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:showcaseview/showcaseview.dart';
import 'package:whiskers_flutter_app/src/provider.dart';
import 'package:whiskers_flutter_app/src/styles/utils/app_styles.dart';

class AppShowcase {
  static Widget commonShowcase({
    required GlobalKey showcaseKey,
    required String title,
    required String description,
    required Widget child,
    required WidgetRef ref,
    required BuildContext context,
    required ShapeBorder targetShapeBorder,
    BorderRadius? targetBorderRadius,
    bool disableBarrierInteraction = false,
    VoidCallback? onSkip,
    VoidCallback? onBarrierClick,
    VoidCallback? onNext,
    bool showNextButton = true,
  }) {
    final showcaseManager = ref.read(showcaseFlowProvider.notifier);

    return Showcase.withWidget(
      key: showcaseKey,
      onBarrierClick: onBarrierClick,
      targetShapeBorder: targetShapeBorder,
      targetBorderRadius: targetBorderRadius,
      overlayColor: CupertinoColors.black,
      overlayOpacity: 0.85,
      disableDefaultTargetGestures: true,
      disableMovingAnimation: true,
      disableBarrierInteraction: disableBarrierInteraction,
      container: Container(
        margin: const EdgeInsets.symmetric(horizontal: 10),
        padding: const EdgeInsets.symmetric(horizontal: 12,vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFFFD288),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: AppTextStyle().commonTextStyle(
                    fontSize: 14,
                    appFontStyle: AppFontStyle.bold,
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    GestureDetector(
                      onTap:
                          onSkip ??
                          () {
                            ShowcaseView.get().dismiss();
                            showcaseManager.skipAllShowcases(context);
                          },
                      child: Text(
                        "Skip",
                        style: AppTextStyle().commonTextStyle(
                          fontSize: 14,
                           appFontStyle: AppFontStyle.bold,
                        ),
                      ),
                    ),
                    if (showNextButton && onNext != null) ...[
                      const SizedBox(width: 14),
                      GestureDetector(
                        onTap: onNext,
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.black),
                            borderRadius: BorderRadius.circular(5),
                            gradient: LinearGradient(
                              colors: [Color(0x80FFD288), Color(0x80B15600)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                          ),
                          child: Text(
                            "Next",
                            style: AppTextStyle().commonTextStyle(
                              fontSize: 13,
                              appFontStyle: AppFontStyle.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              description,
              style: AppTextStyle().commonTextStyle(
                fontSize: 13,
                appFontStyle: AppFontStyle.medium,
              ),
            ),
          ],
        ),
      ),
      child: child,
    );
  }
}
