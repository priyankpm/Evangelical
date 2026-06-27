import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// app level variable to store token in in-memory
String apiToken = '';
bool downloadingBackup = false;
bool isAppLaunchedFromSilentNotif = false;
bool showRepeatedLogs = false;
bool remoteConfigSynced = false;
double deviceWidth = 360;
bool setupCompleted = false;
const String appName = 'Whiskers';
const String whiskerSplashLogo = 'assets/splash/splash_screen.svg';
const String dogPngLogo = 'assets/splash/dog_splash.png';
const String bottomPaw = 'assets/splash/bottom_paw.svg';
const String dogPaw = 'assets/create_account/dog_paw.svg';
const String createAccountBottomPaw = 'assets/create_account/bottom_paw.svg';
const String appleLogoSvg = 'assets/create_account/apple.svg';
const String facebookLogoSvg = 'assets/create_account/facebook.svg';
const String googleLogoSvg = 'assets/create_account/google.svg';
const String profileSvg = 'assets/profile/profile.svg';
const String profileDogPawMidLeftSvg =
    'assets/profile/profile_dog_paw_mid_left.svg';
const String profileDogPawMidSvg = 'assets/profile/profile_dog_paw_mid.svg';
const String profileDogPawDownLeftSvg =
    'assets/profile/profile_dog_paw_down_left.svg';
const String profileDogPawBottomRightSvg =
    'assets/profile/profile_dog_paw_bottom_right.svg';
const String clearCachetSvg = 'assets/profile/clearCache.svg';
const String clearHistorySvg = 'assets/profile/clear_history.svg';
const String displaySvg = 'assets/profile/display.svg';
const String locationSvg = 'assets/profile/location.svg';
const String logoutSvg = 'assets/profile/logout.svg';
const String subsSvg = 'assets/profile/subs.svg';
const String languageSvg = 'assets/profile/language.svg';
const String downloadSvg = 'assets/profile/download.svg';
const String favouriteSvg = 'assets/profile/favourite.svg';
const String homeDogPawRight = 'assets/home_screen/home_dog_paw_right.svg';
const String homeDogPawLeft = 'assets/home_screen/home_left_dog_paw.svg';
const String microphoneSvg = 'assets/home_screen/microphone.svg';
const String pawSvg = 'assets/home_screen/paw.svg';
const String dogImage = 'assets/home_screen/dog.png';
const String catImage = 'assets/home_screen/cat.png';
const String settingsSvg = 'assets/home_screen/settings.svg';
const String speakerSvg = 'assets/home_screen/speaker.svg';
const String speakerMuteSvg = 'assets/home_screen/speaker_mute.svg';
// const String backgroundSvg = 'assets/home_screen/background.svg';
const String leftArrowSvg = 'assets/home_screen/left_arrow.svg';
const String rightArrowSvg = 'assets/home_screen/right_arrow.svg';
const String birthdayImage = 'assets/home_screen/bd_bg.png';
const String neutralToHappy = 'assets/video/emotion/neutral_to_happy.mp4';
const String neutralToNeutral = 'assets/video/emotion/neutral_to_neutral.mp4';
const String happyToHappy = 'assets/video/emotion/happy_to_happy.mp4';
const String backgroundVideoImage = 'assets/video/emotion/background.png';
const String chattingVideoSvg = 'assets/video/bottom_bar/chatting.svg';
const String cloudVideoSvg = 'assets/video/bottom_bar/cloud.svg';
const String mealVideoSvg = 'assets/video/bottom_bar/meal.svg';
const String memoryWallVideoSvg = 'assets/video/bottom_bar/memory_wall.svg';
const String pawVideoSvg = 'assets/video/bottom_bar/paw.svg';
const String tableJpgPhoto = 'assets/video/food/tableJpg.jpg';
const String foodBowlJpgPhoto = 'assets/video/food/foodBowl.png';
const String foodBowlJpgPhoto2 = 'assets/video/food/foodBowl2.png';
const String foodBowlJpgPhoto3 = 'assets/video/food/foodBowl3.png';
const String waterBowl = 'assets/video/food/waterBowl.png';
const String catTreat1 = 'assets/video/food/catTreat1.png';
const String dogTreat1 = 'assets/video/food/dogTreat1.png';
const String catAnimalPng = 'assets/video/animal/cat.png';
const String sheepAnimalPng = 'assets/video/animal/sheep.png';
const String sheepAnimalBorderPng = 'assets/video/animal/sheep_broder.png';
const String blackFrameSvg = 'assets/memory/blackFrame.png';
const String goldenPhotoFrame = 'assets/memory/goldenPhotoFrame.png';
const String smallGoldenFrame = 'assets/memory/smallGoldenFrame.png';
const String audioPng = 'assets/video/audio/audio.png';
const String cat1IMG = 'assets/video/cat1.png';
const String sleepCatImg = 'assets/video/sleep_cat.png';
// const String memoryWallBg = 'assets/backgrounds/memory_wall_bg.png';
// const String chatScreenBg = 'assets/backgrounds/chat_bg.png';
// const String scheduleBg = 'assets/backgrounds/schedule_screen_bg.png';
// const String reportBg = 'assets/backgrounds/report_issue_bg.png';
// const String loginBg = 'assets/backgrounds/login_bg.png';
const String loginBg = 'assets/backgrounds/new_white_bg.png';
// const String petSelectionBg = 'assets/backgrounds/pet_selection_bg.png';
const String cameraIcon = 'assets/memory/camara.svg';
const String shareIcon = 'assets/memory/share.svg';
const String deleteIcon = 'assets/memory/delete.svg';
// const String pawImage = 'assets/splash/paw.png';
const String pawImage = 'assets/splash/paw.png';
// const String catWalkImage = 'assets/splash/cat_walk.png';
const String walkImage = 'assets/splash/walk.png';
const String logoImage = 'assets/splash/logo.png';
// const String splashBg = 'assets/splash/splash_bg.png';
const String splashBg = 'assets/splash/splash_bg_1.png';
const String neutralGif = 'assets/pet/neutral-to-neutral.gif';
const String catSImage = 'assets/samples/cool_cate.png';
const String catPet = 'assets/pet/cat-pet.png';
const String bedRoom = 'assets/samples/bedroom.png';
const String kitchenImage = 'assets/samples/kitchen.png';
const String livingRoomImage = 'assets/samples/living.png';
const String appbarBg = 'assets/backgrounds/appbar_bg.png';

