import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:whiskers_flutter_app/src/common_utility/common_utility.dart';
import 'package:whiskers_flutter_app/src/services/oauth_service.dart';
import 'package:whiskers_flutter_app/src/styles/utils/app_styles.dart';

/// Social sign-in button variants
enum SocialButtonStyle { full, iconOnly }

/// A widget that displays social sign-in buttons (Google, Apple, Facebook)
class SocialSignInButtons extends ConsumerWidget {
  final Future<void> Function(OAuthProviderType provider) onProviderTap;
  final bool isLoading;
  final SocialButtonStyle style;

  const SocialSignInButtons({
    super.key,
    required this.onProviderTap,
    this.isLoading = false,
    this.style = SocialButtonStyle.full,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Divider with "or" text
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Row(
            children: [
              Expanded(child: Divider(color: Colors.grey[400])),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  "or continue with",
                  style: AppTextStyle().commonTextStyle(
                    fontSize: 14,
                    textColor: Colors.grey[600],
                    appFontStyle: AppFontStyle.medium,
                  ),
                ),
              ),
              Expanded(child: Divider(color: Colors.grey[400])),
            ],
          ),
        ),

        // Social buttons
        if (style == SocialButtonStyle.full) ...[
          _GoogleSignInButton(
            onTap: isLoading
                ? null
                : () => onProviderTap(OAuthProviderType.google),
            isLoading: isLoading,
          ),
          // Future: Add Apple and Facebook buttons here
        ] else ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _SocialIconButton(
                icon: _googleIcon,
                onTap: isLoading
                    ? null
                    : () => onProviderTap(OAuthProviderType.google),
              ),
              // Future: Add Apple and Facebook icon buttons here
            ],
          ),
        ],
      ],
    );
  }

  static const _googleIcon = 'assets/Icons/google_icon.svg';
}

/// Full-width Google sign-in button
class _GoogleSignInButton extends StatelessWidget {
  final VoidCallback? onTap;
  final bool isLoading;

  const _GoogleSignInButton({required this.onTap, this.isLoading = false});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
          side: BorderSide(color: Colors.grey[300]!),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          backgroundColor: Colors.white,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Google "G" logo
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(4)),
              child: Image.asset(googleIcon),
            ),
            const SizedBox(width: 12),
            Text(
              isLoading ? "Signing in..." : "Continue with Google",
              style: AppTextStyle().commonTextStyle(
                fontSize: 15,
                textColor: const Color(0xFF1F1F1F),
                appFontStyle: AppFontStyle.semibold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Small circular social icon button
class _SocialIconButton extends StatelessWidget {
  final String icon;
  final VoidCallback? onTap;

  const _SocialIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(28),
        child: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.grey[300]!),
          ),
          child: Center(
            child: SizedBox(
              width: 28,
              height: 28,
              child: Image.asset(googleIcon),
            ),
          ),
        ),
      ),
    );
  }
}
