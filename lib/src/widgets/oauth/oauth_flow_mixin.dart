import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:whiskers_flutter_app/src/common_utility/analytics_provider.dart';
import 'package:whiskers_flutter_app/src/common_utility/auth_helper.dart';
import 'package:whiskers_flutter_app/src/logger/log_handler.dart';
import 'package:whiskers_flutter_app/src/provider.dart';
import 'package:whiskers_flutter_app/src/services/oauth_service.dart';
import 'package:whiskers_flutter_app/src/widgets/oauth/oauth_profile_sheet.dart';

/// Mixin to handle OAuth sign-in flow in both login and create account screens
mixin OAuthFlowMixin<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  bool _oauthLoading = false;
  bool get oauthLoading => _oauthLoading;

  /// Handle OAuth provider sign-in
  Future<void> handleOAuthSignIn(OAuthProviderType provider) async {
    if (_oauthLoading) return;

    setState(() => _oauthLoading = true);

    // Set flag to suppress auth navigation during profile completion
    OAuthService.isOAuthFlowInProgress = true;

    try {
      mlog.i('🔐 Starting OAuth flow for ${provider.name}');

      // Reset terms acceptance for new OAuth flow
      ref.read(termsAndConditionProvider.notifier).resetTerms();

      // Perform OAuth sign-in and Supabase auth
      final oauthService = OAuthService();
      final result = await oauthService.signInWithProvider(provider);

      if (!mounted) return;

      // If user needs to complete profile (new user or missing info)
      if (result.isNewUser) {
        mlog.i('📝 New user detected, showing profile completion sheet');

        final profileResult = await OAuthProfileSheet.show(
          context: context,
          oauthResult: result.oauthResult,
        );

        if (!mounted) return;

        // User cancelled profile completion
        if (profileResult == null) {
          mlog.i('ℹ️ User cancelled profile completion');
          await _handleOAuthCancel();
          return;
        }

        // Update user profile with collected info
        await oauthService.updateUserProfile(
          fullName: profileResult.displayName,
          gender: profileResult.gender,
          birthday: profileResult.birthday,
        );

        mlog.i('✅ Profile completed successfully');

        // Track new user signup and profile completion
        AnalyticsProvider.push(
          AnalyticsEvent.userSignUp,
          params: {'provider': provider.name},
        );
        AnalyticsProvider.push(
          AnalyticsEvent.profileComplete,
          params: {'gender': profileResult.gender ?? ''},
        );
      } else {
        // Existing user - still need terms acceptance
        mlog.i('👤 Existing user, checking terms acceptance');

        // For existing users, show a quick terms dialog
        final termsAccepted = await _showQuickTermsDialog();

        if (!mounted) return;

        if (!termsAccepted) {
          mlog.i('ℹ️ User declined terms');
          await _handleOAuthCancel();
          return;
        }
      }

      // Clear the flag before triggering navigation
      OAuthService.isOAuthFlowInProgress = false;

      // Trigger the auth initialization manually since we suppressed it
      mlog.i('🚀 OAuth flow complete, initializing app');
      await AuthHelper.initializeAfterLogin(ref);

      if (mounted) {
        _showSuccessMessage('Signed in successfully!');
      }

      mlog.i('✅ OAuth sign-in complete');
    } on OAuthException catch (e) {
      mlog.w('OAuth error: ${e.message}');
      OAuthService.isOAuthFlowInProgress = false;

      if (!mounted) return;

      if (e.isCancelled) {
        // User cancelled - no error message needed
        return;
      }

      _showErrorMessage(e.message);
    } on AuthException catch (e) {
      mlog.e('Supabase auth error: ${e.message}');
      OAuthService.isOAuthFlowInProgress = false;

      if (!mounted) return;
      _showErrorMessage('Authentication failed. Please try again.');
    } catch (e, st) {
      mlog.e('Unexpected OAuth error: $e\n$st');
      OAuthService.isOAuthFlowInProgress = false;

      if (!mounted) return;
      _showErrorMessage('Something went wrong. Please try again.');
    } finally {
      OAuthService.isOAuthFlowInProgress = false;
      if (mounted) {
        setState(() => _oauthLoading = false);
      }
    }
  }

  /// Handle cancellation - sign out from OAuth and Supabase
  Future<void> _handleOAuthCancel() async {
    // Clear flag first to prevent any race conditions
    OAuthService.isOAuthFlowInProgress = false;

    try {
      // Sign out from Supabase
      await Supabase.instance.client.auth.signOut();
      // Sign out from OAuth provider
      await OAuthService().signOut();
    } catch (e) {
      mlog.w('Error during OAuth cancel cleanup: $e');
    }
  }

  /// Show quick terms acceptance dialog for existing OAuth users
  Future<bool> _showQuickTermsDialog() async {
    return await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            title: const Text('Terms & Conditions'),
            content: const Text(
              'By continuing, you agree to our Terms & Conditions and Privacy Policy.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFD7A86E),
                ),
                child: const Text('I Agree'),
              ),
            ],
          ),
        ) ??
        false;
  }

  void _showSuccessMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showErrorMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 3),
      ),
    );
  }
}
