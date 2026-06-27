import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:whiskers_flutter_app/src/provider.dart';
import 'package:whiskers_flutter_app/src/styles/resources.dart';
import 'package:flutter/services.dart';
import '../styles/utils/app_styles.dart';
import '../styles/utils/common_constants.dart';
import '../widgets/common_widgets/back_button.dart';

class NoInternetScreen extends ConsumerStatefulWidget {
  const NoInternetScreen({super.key});

  @override
  ConsumerState<NoInternetScreen> createState() => _NoInternetScreenState();
}

class _NoInternetScreenState extends ConsumerState<NoInternetScreen> {
  @override
  Widget build(BuildContext context) {
    final res = ref.read(resourceProvider);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: res.themes.appbarColor,
      ),
      child: Scaffold(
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
              surfaceTintColor: Colors.transparent,
              backgroundColor: Colors.transparent,
              elevation: 0,
              scrolledUnderElevation: 0,
              toolbarHeight: 72,
              centerTitle: true,

              title: Text(
                'No Internet',
                style: AppTextStyle().commonTextStyle(
                  fontSize: 20,
                  appFontStyle: AppFontStyle.bold,
                  textColor: res.themes.blackPure,
                ),
              ),
            ),
          ),
        ),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.only(
                top: res.appPixels.dp036,
                left: res.appPixels.dp036,
                right: res.appPixels.dp036,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Decorative paw elements
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      // Background gradient circle
                      Container(
                        width: res.appPixels.dp144,
                        height: res.appPixels.dp144,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              res.themes.lightOrange.withOpacity(0.2),
                              res.themes.darkOrange.withOpacity(0.1),
                            ],
                          ),
                        ),
                      ),
                      // Icon
                      Container(
                        width: res.appPixels.dp072,
                        height: res.appPixels.dp072,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: res.themes.lightOrange.withOpacity(0.3),
                        ),
                        child: Icon(
                          Icons.wifi_off_rounded,
                          size: res.appPixels.dp027,
                          color: res.themes.darkOrange,
                        ),
                      ),
                    ],
                  ),

                  SizedBox(height: res.appPixels.dp036),

                  // Title
                  Text(
                    'No Internet Connection',
                    textAlign: TextAlign.center,
                    style: res.themes.appStyle.interExtraBold34.copyWith(
                      color: res.themes.fillsBlackDefault,
                      fontSize: 28,
                    ),
                  ),

                  SizedBox(height: res.appPixels.dp018),

                  // Description
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: res.appPixels.dp018,
                    ),
                    child: Text(
                      'It looks like you\'re not connected to the internet. Please check your connection and try again.',
                      textAlign: TextAlign.center,
                      style: AppTextStyle().commonTextStyle(
                        fontSize: 16,
                        textColor: res.themes.black120,
                        appFontStyle: AppFontStyle.regular,
                        height: 1.5,
                      ),
                    ),
                  ),

                  SizedBox(height: res.appPixels.dp036),
                  CircularProgressIndicator(
                    strokeWidth: 3,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      res.themes.darkOrange,
                    ),
                  ),
                  SizedBox(height: res.appPixels.dp054),

                  // Tips
                  Container(
                    margin: EdgeInsets.only(top: res.appPixels.dp036),
                    padding: EdgeInsets.all(res.appPixels.dp024),
                    decoration: BoxDecoration(
                      color: res.themes.paleGrey,
                      borderRadius: BorderRadius.circular(res.appPixels.dp018),
                      border: Border.all(
                        color: res.themes.grey100.withOpacity(0.5),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.lightbulb_outline_rounded,
                              color: res.themes.darkOrange,
                              size: 20,
                            ),
                            SizedBox(width: res.appPixels.dp012),
                            Text(
                              'Tips',
                              style: res.themes.appStyle.interBold14.copyWith(
                                color: res.themes.fillsBlackDefault,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: res.appPixels.dp012),
                        _buildTipItem(
                          res: res,
                          icon: Icons.wifi_find_rounded,
                          text: 'Check your Wi-Fi or mobile data',
                        ),
                        SizedBox(height: res.appPixels.dp009),
                        _buildTipItem(
                          res: res,
                          icon: Icons.signal_wifi_bad_rounded,
                          text: 'Move to an area with better signal',
                        ),
                        SizedBox(height: res.appPixels.dp009),
                        _buildTipItem(
                          res: res,
                          icon: Icons.airplanemode_active_rounded,
                          text: 'Turn off airplane mode',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTipItem({
    required Resources res,
    required IconData icon,
    required String text,
  }) {
    return Row(
      children: [
        Icon(icon, size: 16, color: res.themes.greyB7B7),
        SizedBox(width: res.appPixels.dp012),
        Expanded(
          child: Text(
            text,
            style: AppTextStyle().commonTextStyle(
              fontSize: 14,
              textColor: res.themes.greyB7B7,
              appFontStyle: AppFontStyle.regular,
            ),
          ),
        ),
      ],
    );
  }
}
