import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:whiskers_flutter_app/src/models/user_model.dart';
import 'package:whiskers_flutter_app/src/provider.dart';
import 'package:whiskers_flutter_app/src/services/supabase_service.dart';

class EditAccountViewModel extends StateNotifier<UserModel> {
  EditAccountViewModel(this.ref) : super(const UserModel());

  final Ref ref;
  bool _isDisposed = false;

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }

  Future<void> loadUserData(BuildContext context) async {
    if (_isDisposed) return;
    state = state.copyWith(loading: true);
    try {
      final supabaseService = ref.read(supabaseServiceProvider);
      final apiResponse = await supabaseService.get(
        context,
        functionName: 'user',
      );
      ref.read(loggerProvider).i('✅ API Response: $apiResponse');
      if (apiResponse != null) {
        final userData = apiResponse['data'] ?? apiResponse;
        final birthday = userData['Birthday']?.toString();
        final gender = userData['Gender']?.toString();
        final name = userData['Name']?.toString();
        final prefsService = ref.read(sharedPreferencesServiceProvider);
        await prefsService.setName(name ?? "");
        if (_isDisposed) return;
        state = state.copyWith(
          birthday: birthday,
          gender: gender,
          loading: false,
        );
      } else {
        if (!_isDisposed) {
          state = state.copyWith(loading: false);
        }
      }
    } catch (e) {
      if (!_isDisposed) {
        state = state.copyWith(loading: false);
        ref.read(loggerProvider).e('Error loading user data from API: $e');
      }
    }
  }

  Future<bool> updateUserData(
    BuildContext context, {
    required String birthday,
    required String gender,
  }) async {
    if (_isDisposed) return false;

    state = state.copyWith(updateLoading: true);

    try {
      final supabaseService = ref.read(supabaseServiceProvider);

      final result = await supabaseService.patch(
        context,
        functionName: 'user',
        body: {"Birthday": birthday, "Gender": gender},
      );

      ref.read(loggerProvider).i('✅ Update user API result: $result');

      if (_isDisposed) return false;

      if (result != null) {
        state = state.copyWith(
          birthday: birthday,
          gender: gender,
          updateLoading: false,
        );
        return true;
      } else {
        state = state.copyWith(updateLoading: false);
        return false;
      }
    } catch (e) {
      if (!_isDisposed) {
        state = state.copyWith(updateLoading: false);
        ref.read(loggerProvider).e('Error updating user data: $e');
      }
      return false;
    }
  }
}
