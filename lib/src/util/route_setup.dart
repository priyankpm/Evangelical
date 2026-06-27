import 'package:flutter/cupertino.dart';
import 'package:showcaseview/showcaseview.dart';
import 'package:whiskers_flutter_app/src/view/PetGenderScreen.dart';
import 'package:whiskers_flutter_app/src/view/describe_yourself_screen.dart';
import 'package:whiskers_flutter_app/src/view/forgot_password_screen.dart';
// import 'package:whiskers_flutter_app/src/view/human_audio_screen.dart';
import 'package:whiskers_flutter_app/src/view/set_new_password_screen.dart';
import 'package:whiskers_flutter_app/src/view/no_internet_screen.dart';
import 'package:whiskers_flutter_app/src/view/account_screen.dart';
import 'package:whiskers_flutter_app/src/widgets/account_screen/edit_account_screen.dart';
import 'package:whiskers_flutter_app/src/widgets/account_screen/edit_background_screen.dart';
import 'package:whiskers_flutter_app/src/widgets/account_screen/edit_personality_screen.dart';
import 'package:whiskers_flutter_app/src/widgets/account_screen/edit_pet_personality_screen.dart';
import 'package:whiskers_flutter_app/src/widgets/account_screen/edit_pet_screen.dart';
import 'package:whiskers_flutter_app/src/widgets/account_screen/faq_screen.dart';
import 'package:whiskers_flutter_app/src/view/webview_screen.dart';
// import 'package:whiskers_flutter_app/src/widgets/account_screen/edit_voice_command_screen.dart';
import 'package:whiskers_flutter_app/src/widgets/account_screen/my_plans.dart';
import 'package:whiskers_flutter_app/src/widgets/common_widgets/count_sheep_screen.dart';
import 'package:whiskers_flutter_app/src/widgets/common_widgets/log_menu_screen.dart';
import 'package:whiskers_flutter_app/src/widgets/data_sync/loading_screen.dart';
import 'package:whiskers_flutter_app/src/widgets/report/feedback_dialog.dart';
import 'package:whiskers_flutter_app/src/widgets/home_screen/home_screen.dart';
import 'package:whiskers_flutter_app/src/widgets/profile_screen/profile_screen.dart';
import 'package:whiskers_flutter_app/src/widgets/registration/create_account.dart';
import 'package:whiskers_flutter_app/src/widgets/splash_screen/splash_screen.dart';
import 'package:whiskers_flutter_app/src/widgets/video_screen/activity_screens/upload_image_screen.dart';
import 'package:whiskers_flutter_app/src/widgets/video_screen/video_screen.dart';
import 'package:whiskers_flutter_app/src/view/daily_routine_screen.dart';
import 'package:whiskers_flutter_app/src/view/pet_preference_screen.dart';

import '../common_utility/common_utility.dart';
import '../models/memory_frame_model.dart';
import 'package:whiskers_flutter_app/src/view/upload_audio_screen.dart';
// import '../view/LearningVoiceScreen.dart';
import '../view/PetBirthdayScreen.dart';
import '../view/PetNameScreen.dart';
import '../view/PortraitConfirmScreen.dart';
import '../view/schedule_screen.dart';
import '../view/UploadHouseScreen.dart';
import '../view/UploadPetScreen.dart';
import '../view/birthday_screen.dart';
import '../view/login_page.dart';
import '../view/onboarding_pet_personality_screen.dart';
import '../view/pet_type_screen.dart';
import '../view/questions_screen.dart';
import '../view/report_issue_screen.dart';
import '../widgets/video_screen/activity_screens/memory_edit_screen.dart';

