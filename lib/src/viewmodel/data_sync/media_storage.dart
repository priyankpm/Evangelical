import 'dart:convert';
import 'dart:developer';
import 'dart:io';

import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:whiskers_flutter_app/src/models/data_sync_result.dart';
import 'package:whiskers_flutter_app/src/models/media_state_model.dart';
import 'package:whiskers_flutter_app/src/models/pet_thought_bubble_model.dart';
import 'package:whiskers_flutter_app/src/services/SharedPreferencesService.dart';
import 'package:whiskers_flutter_app/src/styles/utils/common_constants.dart';

class MediaStorage {
  static String _getMediaBoxName(String userId) => 'media_state_box_$userId';
  static String _getSyncBoxName(String userId) => 'sync_state_box_$userId';
  static String _getSyncStateKey(String userId) => 'sync_state_$userId';
  static String _getPetThoughtBubbleKey(String userId) => 'pet_thought_bubble_$userId';
  static String _getOnboardingStageKey(String userId) => 'onboarding_stage_$userId';

  static const Map<String, Map<String, String>> _defaultMediaByAction = {
    'neutral-to-neutral': {'type': 'gif', 'asset': neutralGif},
    'happy-to-happy': {'type': 'gif', 'asset': 'assets/pet/happy-to-happy.gif'},
    'chewing-to-chewing': {'type': 'gif', 'asset': 'assets/pet/eating.gif'},
    'petting-to-petting': {
      'type': 'gif',
      'asset': 'assets/pet/petting-to-petting.gif',
    },
    'sad-to-sad': {'type': 'gif', 'asset': 'assets/pet/happy-to-happy.gif'},
    'window-to-window': {
      'type': 'image',
      'asset': 'assets/samples/homescreen.jpeg',
    },
  };

  static Future<Box> _getMediaBox() async {
    final service = SharedPreferencesService();
    final userId = await service.getUserId();
    final mediaBoxName = _getMediaBoxName(userId ?? "");

    if (!Hive.isBoxOpen(mediaBoxName)) {
      return await Hive.openBox(mediaBoxName);
    }
    return Hive.box(mediaBoxName);
  }

  static Future<void> saveMedia(MediaStateModel media) async {
    try {
      final box = await _getMediaBox();
      await box.put(media.key, jsonEncode(media.toJson()));
      log('Media saved: ${media.key}');
    } catch (e) {
      log('Error saving media: $e');
    }
  }

  static Future<List<MediaStateModel>> getAllMedia() async {
    try {
      final box = await _getMediaBox();
      final List<MediaStateModel> mediaList = [];

      for (var key in box.keys) {
        final value = box.get(key);
        if (value != null) {
          final media = MediaStateModel.fromJson(jsonDecode(value as String));
          mediaList.add(media);
        }
      }

      return mediaList;
    } catch (e) {
      log('Error getting media: $e');
      return [];
    }
  }

  static Future<MediaStateModel?> getMediaByKey(String key) async {
    try {
      final box = await _getMediaBox();
      final value = box.get(key);
      if (value != null) {
        return MediaStateModel.fromJson(jsonDecode(value as String));
      }
      return null;
    } catch (e) {
      log('Error getting media by key: $e');
      return null;
    }
  }