const String backImageSvgPath = "assets/Icons/back.svg";
const String facebookIcon = "assets/Icons/fb-logo.png";
const String googleIcon = "assets/Icons/google-logo.png";
const String appleIcon = "assets/Icons/apple-logo.png";
const String walkDog = "assets/splash/walking dog.png";

const String appVersionString = 'App Version';
const String createAccountString = 'Create account';
const String fullNameString = 'First Name';
const String chatString = 'Chat';
const String emailOrPhoneString = 'Email or Phone';
const String passwordString = 'Password';
const String iAgreeToString = 'I agree to the ';
const String termsConditionString = 'Terms & Conditions';
const String userFullName = 'userFullName';
const String email = 'email';
const String andString = ' and ';
const String privacyPolicyString = 'Privacy Policy';
const String signUpString = 'Sign up';
const String alreadyHaveAnAccountString = 'Already have an account? ';
const String createAccountInstead = 'Create Account Instead';
const String joinNowString = 'Login';
const String signUpWithString = 'Or sign up with';
const String myProfileString = 'My Profile';
const String editProfileString = 'Edit Profile';
const String favouritesString = 'Favourites';
const String languagesString = 'Languages';
const String downloadsString = 'Downloads';
const String locationString = 'Location';
const String subscribtionString = 'Subscribtion';
const String displayString = 'Display';
const String clearCacheString = 'Clear Cache';
const String clearHistoryString = 'Clear History';
const String logOutString = 'Log Out';
const String cancelString = 'Cancel';
const String logoutWordString = 'Logout';
const String eatString = 'Eat';
const String sleepString = 'Sleep';
const String memoryWallString = 'Memory Wall';
const String loggingOutMayRequire =
    'Logging out may require you to sign back in';
const String areYouSureString = 'Are you sure?';
const String livingRoomString = 'Living Room';
const int splashDuration = 2;
const String addADescription = 'Add a description';
const String titleString = 'Title';
const String crossIconSvg = "assets/memory/crossIcon.svg";
const String brownPet = "assets/pet/brown_cat.png";
const String dalmatianPet = "assets/pet/dalmatian.png";
const String goldenRetrieverPet = "assets/pet/golden_retriever.png";
const String orangePet = "assets/pet/orange_cat.png";

