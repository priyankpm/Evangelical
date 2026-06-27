import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:whiskers_flutter_app/src/common_utility/hive_utility.dart';
import 'package:whiskers_flutter_app/src/common_utility/route_paths.dart';
import 'package:whiskers_flutter_app/src/models/account_model.dart';
import 'package:whiskers_flutter_app/src/provider.dart';
import 'package:whiskers_flutter_app/src/services/SharedPreferencesService.dart';
import 'package:whiskers_flutter_app/src/services/supabase_service.dart';
import 'package:whiskers_flutter_app/src/viewmodel/base_viewmodel.dart';
import 'package:whiskers_flutter_app/src/viewmodel/video/gif_controller.dart';

class AccountViewModel extends BaseViewModel<AccountModel> {
  AccountViewModel(this.ref, this.sharedPreferencesService)
    : super(const AccountModel());

  final Ref ref;
  final SharedPreferencesService sharedPreferencesService;

  @override
  Future<void> init({String docId = ''}) async {
    await loadUserData();
  }

  Future<void> loadUserData() async {
    notifyChanges(state.copyWith(isLoading: true));

    try {
      final name = await sharedPreferencesService.getName() ?? 'User';

      final userName = await sharedPreferencesService.getUserName() ?? 'User';
      final userEmail =
          await sharedPreferencesService.getUserEmail() ?? 'user@example.com';

      notifyChanges(
        state.copyWith(
          userName: name.isEmpty ? userName : name,
          userEmail: userEmail,
          isLoading: false,
        ),
      );
    } catch (e) {
      notifyChanges(
        state.copyWith(
          userName: 'User',
          userEmail: 'user@example.com',
          isLoading: false,
        ),
      );
    }
  }

  Future<bool> deleteAccount(BuildContext context) async {
    try {
      final supabaseService = ref.read(supabaseServiceProvider);

      final response = await supabaseService.delete(
        context,
        functionName: 'delete-account',
      );

      if (response != null) {
        await _performLogout();
        return true;
      }

      return false;
    } catch (e) {
      debugPrint('Error deleting account: $e');
      return false;
    }
  }

  Future<void> _performLogout() async {
    try {
      final currentUserId = await sharedPreferencesService.getUserId();
      debugPrint('Current user ID: $currentUserId');
      await Supabase.instance.client.auth.signOut();
      debugPrint('Supabase sign out successful');

      try {
        await HiveUtils.clearAllHiveData(userId: currentUserId);
        debugPrint('Hive data cleared');
      } catch (e) {
        debugPrint('Error clearing Hive data: $e');
      }

      await sharedPreferencesService.clearAll();
      _invalidateAllProviders();
      final navigationService = ref.read(navigationServiceProvider);
      navigationService.pushNamedAndRemoveUntil(RoutePaths.loginScreen);
    } catch (e) {
      debugPrint('Error during logout: $e');
      rethrow;
    }
  }

  void _invalidateAllProviders() {
    try {
      ref.invalidate(videoControllerProvider);
      ref.invalidate(mediaViewModelProvider);
      // ref.invalidate(backgroundImageProvider);
      // ref.invalidate(imageStorageProvider);
      // ref.invalidate(backgroundControllerProvider);
      ref.invalidate(foodViewModelProvider);
      ref.invalidate(chatViewModelProvider);
      ref.invalidate(scheduleProvider);
      ref.invalidate(petNameProvider);
      ref.invalidate(petBirthdayProvider);
      ref.invalidate(petGenderProvider);
      ref.invalidate(editPetProvider);
      debugPrint('✅ All providers invalidated - in-memory cache cleared');
    } catch (e) {
      debugPrint('⚠️ Error invalidating providers: $e');
    }
  }

  @override
  void notifyChanges(AccountModel model) {
    state = model;
  }
}

final accountViewModelProvider =
    StateNotifierProvider<AccountViewModel, AccountModel>((ref) {
      final sharedPreferencesService = SharedPreferencesService();
      return AccountViewModel(ref, sharedPreferencesService);
    });
