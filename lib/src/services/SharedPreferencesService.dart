// services/shared_preferences_service.dart
import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';

class SharedPreferencesService {
  static const String _accessTokenKey = 'access_token';
  static const String _refreshTokenKey = 'refresh_token';
  static const String _userDataKey = 'user_data';
  static const String _isLoggedInKey = 'is_logged_in';
  static const String _userEmailKey = 'user_email';
  static const String _userIdKey = 'user_id';
  static const String _backgroundImagesKey = 'background_images';
  static const String _petImagesKey = 'pet_images';
  static const String _isOnboardingCompletedKey = 'is_onboarding_completed';
  static const String _petImageGenId = 'pet_image_gen_id';
  // Essential pet data keys
  static const String _petIdKey = 'pet_id';
  static const String _petNameKey = 'pet_name';
  static const String _petBirthdayKey = 'pet_birthday';
  static const String _petTypeKey = 'pet_type'; // 'cat' or 'dog'
  static const String _petGenderKey = 'pet_gender'; // 'Male' or 'Female'
  static const String _lastOpenFlow = 'last_open_flow';
  static const String _recognizedText = 'recognized_text';
  static const String _sleepTime = 'sleep_time';
  static const String _onboardingState = 'onboarding_state';
  static const String _onboardingData = 'onboarding_data';
  static const String _name = 'name';
  static const String _isPresetPetType = 'is_preset_pet_type';

