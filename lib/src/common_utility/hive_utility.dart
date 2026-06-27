import 'dart:developer';

import 'package:hive/hive.dart';

class HiveUtils {
  static Future<void> clearAllHiveData({String? userId}) async {
    try {

      final Set<String> boxNames = {
        'media_state_box_',
        'sync_state_box_',
        'sync_state_',
        'pet_thought_bubble_',
        'onboarding_stage_',
        'memory_frames_',
        'food_state_box_',
        'reminders_',
        'background_images',
        'chat_messages',
        'processedVideos',
        'audioBox',
        'questionsBox',
      };

      // if (userId != null && userId.isNotEmpty) {
      //   boxNames.addAll({
      //     'media_state_box_$userId',
      //     'sync_state_box_$userId',
      //     'sync_state_$userId',
      //     'pet_thought_bubble_$userId',
      //     'onboarding_stage_$userId',
      //     'memory_frames__$userId',
      //     'food_state_box_$userId',
      //     'reminders_$userId',
      //   });
      // }

      for (final boxName in boxNames) {
        await _clearBox(boxName);
      }
    } catch (e) {
      log('Error during Hive data clearing: $e');
      rethrow;
    }
  }

  static Future<void> _clearBox(String boxName) async {
    if (boxName.isEmpty) return;

    try {
      if (Hive.isBoxOpen(boxName)) {
        final box = Hive.box(boxName);
        await box.clear();
        await box.close();
        log('Cleared open box: $boxName');
        return;
      }

      if (await Hive.boxExists(boxName)) {
        final box = await Hive.openBox(boxName);
        await box.clear();
        await box.close();
        log('Cleared existing box: $boxName');
      }
    } catch (e) {
      log('ERROR clearing Hive box "$boxName": $e');
      try {
        if (await Hive.boxExists(boxName)) {
          await Hive.deleteBoxFromDisk(boxName);
          log('Deleted Hive box from disk: $boxName');
        }
      } catch (deleteError) {
        log('ERROR deleting Hive box "$boxName" from disk: $deleteError');
      }
    }
  }
}
