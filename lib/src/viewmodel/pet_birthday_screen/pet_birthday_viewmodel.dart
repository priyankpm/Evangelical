// viewmodels/pet_birthday_viewmodel.dart
import 'dart:convert';

import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../common_utility/common_utility.dart';
import '../../models/pet_birthday_model.dart';
import '../../provider.dart';

class PetBirthdayViewModel extends StateNotifier<PetBirthdayModel> {
  PetBirthdayViewModel(this.ref) : super(PetBirthdayModel());
  final Ref ref;
  bool _isDisposed = false;

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }

  /// Loads saved birthday data from SharedPreferences and updates state
  Future<void> loadSavedData() async {
    if (_isDisposed) return;
    try {
      final sharedPreferencesService = ref.read(sharedPreferencesServiceProvider);
      final data = await sharedPreferencesService.getOnboardingData();
      String? savedBirthday;
      if (data != null) {
        final decodedData = jsonDecode(data) as Map<String, dynamic>;
        savedBirthday = decodedData['petBirthday'] as String?;
      }
      if (savedBirthday == null || savedBirthday.isEmpty) {
        savedBirthday = await sharedPreferencesService.getPetBirthday();
        if (savedBirthday != null && savedBirthday.contains('-')) {
           final parts = savedBirthday.split('-');
           if (parts.length == 3) {
              savedBirthday = "${parts[2]}:${parts[1]}:${parts[0]}";
           }
        }
      }

      if (savedBirthday != null && savedBirthday.isNotEmpty) {
        final parts = savedBirthday.split(':');
        if (parts.length == 3) {
          state = state.copyWith(
            day: parts[0],
            month: parts[1],
            year: parts[2],
          );
        }
      }
    } catch (e) {
      // If there's an error parsing, just continue with empty state
    }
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

  void navigateToNextScreen() {
    if (_isDisposed) return;
    if (state.isComplete) {
      // Just navigate, no API call
      ref.read(navigationServiceProvider).pushNamed(RoutePaths.petGenderScreen);
    }
  }

  void navigateBack() {
    if (_isDisposed) return;
    ref.read(navigationServiceProvider).goBack();
  }
}