/// Resets global variables to their initial values.

const String cloudSvgPath =
    "M50.733 7.43566C37.5275 1.03013 28.6365 3.70651 18.5623 7.43566C-5.88948 16.487 -0.784902 36.456 3.9394 42.6746C8.66371 48.8932 22.7867 52.6935 27.3361 48.8932C50.733 57.1323 67.0881 55.9873 80.9539 48.8932C93.8774 58.8497 124.173 57.8757 130.672 48.8932C140.066 53.6975 150.495 55.8028 154.069 48.8932C172.398 57.7047 195.492 54.2699 206.712 48.8932C229.671 52.5525 234.008 42.6746 238.883 42.6746C253.506 42.6746 253.047 13.5165 232.442 11.3348C225.334 5.50196 205.412 1.21698 199.888 7.43566C164.084 -4.12197 154.069 -0.687505 135.547 7.43566C119.743 -1.25975 112.353 3.32002 101.426 7.43566C73.5545 -5.83952 59.698 7.43566 50.733 7.43566Z";
// const String cloudSvgPath = "M26.6258 24.1407C39.4542 11.9532 65.1216 9.79428 73.6654 24.1407C76.6103 24.1407 80.0581 18.83 87.824 16.1366C114.627 6.841 166.584 -7.06351 197.679 24.1407C224.762 -11.9664 258.446 -3.87404 291.758 24.1407C307.675 6.91662 328.965 15.5454 339.359 41.4722C405.421 45.3587 365.306 168.714 348.461 181.425C374.809 287.257 280.581 350 280.581 350C369.581 280 337.344 200.162 311.987 200.162C295.581 224.061 250.754 224.899 224.762 208.417C206.507 237.849 125.632 224.18 117.854 208.417C116.636 209.092 115.442 209.762 114.264 210.423C94.2123 221.676 79.1984 230.101 39.4548 208.417C26.6258 201.418 16.4076 186.051 8.20232 167.347C-0.00294304 148.642 -11.3247 60.1949 26.6258 24.1407Z";
/// No input arguments.
/// No return value.
void resetGlobalVariables() {
  apiToken = '';
  downloadingBackup = false;
  isAppLaunchedFromSilentNotif = false;
}

const int checkTimeout = 4;
const int checkInterval = 4;

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String formatDate(DateTime dt) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final messageDay = DateTime(dt.year, dt.month, dt.day);

  if (messageDay == today) return 'Today';
  if (messageDay == today.subtract(const Duration(days: 1))) {
    return 'Yesterday';
  }
  return "${dt.day}/${dt.month}/${dt.year}";
}

String? validateEmail(String? value) {
  if (value == null || value.trim().isEmpty) {
    return 'Email is required';
  }
  final emailRegex = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );
  if (!emailRegex.hasMatch(value.trim())) {
    return 'Please enter a valid email';
  }
  return null;
}

String? validatePassword(String? value) {
  if (value == null || value.isEmpty) {
    return 'Password is required';
  }
  if (value.length < 6) {
    return 'Password must be at least 6 characters';
  }
  return null;
}

String? validateName(String? value) {
  if (value == null || value.trim().isEmpty) {
    return 'Please enter your first name';
  }
  if (value.trim().length < 2) {
    return 'Name must be at least 2 characters';
  }
  return null;
}

String? validateGender(String? value) {
  if (value == null || value.trim().isEmpty) {
    return 'Please select your gender';
  }
  return null;
}

String? validateAge(String? date) {
  if (date == null || date.isEmpty) {
    return 'Please select your date of birth';
  }

  final dateOfBirth = DateFormat("dd/MM/yyyy").parse(date);
  print("dateOfBirthdateOfBirth$dateOfBirth");

  final today = DateTime.now();
  int age = today.year - dateOfBirth.year;
  if (today.month < dateOfBirth.month ||
      (today.month == dateOfBirth.month && today.day < dateOfBirth.day)) {
    age--;
  }
  if (age < 13) {
    return 'You must be at least 13 years old to sign up';
  }
  return null;
}

SystemUiOverlayStyle systemUiOverlayStyle = SystemUiOverlayStyle(
  statusBarIconBrightness: Brightness.dark,
  statusBarBrightness: Brightness.light,
);