  // ============ AUTHENTICATION METHODS ============
  Future<void> setAccessToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_accessTokenKey, token);
  }

  Future<String?> getAccessToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_accessTokenKey);
  }

  Future<void> setRefreshToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_refreshTokenKey, token);
  }

  Future<String?> getRefreshToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_refreshTokenKey);
  }

  Future<void> setUserData(String userData) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userDataKey, userData);
  }

  Future<void> setPetImageGenId(String userData) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_petImageGenId, userData);
  }

  Future<String?> getPetImageGenId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_petImageGenId);
  }

  Future<void> setLoggedIn(bool isLoggedIn) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_isLoggedInKey, isLoggedIn);
  }

  Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_isLoggedInKey) ?? false;
  }

  Future<void> setUserEmail(String email) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userEmailKey, email);
  }

  Future<String?> getUserEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userEmailKey);
  }
  Future<void> setName(String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_name, name);
  }

  Future<String?> getName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_name);
  }

  Future<void> setUserId(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userIdKey, userId);
  }

  Future<String?> getUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userIdKey);
  }

  Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_accessTokenKey);
    await prefs.remove(_refreshTokenKey);
    await prefs.remove(_userDataKey);
    await prefs.remove(_isLoggedInKey);
    await prefs.remove(_userEmailKey);
    await prefs.remove(_userIdKey);
    await prefs.remove(_name);
    // Clear user profile helpers that live outside the auth bundle.
    await prefs.remove('user_name');
    await prefs.remove('user_birthday');
    await prefs.remove(_lastOpenFlow);
    await prefs.remove(_recognizedText);
    await prefs.remove('pet_portrait_url');
    await prefs.remove('pet_portrait_key');
    await prefs.remove('pet_image_id');
    await prefs.remove(_petImageGenId);
    // Clear asset caches.
    await prefs.remove(_backgroundImagesKey);
    await prefs.remove(_petImagesKey);
    await prefs.remove(_sleepTime);
    await prefs.remove(_onboardingState);
    await prefs.remove(_onboardingData);
    await clearPetData(); // Clear pet data too
    // Note: prefs.clear is intentionally avoided to preserve unrelated app settings.
  }

  Future<void> setOnboardingCompleted(bool completed) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_isOnboardingCompletedKey, completed);
    print('✅ Onboarding status saved: $completed');
  }

  Future<bool> isOnboardingCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_isOnboardingCompletedKey) ?? false;
  }

  // ============ ESSENTIAL PET DATA METHODS ============

  // Save essential pet data (ID, Name, Birthday, Type, Gender)
  Future<void> savePetData(Map<String, dynamic> petData) async {
    final prefs = await SharedPreferences.getInstance();
    final data = petData['data'] ?? petData;

    // Save all essential fields
    if (data['PetID'] != null) {
      await prefs.setString(_petIdKey, data['PetID'].toString());
    }
    if (data['Name'] != null) {
      await prefs.setString(_petNameKey, data['Name'].toString());
    }
    if (data['Birthday'] != null) {
      await prefs.setString(_petBirthdayKey, data['Birthday'].toString());
    }
    if (data['Type'] != null) {
      await prefs.setString(_petTypeKey, data['Type'].toString());
    }
    if (data['Gender'] != null) {
      await prefs.setString(_petGenderKey, data['Gender'].toString());
    }

    print('✅ Essential pet data saved to SharedPreferences:');
    print('   🆔 Pet ID: ${data['PetID']}');
    print('   📛 Name: ${data['Name']}');
    print('   🎂 Birthday: ${data['Birthday']}');
    print('   🐾 Type: ${data['Type']}');
    print('   ⚧️ Gender: ${data['Gender']}');
  }

  // Get pet ID
  Future<String?> getPetId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_petIdKey);
  }

  // Get pet name
  Future<String?> getPetName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_petNameKey);
  }

  // Get pet birthday
  Future<String?> getPetBirthday() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_petBirthdayKey);
  }

  // Get pet type (cat/dog)
  Future<String?> getPetType() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_petTypeKey);
  }

  // Get pet gender
  Future<String?> getPetGender() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_petGenderKey);
  }

  // Set pet name (individual)
  Future<void> setPetName(String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_petNameKey, name);
  }

  // Set pet birthday (individual)
  Future<void> setPetBirthday(String birthday) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_petBirthdayKey, birthday);
  }

  // Set pet ID (individual)
  Future<void> setPetId(String petId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_petIdKey, petId);
  }

  // Set pet type (cat/dog)
  Future<void> setPetType(String petType) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_petTypeKey, petType.toLowerCase());
    print('✅ Pet type saved: $petType');
  }

  // Set pet gender
  Future<void> setPetGender(String gender) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_petGenderKey, gender);
    print('✅ Pet gender saved: $gender');
  }

  // Check if pet data exists
  Future<bool> hasPetData() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_petIdKey) != null &&
        prefs.getString(_petNameKey) != null;
  }

  // Check if pet type is set
  Future<bool> isPetTypeSet() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_petTypeKey) != null;
  }

  // Check if pet gender is set
  Future<bool> isPetGenderSet() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_petGenderKey) != null;
  }

  // Clear only pet data
  Future<void> clearPetData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_petIdKey);
    await prefs.remove(_petNameKey);
    await prefs.remove(_petBirthdayKey);
    await prefs.remove(_petTypeKey);
    await prefs.remove(_petGenderKey);
    print('🗑️ Pet data cleared from SharedPreferences');
  }

  // Print stored pet data for debugging
  Future<void> printStoredPetData() async {
    final prefs = await SharedPreferences.getInstance();
    print('📋 Stored Pet Data in SharedPreferences:');
    print('   🆔 Pet ID: ${prefs.getString(_petIdKey)}');
    print('   📛 Name: ${prefs.getString(_petNameKey)}');
    print('   🎂 Birthday: ${prefs.getString(_petBirthdayKey)}');
    print('   🐾 Type: ${prefs.getString(_petTypeKey)}');
    print('   ⚧️ Gender: ${prefs.getString(_petGenderKey)}');
  }

  // ============ BACKGROUND IMAGES ============
  Future<void> storeBackgroundImages(List<File?> images) async {
    final prefs = await SharedPreferences.getInstance();

    // Store paths for uploaded images, and null for default images
    final List<String?> imagePaths = images
        .map((image) => image?.path)
        .toList();

    // Convert to List<String> with placeholders for null values
    final List<String> storedPaths = imagePaths
        .map((path) => path ?? 'DEFAULT')
        .toList();

    await prefs.setStringList(_backgroundImagesKey, storedPaths);
  }

  Future<List<File?>?> getBackgroundImages() async {
    final prefs = await SharedPreferences.getInstance();
    final storedPaths = prefs.getStringList(_backgroundImagesKey);
    if (storedPaths == null) return null;

    // Convert back to List<File?> where 'DEFAULT' becomes null
    return storedPaths.map((path) {
      return path == 'DEFAULT' ? null : File(path);
    }).toList();
  }

  Future<void> clearBackgroundImages() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_backgroundImagesKey);
  }

  // ============ USER DATA ============
  Future<void> setUserBirthday(String birthday) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_birthday', birthday);
  }

  Future<String?> getUserBirthday() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('user_birthday');
  }

  Future<void> setUserName(String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_name', name);
  }

  Future<String?> getUserName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('user_name');
  }

  // ============ PET IMAGES ============
  Future<void> storePetImages(List<File> images) async {
    final prefs = await SharedPreferences.getInstance();
    final imagePaths = images.map((image) => image.path).toList();
    await prefs.setStringList(_petImagesKey, imagePaths);
  }

  Future<List<File>?> getPetImages() async {
    final prefs = await SharedPreferences.getInstance();
    final imagePaths = prefs.getStringList(_petImagesKey);
    if (imagePaths == null) return null;

    return imagePaths.map((path) => File(path)).toList();
  }

  Future<void> clearPetImages() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_petImagesKey);
  }

  Future<void> storePetPortraitUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('pet_portrait_url', url);
  }

  Future<String?> getPetPortraitUrl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('pet_portrait_url');
  }

  Future<void> storePetPortraitKey(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('pet_portrait_key', key);
  }

  Future<String?> getPetPortraitKey() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('pet_portrait_key');
  }

  Future<void> storePetImageId(String imageId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('pet_image_id', imageId);
  }

  Future<String?> getPetImageId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('pet_image_id');
  }

  Future<void> setLastOpenFlow(String flow) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastOpenFlow, flow);
  }

  Future<String?> getLastOpenFlow() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_lastOpenFlow);
  }

  Future<void> setLearningScreenText(String text) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_recognizedText, text);
  }

  Future<String?> getLearningScreenText() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_recognizedText);
  }

  Future<void> setSleepTime(String text) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sleepTime, text);
  }

  Future<String?> getSleepTime() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_sleepTime);
  }

  Future<void> setOnboardingState(String text) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_onboardingState, text);
  }

  Future<String?> getOnboardingState() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_onboardingState);
  }

  Future<void> setOnboardingData(String text) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_onboardingData, text);
  }

  Future<String?> getOnboardingData() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_onboardingData);
  }

  Future<void> clearStage() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_onboardingState);
  }

  Future<void> setIsPresetPetType(bool isPreset) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_isPresetPetType, isPreset);
    print('✅ Preset pet type status saved: $isPreset');
  }

  Future<bool> getIsPresetPetType() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_isPresetPetType) ?? false;
  }
}
