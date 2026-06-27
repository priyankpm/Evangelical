import 'dart:convert';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../common_utility/common_utility.dart';
import '../../models/select_pet_model.dart';
import '../../provider.dart';

class PetTypeViewModel extends StateNotifier<PetTypeModel> {
  PetTypeViewModel(this.ref) : super(PetTypeModel());

  final Ref ref;

  void selectPet(String petName) {
    final presetTypes = ['Dalmatian', 'Golden Retriever', 'Tabby Cat', 'Bengal Cat'];
    final isPreset = presetTypes.contains(petName);
    state = state.copyWith(selectedPet: petName, isPreset: isPreset);
    _savePetTypeToPreferences(petName, isPreset);
  }

  void navigateToUploadHouseScreen() {
    ref.read(navigationServiceProvider).pushNamed(RoutePaths.petNameScreen);
  }

  bool get isPetSelected => state.selectedPet != null;

  Future<void> _savePetTypeToPreferences(String petType, bool isPreset) async {
    try {
      final sharedPreferencesService = ref.read(sharedPreferencesServiceProvider);
      await sharedPreferencesService.setPetType(petType);
      await sharedPreferencesService.setIsPresetPetType(isPreset);
      ref.read(loggerProvider).i('✅ Pet type saved to preferences: $petType (preset: $isPreset)');
    } catch (e) {
      ref.read(loggerProvider).e('❌ Error saving pet type to preferences: $e');
    }
  }

  // Optional: Load previously selected pet type if any
  Future<void> loadPreviousPetType() async {
    try {
      final sharedPreferencesService = ref.read(sharedPreferencesServiceProvider);
      final onboardingData = await sharedPreferencesService.getOnboardingData();
      String? petType;
      if (onboardingData != null) {
        final decodedData = jsonDecode(onboardingData) as Map<String, dynamic>;
        petType = decodedData['petType'] as String?;
      }
      if (petType == null || petType.isEmpty) {
        petType = await sharedPreferencesService.getPetType();
      }

      if (petType != null && petType.isNotEmpty) {
        final mappedType = _mapApiToDisplayType(petType);
        final presetTypes = ['Dalmatian', 'Golden Retriever', 'Tabby Cat', 'Bengal Cat', 'Dog', 'Cat'];
        String petToShow = mappedType;
        for (var p in presetTypes) {
           if (p.toLowerCase() == mappedType.toLowerCase()) {
              petToShow = p;
              break;
           }
        }
        
        selectPet(petToShow);
        ref.read(loggerProvider).i('📝 Loaded previous pet type: $petToShow (original: $petType)');
      }
    } catch (e) {
      ref.read(loggerProvider).e('❌ Error loading previous pet type: $e');
    }
  }

  /// Maps API pet type names back to display names
  String _mapApiToDisplayType(String apiType) {
    switch (apiType.toLowerCase()) {
      case 'dog-preset-dalmatian':
        return 'Dalmatian';
      case 'dog-preset-golden-retriever':
        return 'Golden Retriever';
      case 'cat-preset-orange-cat':
        return 'Tabby Cat';
      case 'cat-preset-brown-cat':
        return 'Bengal Cat';
      case 'dog':
        return 'Dog';
      case 'cat':
        return 'Cat';
      default:
        return apiType;
    }
  }
}