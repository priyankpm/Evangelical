// viewmodels/edit_pet_viewmodel.dart
import 'dart:developer';

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:whiskers_flutter_app/src/viewmodel/data_sync/media_storage.dart';

import '../../models/edit_pet_model.dart';
import '../../provider.dart';
import '../../services/PetService.dart';

class EditPetViewModel extends StateNotifier<EditPetModel> {
  EditPetViewModel(this.ref) : super(EditPetModel());

  final Ref ref;
  bool _isDisposed = false;

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }

  Future<void> loadPetData() async {
    if (_isDisposed) return;

    state = state.copyWith(loading: true);

    try {


      // Get pet ID from SharedPreferences
      final petId = await MediaStorage.getPetId();

      if (petId == null || petId.isEmpty) {
        if (!_isDisposed) {
          state = state.copyWith(loading: false);
          ref.read(loggerProvider).e('❌ Pet ID not found in SharedPreferences');
        }
        return;
      }

      // Fetch pet data from API
      final petService = ref.read(petServiceProvider);
      ref.read(loggerProvider).i('🔄 Fetching pet data from API for Pet ID: $petId');

      final apiResponse = await petService.getPet(petId);
      ref.read(loggerProvider).i('✅ API Response: $apiResponse');

      // Extract pet data from API response
      final petData = apiResponse['data'] ?? apiResponse;
      final petName = petData['Name']?.toString();
      final petBirthday = petData['Birthday']?.toString();
      final petGender = petData['Gender']?.toString();

      // Parse birthday if available
      String? month, day, year;
      if (petBirthday != null && petBirthday.isNotEmpty) {
        try {
          final date = DateTime.parse(petBirthday);
          month = date.month.toString();
          day = date.day.toString();
          year = date.year.toString();
        } catch (e) {
          ref.read(loggerProvider).e('Error parsing birthday: $e');
        }
      }

      if (_isDisposed) return;

      state = state.copyWith(
        petName: petName,
        month: month,
        day: day,
        year: year,
        gender: petGender,
        loading: false,
      );

      ref.read(loggerProvider).i('✅ Pet data loaded successfully from API');
      ref.read(loggerProvider).i('   📛 Name: $petName');
      ref.read(loggerProvider).i('   🎂 Birthday: $petBirthday');
      ref.read(loggerProvider).i('   ⚧️ Gender: $petGender');
    } catch (e) {
      if (!_isDisposed) {
        state = state.copyWith(loading: false);
        ref.read(loggerProvider).e('❌ Error loading pet data from API: $e');
      }
    }
  }

  void updatePetName(String name) {
    if (_isDisposed) return;
    state = state.copyWith(petName: name);
  }

  void updateMonth(String? month) {
    if (_isDisposed) return;
    state = state.copyWith(month: month);
  }

  void updateDay(String? day) {
    if (_isDisposed) return;
    state = state.copyWith(day: day);
  }

  void updateYear(String? year) {
    if (_isDisposed) return;
    state = state.copyWith(year: year);
  }

  void updateGender(String gender) {
    if (_isDisposed) return;
    state = state.copyWith(gender: gender);
  }

  String? _validateData() {
    // Validate name
    if (state.petName == null || state.petName!.trim().isEmpty) {
      return 'Please enter pet name';
    }

    // Validate birthday
    if (state.month == null || state.day == null || state.year == null) {
      return 'Please select date of birth';
    }

    // Validate date
    try {
      final formattedMonth = state.month!.length == 1
          ? '0${state.month}'
          : state.month;
      final formattedDay = state.day!.length == 1 ? '0${state.day}' : state.day;
      final date = DateTime.parse(
        '${state.year}-$formattedMonth-$formattedDay',
      );
      final now = DateTime.now();

      if (date.isAfter(now)) {
        return 'Date of birth cannot be in the future';
      }
    } catch (e) {
      return 'Invalid date selected';
    }

    // Validate gender
    if (state.gender == null || state.gender!.isEmpty) {
      return 'Please select gender';
    }

    return null; // No errors
  }

  Future<String?> savePetData() async {
    if (_isDisposed) return null;

    // Validate data
    final validationError = _validateData();
    if (validationError != null) {
      return validationError; // Return error message
    }

    if (_isDisposed) return null;
    state = state.copyWith(loading: true);

    String? result;
    try {
      final sharedPreferencesService = ref.read(
        sharedPreferencesServiceProvider,
      );

      final petId = await MediaStorage.getPetId();

      if (_isDisposed) {
        result = null;
        return null;
      }

      // Validate petId exists
      if (petId == null || petId.isEmpty) {
        result = 'Pet ID not found. Please try again.';
        return result;
      }

      // Format birthday as YYYY-MM-DD
      final formattedMonth = state.month!.length == 1
          ? '0${state.month}'
          : state.month;
      final formattedDay = state.day!.length == 1 ? '0${state.day}' : state.day;
      final formattedBirthday = '${state.year}-$formattedMonth-$formattedDay';

      // Call API to update pet
      final petService = ref.read(petServiceProvider);
      ref.read(loggerProvider).i('🔄 Calling editPet API...');
      ref.read(loggerProvider).i('   🆔 Pet ID: $petId');
      ref.read(loggerProvider).i('   📛 Name: ${state.petName!.trim()}');
      ref.read(loggerProvider).i('   🎂 Birthday: $formattedBirthday');
      ref.read(loggerProvider).i('   ⚧️ Gender: ${state.gender}');

      final apiResponse = await petService.editPet(
        name: state.petName!.trim(),
        birthday: formattedBirthday,
        gender: state.gender!,
        petId: petId,
      );

      ref.read(loggerProvider).i('✅ API Response: $apiResponse');

      if (_isDisposed) {
        result = null;
        return null;
      }

      // Get existing pet type (it shouldn't change when editing)
      final petType = await sharedPreferencesService.getPetType();

      // Prepare pet data map from API response for local storage
      final petData = {
        'data': {
          'PetID': petId,
          'Name': state.petName!.trim(),
          'Birthday': formattedBirthday,
          'Gender': state.gender!,
          'Type': petType,
        },
      };

      // Save to SharedPreferences using savePetData method (stores all data at once)
      await sharedPreferencesService.savePetData(petData);

      if (_isDisposed) {
        result = null;
        return null;
      }

      result = null; // Success - navigation will happen after SnackBar
      return result;
    } catch (e) {
      ref.read(loggerProvider).e('❌ Error saving pet data: $e');
      result = 'Failed to save pet data: ${e.toString()}';
      return result;
    } finally {
      // Always reset loading state if not disposed
      if (!_isDisposed) {
        state = state.copyWith(loading: false);
      }
    }
  }

  void navigateBack() {
    if (_isDisposed) return;
    ref.read(navigationServiceProvider).goBack();
  }
}