  static Future<MediaStateModel?> getMediaByAction(String action) async {
    try {
      final box = await _getMediaBox();

      for (var key in box.keys) {
        final value = box.get(key);
        if (value != null) {
          final media = MediaStateModel.fromJson(jsonDecode(value as String));
          if (media.action == action) {
            if (media.isDownloaded && media.downloadedAssetPath.isNotEmpty) {
              if (media.downloadedAssetPath.startsWith('assets/')) {
                log('Found asset media for action "$action": ${media.downloadedAssetPath}');
                return media;
              }
              final file = File(media.downloadedAssetPath);
              if (await file.exists()) {
                log('Found valid downloaded media for action "$action": ${media.key}');
                return media;
              } else {
                log('Downloaded file missing for action "$action", marking as not downloaded');
                final updatedMedia = media.copyWith(
                  isDownloaded: false,
                  downloadedAssetPath: '',
                );
                await saveMedia(updatedMedia);
              }
            } else if (!media.isDownloaded) {
              log('Found media for action "$action" but not downloaded yet: ${media.key}');
            }
          }
        }
      }

      final defaultConfig = _defaultMediaByAction[action];
      if (defaultConfig != null) {
        final defaultMedia = MediaStateModel(
          key: 'default-$action',
          type: defaultConfig['type'] ?? 'asset',
          action: action,
          downloadedAssetPath: defaultConfig['asset'] ?? '',
          downloadedAt: DateTime.now(),
          isDownloaded: true,
        );
        log(
          'Returning default asset for action "$action": ${defaultMedia.downloadedAssetPath}',
        );
        return defaultMedia;
      }

      log('No media or default found for action "$action"');
      return null;
    } catch (e) {
      log('Error getting media by action: $e');
      final defaultConfig = _defaultMediaByAction[action];
      if (defaultConfig != null) {
        return MediaStateModel(
          key: 'default-$action',
          type: defaultConfig['type'] ?? 'asset',
          action: action,
          downloadedAssetPath: defaultConfig['asset'] ?? '',
          downloadedAt: DateTime.now(),
          isDownloaded: true,
        );
      }
      return null;
    }
  }

  static Future<List<MediaStateModel>> getMediaByType(String type) async {
    try {
      final box = await _getMediaBox();
      final List<MediaStateModel> mediaList = [];

      for (var key in box.keys) {
        final value = box.get(key);
        if (value != null) {
          final media = MediaStateModel.fromJson(jsonDecode(value as String));
          if (media.type == type) {
            mediaList.add(media);
          }
        }
      }

      log('Found ${mediaList.length} media items for type "$type"');
      return mediaList;
    } catch (e) {
      log('Error getting media by type: $e');
      return [];
    }
  }

  static Future<void> updateMedia(MediaStateModel media) async {
    try {
      final box = await _getMediaBox();
      await box.put(media.key, jsonEncode(media.toJson()));
      log('Media updated: ${media.key}');
    } catch (e) {
      log('Error updating media: $e');
    }
  }

  static Future<Map<String, MediaStateModel>> getMediaByActions() async {
    try {
      final box = await _getMediaBox();
      final Map<String, MediaStateModel> mediaMap = {};

      for (var key in box.keys) {
        final value = box.get(key);
        if (value != null) {
          final media = MediaStateModel.fromJson(jsonDecode(value as String));
          if (media.isDownloaded &&
              media.downloadedAssetPath.isNotEmpty &&
              !media.downloadedAssetPath.startsWith('assets/')) {
            final file = File(media.downloadedAssetPath);
            if (!await file.exists()) {
              log('File missing for ${media.action}, marking as not downloaded');
              final updatedMedia = media.copyWith(
                isDownloaded: false,
                downloadedAssetPath: '',
              );
              await saveMedia(updatedMedia);
              continue;
            }
          }
          mediaMap[media.action] = media;
        }
      }

      log('Retrieved ${mediaMap.length} media items by action');
      return mediaMap;
    } catch (e) {
      log('Error getting media by actions: $e');
      return {};
    }
  }

  static Future<void> deleteMedia(String key) async {
    try {
      final box = await _getMediaBox();
      final value = box.get(key);
      if (value != null) {
        final media = MediaStateModel.fromJson(jsonDecode(value as String));
        if (media.downloadedAssetPath.isNotEmpty &&
            !media.downloadedAssetPath.startsWith('assets/')) {
          final file = File(media.downloadedAssetPath);
          if (await file.exists()) {
            await file.delete();
            log('Deleted file: ${media.downloadedAssetPath}');
          }
        }
      }
      await box.delete(key);
      log('Media deleted: $key');
    } catch (e) {
      log('Error deleting media: $e');
    }
  }