mixin RouteSetup {
  Future<Map<String, WidgetBuilder>> setupAppStartNavigationRoutes() async {
    return <String, WidgetBuilder>{
      // RoutePaths.uploadAudioScreen: (BuildContext context) =>
      //     UploadAudioScreen(),
      RoutePaths.describeYourSelfScreen: (BuildContext context) {
        final args =
            (ModalRoute.of(context)?.settings.arguments ?? true) as bool?;
        return DescribeYourselfScreen(isBackButtonVisible: args ?? true);
      },
      RoutePaths.onboardingPetPersonalityScreen: (BuildContext context) {
        final args =
            (ModalRoute.of(context)?.settings.arguments ?? true) as bool?;
        return OnboardingPetPersonalityScreen(isBackButtonVisible: args ?? true);
      },
//       RoutePaths.humanAudioScreen: (BuildContext context) => HumanAudioScreen(),
      RoutePaths.dailyRoutineScreen: (BuildContext context) =>
          DailyRoutineScreen(),
      RoutePaths.petPreferenceScreen: (BuildContext context) =>
          PetPreferenceScreen(),
      RoutePaths.splashScreen: (BuildContext context) => SplashScreen(),
      RoutePaths.createAccount: (BuildContext context) => CreateAccount(),
      RoutePaths.profileScreen: (BuildContext context) => ProfileScreen(),
      RoutePaths.loginScreen: (BuildContext context) => LoginScreen(),
      RoutePaths.logoutMenuScreen: (BuildContext context) => LogMenuScreen(),
      RoutePaths.homeScreen: (BuildContext context) => HomeScreen(),
      RoutePaths.videoScreen: (BuildContext context) =>
          ShowCaseWidget(builder: (context) => const VideoScreen()),
      RoutePaths.countSheepScreen: (BuildContext context) => CountSheepScreen(),
      RoutePaths.memoryEditScreen: (BuildContext context) {
        final MemoryFrameModel memory =
            ModalRoute.of(context)!.settings.arguments as MemoryFrameModel;
        return MemoryEditScreen(memoryFrameModel: memory);
      },
      RoutePaths.questionsScreen: (BuildContext context) => QuestionsScreen(),
      RoutePaths.uploadHouseImagesScreen: (context) {
        final args =
            (ModalRoute.of(context)?.settings.arguments ?? true) as bool?;
        return UploadHouseScreen(isBackButtonVisible: args ?? true);
      },
      RoutePaths.petImageUploadScreen: (context) {
        final args =
            (ModalRoute.of(context)?.settings.arguments ?? true) as bool?;
        return UploadPetScreen(isBackButtonVisible: args ?? true);
      },
      RoutePaths.reportIssueScreen: (context) => const ReportIssueScreen(),
      RoutePaths.birthdayScreen: (context) => const BirthdayScreen(),
      RoutePaths.selectPetScreen: (context) {
        final args =
            (ModalRoute.of(context)?.settings.arguments ?? true) as bool?;
        return PetTypeScreen(isBackButtonVisible: args ?? true);
      },
      RoutePaths.petNameScreen: (context) {
        final args =
            (ModalRoute.of(context)?.settings.arguments ?? true) as bool?;
        return PetNameScreen(isBackButtonVisible: args ?? true);
      },
      RoutePaths.portraitConfirmScreen: (context) {
        final args =
            (ModalRoute.of(context)?.settings.arguments ?? true) as bool?;
        return PortraitConfirmScreen(isBackButtonVisible: args ?? true);
      },
      RoutePaths.petBirthdayScreen: (context) {
        final args =
            (ModalRoute.of(context)?.settings.arguments ?? true) as bool?;
        return PetBirthdayScreen(isBackButtonVisible: args ?? true);
      },
      RoutePaths.scheduleScreen: (context) => const ScheduleScreen(),
      RoutePaths.petGenderScreen: (context) {
        final args =
            (ModalRoute.of(context)?.settings.arguments ?? true) as bool?;
        return PetGenderScreen(isBackButtonVisible: args ?? true);
      },
//       RoutePaths.learningVoiceScreen: (context) {
//         final args =
//             (ModalRoute.of(context)?.settings.arguments ?? true) as bool?;
//         return LearningVoiceScreen(isBackButtonVisible: args ?? true);
//       },
//       RoutePaths.editVoiceCommandScreen: (context) =>
//           const EditVoiceCommandScreen(),
      RoutePaths.myPlans: (context) =>
          const MyPlans(),
      RoutePaths.uploadImageScreen: (context) =>
          ShowCaseWidget(builder: (context) => const UploadImageScreen()),
      RoutePaths.loadingScreen: (context) => const LoadingScreen(),
      // RoutePaths.rewardMemoryScreen: (context) => const RewardMemoryScreen(),
      RoutePaths.forgotPasswordScreen: (context) {
        final args =
            (ModalRoute.of(context)?.settings.arguments as bool?) ?? false;
        return ForgotPasswordScreen(isResetMode: args);
      },
      RoutePaths.setNewPasswordScreen: (context) =>
          const SetNewPasswordScreen(),
      RoutePaths.noInternetScreen: (context) => const NoInternetScreen(),
      RoutePaths.accountScreen: (context) => const AccountScreen(),
      RoutePaths.faqScreen: (context) => const FaqScreen(),
      RoutePaths.editPersonalityScreen: (context) =>
          const EditPersonalityScreen(),
      RoutePaths.editBackgroundScreen: (context) =>
          const EditBackgroundScreen(),
      RoutePaths.editPetPersonalityScreen: (context) =>
          const EditPetPersonalityScreen(),
      RoutePaths.editPetScreen: (context) => const EditPetScreen(),
      RoutePaths.editAccountScreen: (context) => const EditAccountScreen(),
      RoutePaths.webViewScreen: (context) => const WebViewScreen(),
      RoutePaths.feedBackScreen: (context) {
        final args =
            ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;
        return FeedbackDialog(
          screeName: args['screeName'] ?? '',
          asset: args['asset'] ?? '',
          assetPath: args['assetPath'] ?? '',
          isFullScreen: true,
          action: args['action'] ?? '',
          isFromOn: args['isFromOn'] ?? '',
        );
      },
    };
  }
}
