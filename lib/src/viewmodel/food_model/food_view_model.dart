import 'dart:convert';
import 'dart:developer';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:whiskers_flutter_app/src/models/food_state_model.dart';
import 'package:whiskers_flutter_app/src/services/SharedPreferencesService.dart';
import 'package:whiskers_flutter_app/src/services/http_service.dart';
import 'package:whiskers_flutter_app/src/viewmodel/data_sync/media_storage.dart';
import '../../styles/utils/common_constants.dart';
import 'food_storage.dart';

class FoodViewModel extends StateNotifier<List<FoodStateModel>> {
  FoodViewModel(this.ref) : super([]);

  final Ref ref;

  Map<int, String>? _foodImagePaths;
  // static const Map<int, String> _foodImagePaths = {
  //   0: foodBowlJpgPhoto,
  //   1: foodBowlJpgPhoto2,
  //   2: foodBowlJpgPhoto3,
  //   3: waterBowl,
  //   4: 1 == 1 ? catTreat1 : dogTreat1,
  // };

  Future<void> init() async {
    try {
      final petType = await SharedPreferencesService().getPetType();
      _foodImagePaths ??= _buildFoodImagePaths(petType);
      final states = await FoodStorage.getOrCreateFoodStates();
      state = _ensureStatesHaveCorrectImages(states, petType);
    } catch (e) {
      final petType = await _tryGetPetTypeSafely();
      _foodImagePaths ??= _buildFoodImagePaths(petType);
      state = _generateInitialStates(petType);
    }
  }

  Map<int, String> _buildFoodImagePaths(String? petType) {
    final treatImage = (petType == 'dog') ? dogTreat1 : catTreat1;
    return {
      0: foodBowlJpgPhoto,
      1: foodBowlJpgPhoto2,
      2: foodBowlJpgPhoto3,
      3: waterBowl,
      4: treatImage,
    };
  }

  Future<String?> _tryGetPetTypeSafely() async {
    try {
      return await SharedPreferencesService().getPetType();
    } catch (_) {
      return null;
    }
  }

  List<FoodStateModel> _generateInitialStates([String? petType]) {
    final paths = _foodImagePaths ?? _buildFoodImagePaths(petType);
    return List.generate(
      5,
      (i) => FoodStateModel.initial(i, paths[i] ?? foodBowlJpgPhoto),
    );
  }

  List<FoodStateModel> _ensureStatesHaveCorrectImages(
    List<FoodStateModel> states,
    String? petType,
  ) {
    final paths = _foodImagePaths ?? _buildFoodImagePaths(petType);
    final corrected = states.map((s) {
      final expectedPath = paths[s.foodIndex] ?? foodBowlJpgPhoto;
      if (s.imagePath != expectedPath) {
        return s.copyWith(imagePath: expectedPath);
      }
      return s;
    }).toList();
    return corrected;
  }

  // Future<void> init() async {
  //   try {
  //     final states = await FoodStorage.getOrCreateFoodStates();
  //     state = states;
  //     log('Food states initialized: ${states.length} items');
  //   } catch (e) {
  //     log('Error initializing food states: $e');
  //     state = _generateInitialStates();
  //   }
  // }

  // List<FoodStateModel> _generateInitialStates() {
  //   return List.generate(
  //     3,
  //     (i) => FoodStateModel.initial(i, _foodImagePaths[i]!),
  //   );
  // }

  Future<void> consumePortion(int foodIndex) async {
    try {
      final currentStates = [...state];

      print("currentState====111=====currentState$currentStates");

      final stateIndex = currentStates.indexWhere(
        (s) => s.foodIndex == foodIndex,
      );

      if (stateIndex != -1) {
        final currentState = currentStates[stateIndex];

        if (currentState.remainingPortions > 0) {
          final newPortions = currentState.remainingPortions - 1;
          final updatedState = currentState.copyWith(
            remainingPortions: newPortions,
            isHidden: newPortions <= 0,
            lastUpdated: DateTime.now(),
          );

          await FoodStorage.updateFoodState(updatedState);

          currentStates[stateIndex] = updatedState;
          state = currentStates;

          log('Food $foodIndex consumed: $newPortions portions remaining');
        } else {
          log('Food $foodIndex already fully consumed');
        }
      }
      final foodJson = currentStates.map((e) => e.toJson()).toList();
      await updateFoodStatus(foodStatus: foodJson);
    } catch (e) {
      log('Error consuming portion: $e');
    }
  }

  Future<Map<String, dynamic>> updateFoodStatus({
    required List<Map<String,dynamic>> foodStatus,
  }) async {
    try {
      final httpService = ref.read(httpServiceProvider);
      final petId = await MediaStorage.getPetId();

      final response = await httpService.patch(
        '/pet/$petId',
        body: {'FoodStatus': foodStatus},
      );

      final responseData = json.decode(response.body);
      return responseData;
    } catch (e) {
      rethrow;
    }
  }

  bool isFoodAvailable(int foodIndex) {
    try {
      final foodState = state.firstWhere(
            (s) => s.foodIndex == foodIndex,
        orElse: () => FoodStateModel.initial(
          foodIndex,
          (_foodImagePaths ?? {})[foodIndex] ?? foodBowlJpgPhoto,
        ),
      );
      return foodState.remainingPortions > 0 && !foodState.isHidden;
    } catch (e) {
      log('Error checking food availability: $e');
      return false;
    }
  }

  int getRemainingPortions(int foodIndex) {
    try {
      final foodState = state.firstWhere(
            (s) => s.foodIndex == foodIndex,
        orElse: () => FoodStateModel.initial(
          foodIndex,
          (_foodImagePaths ?? {})[foodIndex] ?? foodBowlJpgPhoto,
        ),
      );
      return foodState.remainingPortions;
    } catch (e) {
      log('Error getting remaining portions: $e');
      return 0;
    }
  }


  List<FoodStateModel> getVisibleFoodStates() {
    return state.where((s) => !s.isHidden && s.remainingPortions > 0).toList();
  }

  FoodStateModel? getFoodStateByIndex(int foodIndex) {
    try {
      return state.firstWhere(
            (s) => s.foodIndex == foodIndex,
        orElse: () => FoodStateModel.initial(
          foodIndex,
          (_foodImagePaths ?? {})[foodIndex] ?? foodBowlJpgPhoto,
        ),
      );
    } catch (e) {
      log('Error getting food state by index: $e');
      return null;
    }
  }

  bool get hasAnyFoodAvailable {
    return state.any((s) => !s.isHidden && s.remainingPortions > 0);
  }

  int get totalRemainingPortions {
    return state.fold(0, (sum, s) => sum + s.remainingPortions);
  }
}