  static Future<void> cleanupInvalidMedia() async {
    try {
      log('Starting media cleanup...');
      final box = await _getMediaBox();
      int cleanedCount = 0;
      final keysToUpdate = <String, MediaStateModel>{};
      for (var key in box.keys) {
        final value = box.get(key);
        if (value != null) {
          final media = MediaStateModel.fromJson(jsonDecode(value as String));
          if (media.isDownloaded &&
              media.downloadedAssetPath.isNotEmpty &&
              !media.downloadedAssetPath.startsWith('assets/')) {
            final file = File(media.downloadedAssetPath);
            if (!await file.exists()) {
              log('Found invalid media: ${media.key}, file missing: ${media.downloadedAssetPath}');
              keysToUpdate[key] = media.copyWith(
                isDownloaded: false,
                downloadedAssetPath: '',
              );
              cleanedCount++;
            }
          }
        }
      }
      for (var entry in keysToUpdate.entries) {
        await box.put(entry.key, jsonEncode(entry.value.toJson()));
      }
      log('Media cleanup completed: $cleanedCount entries cleaned');
    } catch (e) {
      log('Error during media cleanup: $e');
    }
  }

  static Future<Box> _getSyncBox() async {
    final service = SharedPreferencesService();
    final userId = await service.getUserId();
    final syncBoxName = _getSyncBoxName(userId ?? "");
    if (!Hive.isBoxOpen(syncBoxName)) {
      return await Hive.openBox(syncBoxName);
    }
    return Hive.box(syncBoxName);
  }

  static Future<void> saveSyncState(SyncStateModel syncState) async {
    try {
      final service = SharedPreferencesService();
      final userId = await service.getUserId();
      final syncStateKey = _getSyncStateKey(userId ?? "");
      final box = await _getSyncBox();
      await box.put(syncStateKey, jsonEncode(syncState.toJson()));
      log('Sync state saved');
    } catch (e) {
      log('Error saving sync state: $e');
    }
  }

  static Future<SyncStateModel> getSyncState() async {
    try {
      final service = SharedPreferencesService();
      final userId = await service.getUserId();
      final syncStateKey = _getSyncStateKey(userId ?? "");
      final box = await _getSyncBox();
      final value = box.get(syncStateKey);

      if (value != null) {
        final syncState = SyncStateModel.fromJson(jsonDecode(value as String));
        log('Retrieved sync state: LastMedia=${syncState.lastMedia}');
        return syncState;
      } else {
        log('No sync state found, returning initial state');
        return SyncStateModel.initial();
      }
    } catch (e) {
      log('Error getting sync state: $e');
      return SyncStateModel.initial();
    }
  }

  static Future<void> updateSyncState({
    DateTime? lastMemory,
    DateTime? lastReminder,
    DateTime? lastMedia,
    String? wakeupTime,
    String? petId,
    List<String>? lastDownloaded,
  }) async {
    try {
      final currentState = await getSyncState();

      final updatedState = SyncStateModel(
        lastMemory: lastMemory ?? currentState.lastMemory,
        lastReminder: lastReminder ?? currentState.lastReminder,
        lastMedia: lastMedia ?? currentState.lastMedia,
        wakeupTime: wakeupTime ?? currentState.wakeupTime,
        petId: petId ?? currentState.petId,
        lastDownloaded: lastDownloaded ?? currentState.lastDownloaded,
      );

      await saveSyncState(updatedState);
      log('Sync state updated');
    } catch (e) {
      log('Error updating sync state: $e');
    }
  }

  static Future<String?> getPetId() async {
    try {
      final syncState = await getSyncState();
      log('Retrieved PetID: ${syncState.petId}');
      return syncState.petId;
    } catch (e) {
      log('Error getting PetID: $e');
      return null;
    }
  }

  static Future<void> savePetThoughtBubble(PetThoughtBubbleModel bubble) async {
    try {
      final service = SharedPreferencesService();
      final userId = await service.getUserId();
      final petThoughtBubbleKey = _getPetThoughtBubbleKey(userId ?? "");
      final box = await _getSyncBox();
      await box.put(petThoughtBubbleKey, jsonEncode(bubble.toJson()));
      log('Pet thought bubble saved');
    } catch (e) {
      log('Error saving pet thought bubble: $e');
    }
  }

