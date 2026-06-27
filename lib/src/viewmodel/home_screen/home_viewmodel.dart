import 'dart:async';

import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../models/pet_thought_bubble_model.dart';
import '../data_sync/media_storage.dart';

class PetThoughtBubbleController
    extends StateNotifier<PetThoughtBubbleModel?> {
  PetThoughtBubbleController() : super(null) {
    _initialize();
  }

  Future<void> _initialize() async {
    final storedBubble = await MediaStorage.getPetThoughtBubble();
    if (storedBubble != null && storedBubble.hasMessage) {
      state = storedBubble;
    }
  }

  Future<void> updateFromSync(PetThoughtBubbleModel? bubble) async {
    if (bubble == null || !bubble.hasMessage) {
      await MediaStorage.clearPetThoughtBubble();
      state = null;
      return;
    }

    await MediaStorage.savePetThoughtBubble(bubble);
    state = bubble;
  }

  Future<void> refresh() async {
    final storedBubble = await MediaStorage.getPetThoughtBubble();
    state = storedBubble?.hasMessage == true ? storedBubble : null;
  }
}

final petThoughtBubbleControllerProvider =
    StateNotifierProvider<PetThoughtBubbleController, PetThoughtBubbleModel?>(
  (ref) => PetThoughtBubbleController(),
);

