import 'dart:convert';

import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../common_utility/common_utility.dart';
import '../../services/SharedPreferencesService.dart';
import '../../models/pet_name_model.dart';
import '../../provider.dart';

class PetNameViewModel extends StateNotifier<PetNameModel> {
  PetNameViewModel(this.ref) : super(PetNameModel());

  final Ref ref;

  // Reference to SharedPreferencesService
  final SharedPreferencesService _sharedPreferencesService = SharedPreferencesService();

  /// Loads saved pet name from SharedPreferences and updates state
  Future<void> loadSavedData() async {
    try {
      final data = await _sharedPreferencesService.getOnboardingData();
      if (data != null) {
        final decodedData = jsonDecode(data) as Map<String, dynamic>;
        final savedPetName = decodedData['petName'] as String?;
        if (savedPetName != null && savedPetName.isNotEmpty) {
          state = state.copyWith(petName: savedPetName);
          return;
        }
      }
      final dedicatedPetName = await _sharedPreferencesService.getPetName();
      if (dedicatedPetName != null && dedicatedPetName.isNotEmpty) {
        state = state.copyWith(petName: dedicatedPetName);
      }
    } catch (e) {
      // If there's an error parsing, just continue with empty state
    }
  }

  void updatePetName(String name) async {
    state = state.copyWith(petName: name, errorMessage: null);

    // Save pet name in SharedPreferences
    await _sharedPreferencesService.setPetName(name);
  }

  void navigateBack() {
     ref.read(navigationServiceProvider).goBack();
  }

  void navigateToNextScreen() {
    if (state.petName != null && state.petName!.isNotEmpty) {
      // Just navigate, no API call
      ref.read(navigationServiceProvider).pushNamed(RoutePaths.petBirthdayScreen);
    }
  }

  bool get isNameValid => state.petName != null && state.petName!.isNotEmpty;
}