  static Future<PetThoughtBubbleModel?> getPetThoughtBubble() async {
    try {
      final service = SharedPreferencesService();
      final userId = await service.getUserId();
      final petThoughtBubbleKey = _getPetThoughtBubbleKey(userId ?? "");
      final box = await _getSyncBox();
      final value = box.get(petThoughtBubbleKey);
      if (value == null) return null;
      final decoded = jsonDecode(value as String) as Map<String, dynamic>;
      final bubble = PetThoughtBubbleModel.fromJson(decoded);
      if (!bubble.hasMessage) return null;
      return bubble;
    } catch (e) {
      log('Error getting pet thought bubble: $e');
      return null;
    }
  }

  static Future<void> saveOnboardingStage(
    OnboardingStageModel onboardingStage,
  ) async {
    try {
      final service = SharedPreferencesService();
      final userId = await service.getUserId();
      final onboardingStageKey = _getOnboardingStageKey(userId ?? "");
      final box = await _getSyncBox();
      await box.put(onboardingStageKey, jsonEncode(onboardingStage.toJson()));
      log('OnboardingStage saved: ${onboardingStage.appStatus}');
    } catch (e) {
      log('Error saving OnboardingStage: $e');
    }
  }

  static Future<OnboardingStageModel?> getOnboardingStage() async {
    try {
      final service = SharedPreferencesService();
      final userId = await service.getUserId();
      final onboardingStageKey = _getOnboardingStageKey(userId ?? "");
      final box = await _getSyncBox();
      final value = box.get(onboardingStageKey);

      if (value != null) {
        final decoded = jsonDecode(value as String) as Map<String, dynamic>;
        final onboardingStage = OnboardingStageModel.fromJson(decoded);
        log('Retrieved OnboardingStage: ${onboardingStage.appStatus}');
        return onboardingStage;
      }

      log('No OnboardingStage found in storage');
      return null;
    } catch (e) {
      log('Error getting OnboardingStage: $e');
      return null;
    }
  }

  static Future<void> clearPetThoughtBubble() async {
    try {
      final service = SharedPreferencesService();
      final userId = await service.getUserId();
      final petThoughtBubbleKey = _getPetThoughtBubbleKey(userId ?? "");
      final box = await _getSyncBox();

      await box.delete(petThoughtBubbleKey);
      log('Pet thought bubble cleared');
    } catch (e) {
      log('Error clearing pet thought bubble: $e');
    }
  }

