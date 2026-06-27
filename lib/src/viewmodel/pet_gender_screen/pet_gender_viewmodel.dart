// viewmodels/pet_gender_viewmodel.dart
import 'dart:convert';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../common_utility/common_utility.dart';
import '../../models/pet_gender_model.dart';
import '../../provider.dart';
import '../../services/PetService.dart';

class PetGenderViewModel extends StateNotifier<PetGenderModel> {
  PetGenderViewModel(this.ref) : super(PetGenderModel());

  final Ref ref;
  bool _isDisposed = false;

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }

  /// Loads saved gender data from SharedPreferences and updates state
  Future<void> loadSavedData() async {
    if (_isDisposed) return;
    try {
      final sharedPreferencesService = ref.read(sharedPreferencesServiceProvider);
      final data = await sharedPreferencesService.getOnboardingData();
      String? savedGender;
      if (data != null) {
        final decodedData = jsonDecode(data) as Map<String, dynamic>;
        savedGender = decodedData['petGender'] as String?;
      }
      if (savedGender == null || savedGender.isEmpty) {
        savedGender = await sharedPreferencesService.getPetGender();
      }

      if (savedGender != null && savedGender.isNotEmpty) {
        state = state.copyWith(gender: savedGender);
      }
    } catch (e) {
      // If there's an error parsing, just continue with empty state
    }
  }

  void updateGender(String gender) {
    if (_isDisposed) return;
    state = state.copyWith(gender: gender, errorMessage: null);
  }

  void navigateBack() {
    if (_isDisposed) return;
    //ref.read(navigationServiceProvider).pop();
  }

  Future<void> savePetAndNavigate() async {
    if (_isDisposed) return;

    state = state.copyWith(loading: true, errorMessage: null);

    try {
      // Get ALL pet data from previous screens
      final petNameState = ref.read(petNameProvider);
      final petBirthdayState = ref.read(petBirthdayProvider);
      final sharedPreferencesService = ref.read(
        sharedPreferencesServiceProvider,
      );

      // Get pet type from SharedPreferences
      final petType = await sharedPreferencesService.getPetType();

      final data = await sharedPreferencesService.getOnboardingData();

      Map<String, dynamic> decodedData = data != null ? jsonDecode(data) : {};
      final dateData = decodedData["petBirthday"]
          .toString()
          .split(":")
          .toList();

      final formattedBirthday1 = _formatBirthday(
        year: dateData[2],
        month: dateData[1],
        day: dateData[0],
      );

      final formattedBirthday = _formatBirthday(
        year: petBirthdayState.year,
        month: petBirthdayState.month,
        day: petBirthdayState.day,
      );

      if ((petNameState.petName == null &&
              decodedData["petName"].toString().isEmpty) ||
          (formattedBirthday == null && formattedBirthday1 == null) ||
          state.gender == null ||
          (petType == null && decodedData["petType"].toString().isEmpty)) {
        throw Exception(
          'Please complete all pet information including pet type',
        );
      }

      String apiPetType = _mapPetTypeToApi(petType!);
      ref.read(loggerProvider).i('🎯 FINAL PET API CALL:');
      ref.read(loggerProvider).i('Name: ${petNameState.petName}');
      ref.read(loggerProvider).i('Birthday: $formattedBirthday');
      ref.read(loggerProvider).i('Gender: ${state.gender}');
      ref.read(loggerProvider).i('Type (Display): $petType');
      ref.read(loggerProvider).i('Type (API): $apiPetType');

      final petService = ref.read(petServiceProvider);
      final response = await petService.createPet(
        name: petNameState.petName ?? decodedData["petName"] ?? "",
        birthday: (formattedBirthday ?? formattedBirthday1 ?? ""),
        gender: state.gender!,
        petType: apiPetType,
        profilePictureID: 'default-profile',
      );

      ref.read(loggerProvider).i('✅ PET CREATED SUCCESSFULLY: $response');

      await _savePetDataLocally(
        response,
        petNameState.petName ?? decodedData["petName"] ?? "",
        (formattedBirthday ?? formattedBirthday1 ?? ""),
        state.gender!,
        petType.isEmpty ? decodedData["petType"] : petType,
      );

      state = state.copyWith(loading: false);

      _navigateToNextScreen();
    } catch (e) {
      if (!_isDisposed) {
        _navigateToNextScreen();
        final errorMessage =
            'Failed to save pet: ${e.toString().replaceFirst('Exception: ', '')}';
        state = state.copyWith(loading: false, errorMessage: errorMessage);
        ref
            .read(loggerProvider)
            .e('❌ Error in savePetAndNavigate: $errorMessage');
      }
    }
  }

  String? _formatBirthday({String? year, String? month, String? day}) {
    if (day == null || month == null || year == null) return null;

    final formattedMonth = month.length == 1 ? '0$month' : month;
    final formattedDay = day.length == 1 ? '0$day' : day;
    return '$year-$formattedMonth-$formattedDay';
  }

  Future<void> _savePetDataLocally(
    Map<String, dynamic> apiResponse,
    String name,
    String birthday,
    String gender,
    String petType,
  ) async {
    try {
      final sharedPreferencesService = ref.read(
        sharedPreferencesServiceProvider,
      );

      // Extract PetID from API response
      final petData = apiResponse['data'] ?? apiResponse;
      final petId = petData['PetID']?.toString();

      if (petId == null) {
        ref.read(loggerProvider).e('❌ No PetID found in API response');
        return;
      }

      // Save all pet data to SharedPreferences
      await sharedPreferencesService.setPetId(petId);
      await sharedPreferencesService.setPetName(name);
      await sharedPreferencesService.setPetBirthday(birthday);
      await sharedPreferencesService.setPetGender(gender);
      await sharedPreferencesService.setPetType(petType);

      ref.read(loggerProvider).i('💾 Pet data saved locally:');
      ref.read(loggerProvider).i('   🆔 ID: $petId');
      ref.read(loggerProvider).i('   📛 Name: $name');
      ref.read(loggerProvider).i('   🎂 Birthday: $birthday');
      ref.read(loggerProvider).i('   ⚧️ Gender: $gender');
      ref.read(loggerProvider).i('   🐾 Type: $petType');

      // Print confirmation
      await sharedPreferencesService.printStoredPetData();
    } catch (e) {
      ref.read(loggerProvider).e('Error saving pet data locally: $e');
    }
  }

  void _navigateToNextScreen() async {
    try {
      final sharedPreferencesService = ref.read(sharedPreferencesServiceProvider);
      await sharedPreferencesService.setOnboardingState('on-4');
      
      ref.read(loggerProvider).i('➡️ Navigating to pet image upload screen');
      ref
          .read(navigationServiceProvider)
          .pushNamed(RoutePaths.petImageUploadScreen);
    } catch (e) {
      ref.read(loggerProvider).e('Navigation error: $e');
    }
  }

  /// Maps display pet type names to API format
  String _mapPetTypeToApi(String petType) {
    switch (petType.toLowerCase()) {
      case 'dalmatian':
        return 'dog-preset-dalmatian';
      case 'golden retriever':
      case 'golden-retriever':
        return 'dog-preset-golden-retriever';
      case 'tabby cat':
      case 'tabby-cat':
        return 'cat-preset-orange-cat';
      case 'bengal cat':
      case 'bengal-cat':
        return 'cat-preset-brown-cat';
      case 'dog':
        return 'dog';
      case 'cat':
        return 'cat';
      default:
        return petType.toLowerCase();
    }
  }

  void clearError() {
    if (_isDisposed) return;
    state = state.copyWith(errorMessage: null);
  }
}
