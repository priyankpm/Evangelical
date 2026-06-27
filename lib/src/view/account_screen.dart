import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:whiskers_flutter_app/src/provider.dart';
import 'package:whiskers_flutter_app/src/styles/resources.dart';
import 'package:whiskers_flutter_app/src/viewmodel/account_screen/account_viewmodel.dart';
import 'package:whiskers_flutter_app/src/widgets/common_widgets/back_button.dart';
import 'package:whiskers_flutter_app/src/widgets/common_widgets/generic_dog_paw_widget.dart';
import 'package:whiskers_flutter_app/src/widgets/report/feedback_dialog.dart';
// Removed FeedbackDialog import
import '../common_utility/auth_helper.dart';
import '../common_utility/common_utility.dart'
    show
        RoutePaths,
        profileDogPawMidLeftSvg,
        profileDogPawDownLeftSvg,
        profileDogPawMidSvg,
        appbarBg,
        systemUiOverlayStyle;
import '../styles/utils/app_styles.dart';
import '../styles/utils/common_constants.dart';

class AccountScreen extends ConsumerStatefulWidget {
  const AccountScreen({super.key});

  @override
  ConsumerState<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends ConsumerState<AccountScreen> {
  String appVersion = '';
  bool _isProcessingLogout = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(accountViewModelProvider.notifier).init();
      _loadAppVersion();
    });
  }

  Future<void> _loadAppVersion() async {
    try {
      final versionUtil = ref.read(packageVersionUtilProvider);
      // Try to get version if already initialized
      try {
        appVersion = versionUtil.fullVersion;
      } catch (e) {
        // If not initialized, initialize it now
        await versionUtil.init();
        appVersion = versionUtil.fullVersion;
      }
      if (mounted) setState(() {});
    } catch (e) {
      appVersion = 'Unknown';
      if (mounted) setState(() {});
    }
  }

  Future<void> _handleLogout() async {
    if (_isProcessingLogout) return;

    setState(() {
      _isProcessingLogout = true;
    });

    try {
      await AuthHelper.logout(ref);
    } finally {
      if (mounted) {
        setState(() {
          _isProcessingLogout = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final res = ref.read(resourceProvider);
    final accountState = ref.watch(accountViewModelProvider);

    return Scaffold(
      backgroundColor: res.themes.avatarsPlaceholderPureWhite,
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(72),
        child: Container(
          decoration: BoxDecoration(
            image: DecorationImage(
              image: AssetImage(appbarBg),
              fit: BoxFit.fill,
            ),
          ),
          child: AppBar(
            toolbarHeight: 72,
            surfaceTintColor: Colors.transparent,
            backgroundColor: Colors.transparent,
            elevation: 0,
            systemOverlayStyle: systemUiOverlayStyle,
            scrolledUnderElevation: 0,
            centerTitle: true,
            leading: commonBackButton(context),
            title: AppTextStyle().appbarText("Account", context),
          ),
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          image: DecorationImage(
            image: AssetImage(loginBg),
            fit: BoxFit.cover,
          ),
        ),
        height: MediaQuery.of(context).size.height,
        child:
            accountState.isLoading
                ? Center(
                    child: CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(
                        res.themes.lightOrange,
                      ),
                    ),
                  )
                : SingleChildScrollView(
                    padding: EdgeInsets.symmetric(
                      horizontal: res.appPixels.dp024,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(height: res.appPixels.dp036),

                        // User Info Container
                        Container(
                          width: double.infinity,
                          padding: EdgeInsets.all(res.appPixels.dp024),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF3E0).withOpacity(0.3),
                            borderRadius: BorderRadius.circular(
                              res.appPixels.dp018,
                            ),
                            border: Border.all(
                              color: res.themes.grey100.withOpacity(0.5),
                              width: 1,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Text(
                                accountState.userName,
                                style: res.themes.appStyle.interExtraBold34
                                    .copyWith(
                                      color: res.themes.fillsBlackDefault,
                                      fontSize: 20,
                                    ),
                              ),
                              SizedBox(height: res.appPixels.dp009),

                              // User Email
                              Text(
                                accountState.userEmail,
                                style: AppTextStyle().commonTextStyle(
                                  fontSize: 14,
                                  textColor: res.themes.black120,
                                  appFontStyle: AppFontStyle.regular,
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: res.appPixels.dp036),

                        _buildSettingItem(
                          res: res,
                          title: 'Edit Account',
                          onTap: () {
                            ref
                                .read(navigationServiceProvider)
                                .pushNamed(RoutePaths.editAccountScreen);
                          },
                        ),
                        _buildSettingItem(
                          res: res,
                          title: 'Edit Pet',
                          onTap: () {
                            ref
                                .read(navigationServiceProvider)
                                .pushNamed(RoutePaths.editPetScreen);
                          },
                        ),
                        _buildSettingItem(
                          res: res,
                          title: 'Edit my personality',
                          onTap: () {
                            ref
                                .read(navigationServiceProvider)
                                .pushNamed(RoutePaths.editPersonalityScreen);
                          },
                        ),
                        _buildSettingItem(
                          res: res,
                          title: 'Edit pet personality',
                          onTap: () {
                            ref
                                .read(navigationServiceProvider)
                                .pushNamed(RoutePaths.editPetPersonalityScreen);
                          },
                        ),
                        _buildSettingItem(
                          res: res,
                          title: 'Edit background',
                          onTap: () {
                            ref
                                .read(navigationServiceProvider)
                                .pushNamed(RoutePaths.editBackgroundScreen);
                          },
                        ),
                        // _buildSettingItem(
                        //   res: res,
                        //   title: 'Edit voice command',
                        //   onTap: () {
                        //     ref
                        //         .read(navigationServiceProvider)
                        //         .pushNamed(RoutePaths.editVoiceCommandScreen);
                        //   },
                        // ),
                        _buildSettingItem(
                          res: res,
                          title: 'My Plans',
                          onTap: () {
                            ref
                                .read(navigationServiceProvider)
                                .pushNamed(RoutePaths.myPlans);
                          },
                        ),

                        _buildSettingItem(
                          res: res,
                          title: 'FAQ',
                          onTap: () {
                            ref
                                .read(navigationServiceProvider)
                                .pushNamed(RoutePaths.faqScreen);
                          },
                        ),
                        _buildSettingItem(
                          res: res,
                          title: 'Privacy Policy',
                          onTap: () {
                            ref
                                .read(navigationServiceProvider)
                                .pushNamed(
                                  RoutePaths.webViewScreen,
                                  arguments: {
                                    'title': 'Privacy Policy',
                                    'webUrl':
                                        'https://whiskersaipet.com/privacy', // Replace with actual URL
                                  },
                                );
                          },
                        ),
                        _buildSettingItem(
                          res: res,
                          title: 'Terms of Service',
                          onTap: () {
                            ref
                                .read(navigationServiceProvider)
                                .pushNamed(
                                  RoutePaths.webViewScreen,
                                  arguments: {
                                    'title': 'Terms of Service',
                                    'webUrl':
                                        'https://whiskersaipet.com/terms', // Replace with actual URL
                                  },
                                );
                          },
                        ),
                        _buildSettingItem(
                          res: res,
                          title: 'Report Problem',
                          onTap: () {
                            showDialog(
                              context: context,
                              builder: (context) => FeedbackDialog(
                                screeName: 'Setting',
                                asset: 'Setting',
                                assetPath: '',
                                action: 'portrait',
                              ),
                            );
                          },
                        ),
                        _buildSettingItem(
                          res: res,
                          title: 'Change password',
                          onTap: () async {
                            await AuthHelper.handlePasswordChange(ref);
                          },
                        ),
                        _buildSettingItem(
                          res: res,
                          title: 'Delete Account',
                          onTap: () {
                            _showDeleteAccountDialog(res);
                          },
                        ),
                        _buildSettingItem(
                          res: res,
                          title: 'Log out',
                          isProcessing: _isProcessingLogout,
                          onTap: () async {
                            await AuthHelper.logout(ref);
                          },
                        ),
                        SizedBox(height: 50),
                      ],
                    ),
                  ),
        ),
    );
  }

  Widget _buildSettingItem({
    required Resources res,
    bool isProcessing = false,
    required String title,
    required VoidCallback onTap,
  }) {
    return AbsorbPointer(
      absorbing: isProcessing,
      child: Material(
        color: Colors.transparent,
      
        child: GestureDetector(
          onTap: onTap,
      
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: res.appPixels.dp024,
              vertical: res.appPixels.dp018,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: AppTextStyle().commonTextStyle(
                      fontSize: 15,
                      textColor: res.themes.fillsBlackDefault,
                      appFontStyle: AppFontStyle.medium,
                    ),
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: res.themes.greyB7B7,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showDeleteAccountDialog(Resources res) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        insetPadding: EdgeInsets.symmetric(horizontal: res.appPixels.dp018),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(res.appPixels.dp018),
        ),
        child: Container(
          padding: EdgeInsets.all(res.appPixels.dp024),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Title
              Text(
                'Are you sure?',
                style: res.themes.appStyle.interBold14.copyWith(
                  color: res.themes.fillsBlackDefault,
                  fontSize: 20,
                ),
              ),
              SizedBox(height: res.appPixels.dp018),

              // Message
              Text(
                'Deleting your account will permanently remove all your data and cannot be undone.',
                style: AppTextStyle().commonTextStyle(
                  fontSize: 14,
                  textColor: res.themes.black120,
                  appFontStyle: AppFontStyle.regular,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: res.appPixels.dp036),

              // Buttons
              Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 48,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(
                          res.appPixels.dp018,
                        ),
                        border: Border.all(
                          color: res.themes.creamPrimary,
                          width: 1,
                        ),
                      ),
                      child: TextButton(
                        onPressed: () {
                          Navigator.of(context).pop();
                        },
                        style: TextButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              res.appPixels.dp018,
                            ),
                          ),
                        ),
                        child: Text(
                          'Cancel',
                          style: AppTextStyle().commonTextStyle(
                            fontSize: 16,
                            textColor: res.themes.fillsBlackDefault,
                            appFontStyle: AppFontStyle.medium,
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: res.appPixels.dp018),
                  Expanded(
                    child: Container(
                      height: 48,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(
                          res.appPixels.dp018,
                        ),
                        gradient: res.themes.buttonGradient,
                      ),
                      child: TextButton(
                        onPressed: () async {
                          Navigator.of(context).pop();

                          showDialog(
                            context: context,
                            barrierDismissible: false,
                            builder: (context) => Center(
                              child: CircularProgressIndicator(
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  res.themes.lightOrange,
                                ),
                              ),
                            ),
                          );

                          // Call delete account
                          final success = await ref
                              .read(accountViewModelProvider.notifier)
                              .deleteAccount(context);

                          // Close loading indicator
                          if (context.mounted) {
                            Navigator.of(context).pop();
                          }

                          // Show error message if failed
                          if (!success && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: const Text(
                                  'Failed to delete account. Please try again.',
                                ),
                                backgroundColor: Colors.redAccent,
                              ),
                            );
                          }
                        },
                        style: TextButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              res.appPixels.dp018,
                            ),
                          ),
                        ),
                        child: Text(
                          'Delete',
                          style: AppTextStyle().commonTextStyle(
                            fontSize: 16,
                            textColor: res.themes.fillsBlackDefault,
                            appFontStyle: AppFontStyle.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