  static Future<bool> verifyAllMediaExist() async {
    try {
      final mediaList = await getAllMedia();
      if (mediaList.isEmpty) {
        log('No media entries found to verify.');
        return true;
      }

      for (var media in mediaList) {
        if (!media.isDownloaded) {
          log('Media not downloaded: ${media.key} (${media.action})');
          return false;
        }
        if (media.downloadedAssetPath.isEmpty) {
          log('Media path empty: ${media.key} (${media.action})');
          return false;
        }
        if (media.downloadedAssetPath.startsWith('assets/')) {
          continue;
        }

        final file = File(media.downloadedAssetPath);
        if (!await file.exists()) {
          log('Media file missing on disk: ${media.downloadedAssetPath}');
          return false;
        }
      }

      log('✅ All ${mediaList.length} media items verified successfully.');
      return true;
    } catch (e) {
      log('Error verifying media existence: $e');
      return false;
    }
  }
}
// import 'dart:convert';
// import 'dart:developer';
// import 'dart:io';
//
// import 'package:hive_flutter/hive_flutter.dart';
// import 'package:path_provider/path_provider.dart';
// import 'package:whiskers_flutter_app/src/models/data_sync_result.dart';
// import 'package:whiskers_flutter_app/src/models/media_state_model.dart';
// import 'package:whiskers_flutter_app/src/models/pet_thought_bubble_model.dart';
// import 'package:whiskers_flutter_app/src/services/SharedPreferencesService.dart';
// import 'package:whiskers_flutter_app/src/styles/utils/common_constants.dart';
//
// class MediaStorage {
//   static String _getMediaBoxName(String userId) => 'media_state_box_$userId';
//   static String _getSyncBoxName(String userId) => 'sync_state_box_$userId';
//   static String _getSyncStateKey(String userId) => 'sync_state_$userId';
//   static String _getPetThoughtBubbleKey(String userId) => 'pet_thought_bubble_$userId';
//   static String _getOnboardingStageKey(String userId) => 'onboarding_stage_$userId';
//
//   // static const String _mediaBoxName = 'media_state_box';
//   // static const String _syncBoxName = 'sync_state_box';
//   // static const String _syncStateKey = 'sync_state';
//   // static const String _petThoughtBubbleKey = 'pet_thought_bubble';
//   // static const String _onboardingStageKey = 'onboarding_stage';
//
//   static const Map<String, Map<String, String>> _defaultMediaByAction = {
//     'neutral-to-neutral': {'type': 'gif', 'asset': neutralGif},
//     'happy-to-happy': {'type': 'gif', 'asset': 'assets/pet/happy-to-happy.gif'},
//     'chewing-to-chewing': {'type': 'gif', 'asset': 'assets/pet/eating.gif'},
//     'petting-to-petting': {
//       'type': 'gif',
//       'asset': 'assets/pet/petting-to-petting.gif',
//     },
//     'sad-to-sad': {'type': 'gif', 'asset': 'assets/pet/happy-to-happy.gif'},
//     'window-to-window': {
//       'type': 'image',
//       'asset': 'assets/samples/homescreen.jpeg',
//     },
//   };
//
//   static Future<Box> _getMediaBox() async {
//     final service = SharedPreferencesService();
//     final userId = await service.getUserId();
//     final mediaBoxName = _getMediaBoxName(userId ?? "");
//
//     if (!Hive.isBoxOpen(mediaBoxName)) {
//       return await Hive.openBox(mediaBoxName);
//     }
//     return Hive.box(mediaBoxName);
//   }
//
//   static Future<void> saveMedia(MediaStateModel media) async {
//     try {
//       final box = await _getMediaBox();
//       await box.put(media.key, jsonEncode(media.toJson()));
//       log('Media saved: ${media.key}');
//     } catch (e) {
//       log('Error saving media: $e');
//     }
//   }
//
//   static Future<List<MediaStateModel>> getAllMedia() async {
//     try {
//       final box = await _getMediaBox();
//       final List<MediaStateModel> mediaList = [];
//
//       for (var key in box.keys) {
//         final value = box.get(key);
//         if (value != null) {
//           final media = MediaStateModel.fromJson(jsonDecode(value as String));
//           mediaList.add(media);
//         }
//       }
//
//       return mediaList;
//     } catch (e) {
//       log('Error getting media: $e');
//       return [];
//     }
//   }
//
//   static Future<MediaStateModel?> getMediaByKey(String key) async {
//     try {
//       final box = await _getMediaBox();
//       final value = box.get(key);
//       if (value != null) {
//         return MediaStateModel.fromJson(jsonDecode(value as String));
//       }
//       return null;
//     } catch (e) {
//       log('Error getting media by key: $e');
//       return null;
//     }
//   }
//
//   static Future<MediaStateModel?> getMediaByAction(String action) async {
//     try {
//       final box = await _getMediaBox();
//
//       for (var key in box.keys) {
//         final value = box.get(key);
//         if (value != null) {
//           final media = MediaStateModel.fromJson(jsonDecode(value as String));
//           if (media.action == action) {
//             log('Found existing media for action "$action": ${media.key}');
//             return media;
//           }
//         }
//       }
//
//       final defaultConfig = _defaultMediaByAction[action];
//       if (defaultConfig != null) {
//         final defaultMedia = MediaStateModel(
//           key: 'default-$action',
//           type: defaultConfig['type'] ?? 'asset',
//           action: action,
//           downloadedAssetPath: defaultConfig['asset'] ?? '',
//           downloadedAt: DateTime.now(),
//           isDownloaded: true,
//         );
//         log(
//           'Returning default asset for action "$action": ${defaultMedia.downloadedAssetPath}',
//         );
//         return defaultMedia;
//       }
//
//       return null;
//     } catch (e) {
//       log('Error getting media by action: $e');
//       return null;
//     }
//   }
//
//   static Future<List<MediaStateModel>> getMediaByType(String type) async {
//     try {
//       final box = await _getMediaBox();
//       final List<MediaStateModel> mediaList = [];
//
//       for (var key in box.keys) {
//         final value = box.get(key);
//         if (value != null) {
//           final media = MediaStateModel.fromJson(jsonDecode(value as String));
//           if (media.type == type) {
//             mediaList.add(media);
//           }
//         }
//       }
//
//       log('Found ${mediaList.length} media items for type "$type"');
//       return mediaList;
//     } catch (e) {
//       log('Error getting media by type: $e');
//       return [];
//     }
//   }
//
//   static Future<void> updateMedia(MediaStateModel media) async {
//     try {
//       final box = await _getMediaBox();
//       await box.put(media.key, jsonEncode(media.toJson()));
//       log('Media updated: ${media.key}');
//     } catch (e) {
//       log('Error updating media: $e');
//     }
//   }
//
//   static Future<Map<String, MediaStateModel>> getMediaByActions() async {
//     try {
//       final box = await _getMediaBox();
//       final Map<String, MediaStateModel> mediaMap = {};
//
//       for (var key in box.keys) {
//         final value = box.get(key);
//         if (value != null) {
//           final media = MediaStateModel.fromJson(jsonDecode(value as String));
//           mediaMap[media.action] = media;
//         }
//       }
//
//       log('Retrieved ${mediaMap.length} media items by action');
//       return mediaMap;
//     } catch (e) {
//       log('Error getting media by actions: $e');
//       return {};
//     }
//   }
//
//   static Future<void> deleteMedia(String key) async {
//     try {
//       final box = await _getMediaBox();
//       await box.delete(key);
//       log('Media deleted: $key');
//     } catch (e) {
//       log('Error deleting media: $e');
//     }
//   }
//
//   static Future<Box> _getSyncBox() async {
//     final service = SharedPreferencesService();
//     final userId = await service.getUserId();
//     final syncBoxName = _getSyncBoxName(userId ?? "");
//     if (!Hive.isBoxOpen(syncBoxName)) {
//       return await Hive.openBox(syncBoxName);
//     }
//     return Hive.box(syncBoxName);
//   }
//
//   static Future<void> saveSyncState(SyncStateModel syncState) async {
//     try {
//       final service = SharedPreferencesService();
//       final userId = await service.getUserId();
//       final syncStateKey = _getSyncStateKey(userId ?? "");
//       final box = await _getSyncBox();
//       await box.put(syncStateKey, jsonEncode(syncState.toJson()));
//       log('Sync state saved');
//     } catch (e) {
//       log('Error saving sync state: $e');
//     }
//   }
//
//   static Future<SyncStateModel> getSyncState() async {
//     try {
//       final service = SharedPreferencesService();
//       final userId = await service.getUserId();
//       final syncStateKey = _getSyncStateKey(userId ?? "");
//       final box = await _getSyncBox();
//       final value = box.get(syncStateKey);
//
//       if (value != null) {
//         final syncState = SyncStateModel.fromJson(jsonDecode(value as String));
//         log('Retrieved sync state: LastMedia=${syncState.lastMedia}');
//         return syncState;
//       } else {
//         log('No sync state found, returning initial state');
//         return SyncStateModel.initial();
//       }
//     } catch (e) {
//       log('Error getting sync state: $e');
//       return SyncStateModel.initial();
//     }
//   }
//
//   static Future<void> updateSyncState({
//     DateTime? lastMemory,
//     DateTime? lastReminder,
//     DateTime? lastMedia,
//     String? wakeupTime,
//     String? petId,
//     List<String>? lastDownloaded,
//   }) async {
//     try {
//       final currentState = await getSyncState();
//
//       final updatedState = SyncStateModel(
//         lastMemory: lastMemory ?? currentState.lastMemory,
//         lastReminder: lastReminder ?? currentState.lastReminder,
//         lastMedia: lastMedia ?? currentState.lastMedia,
//         wakeupTime: wakeupTime ?? currentState.wakeupTime,
//         petId: petId ?? currentState.petId,
//         lastDownloaded: lastDownloaded ?? currentState.lastDownloaded,
//       );
//
//       await saveSyncState(updatedState);
//       log('Sync state updated');
//     } catch (e) {
//       log('Error updating sync state: $e');
//     }
//   }
//
//   static Future<String?> getPetId() async {
//     try {
//       final syncState = await getSyncState();
//       log('Retrieved PetID: ${syncState.petId}');
//       return syncState.petId;
//     } catch (e) {
//       log('Error getting PetID: $e');
//       return null;
//     }
//   }
//
//   static Future<void> savePetThoughtBubble(PetThoughtBubbleModel bubble) async {
//     try {
//       final service = SharedPreferencesService();
//       final userId = await service.getUserId();
//       final petThoughtBubbleKey = _getPetThoughtBubbleKey(userId ?? "");
//       final box = await _getSyncBox();
//       await box.put(petThoughtBubbleKey, jsonEncode(bubble.toJson()));
//       log('Pet thought bubble saved');
//     } catch (e) {
//       log('Error saving pet thought bubble: $e');
//     }
//   }
//
//   static Future<PetThoughtBubbleModel?> getPetThoughtBubble() async {
//     try {
//       final service = SharedPreferencesService();
//       final userId = await service.getUserId();
//       final petThoughtBubbleKey = _getPetThoughtBubbleKey(userId ?? "");
//       final box = await _getSyncBox();
//       final value = box.get(petThoughtBubbleKey);
//       if (value == null) return null;
//       final decoded = jsonDecode(value as String) as Map<String, dynamic>;
//       final bubble = PetThoughtBubbleModel.fromJson(decoded);
//       if (!bubble.hasMessage) return null;
//       return bubble;
//     } catch (e) {
//       log('Error getting pet thought bubble: $e');
//       return null;
//     }
//   }
//
//   static Future<void> saveOnboardingStage(
//     OnboardingStageModel onboardingStage,
//   ) async {
//     try {
//       final service = SharedPreferencesService();
//       final userId = await service.getUserId();
//       final onboardingStageKey = _getOnboardingStageKey(userId ?? "");
//       final box = await _getSyncBox();
//       await box.put(onboardingStageKey, jsonEncode(onboardingStage.toJson()));
//       log('OnboardingStage saved: ${onboardingStage.appStatus}');
//     } catch (e) {
//       log('Error saving OnboardingStage: $e');
//     }
//   }
//
//   static Future<OnboardingStageModel?> getOnboardingStage() async {
//     try {
//       final service = SharedPreferencesService();
//       final userId = await service.getUserId();
//       final onboardingStageKey = _getOnboardingStageKey(userId ?? "");
//       final box = await _getSyncBox();
//       final value = box.get(onboardingStageKey);
//
//       if (value != null) {
//         final decoded = jsonDecode(value as String) as Map<String, dynamic>;
//         final onboardingStage = OnboardingStageModel.fromJson(decoded);
//         log('Retrieved OnboardingStage: ${onboardingStage.appStatus}');
//         return onboardingStage;
//       }
//
//       log('No OnboardingStage found in storage');
//       return null;
//     } catch (e) {
//       log('Error getting OnboardingStage: $e');
//       return null;
//     }
//   }
//
//   static Future<void> clearPetThoughtBubble() async {
//     try {
//       final service = SharedPreferencesService();
//       final userId = await service.getUserId();
//       final petThoughtBubbleKey = _getPetThoughtBubbleKey(userId ?? "");
//       final box = await _getSyncBox();
//
//       await box.delete(petThoughtBubbleKey);
//       log('Pet thought bubble cleared');
//     } catch (e) {
//       log('Error clearing pet thought bubble: $e');
//     }
//   }
// }
