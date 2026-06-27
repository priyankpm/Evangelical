import 'dart:convert';
import 'dart:developer';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:whiskers_flutter_app/src/exceptions/server_error_exception.dart';
import 'package:whiskers_flutter_app/src/models/data_sync_result.dart';
import 'package:whiskers_flutter_app/src/models/food_state_model.dart';
import 'package:whiskers_flutter_app/src/models/media_state_model.dart';
import 'package:whiskers_flutter_app/src/models/memory_frame_model.dart';
import 'package:whiskers_flutter_app/src/models/schedule_reminder_model.dart';
import 'package:whiskers_flutter_app/src/provider.dart';
import 'package:whiskers_flutter_app/src/services/http_service.dart';
import 'package:whiskers_flutter_app/src/services/supabase_service.dart';
import 'package:whiskers_flutter_app/src/viewmodel/data_sync/media_download_service.dart';
import 'package:whiskers_flutter_app/src/viewmodel/data_sync/media_storage.dart';
import 'package:whiskers_flutter_app/src/viewmodel/food_model/food_storage.dart';
import 'package:whiskers_flutter_app/src/viewmodel/home_screen/home_viewmodel.dart';
import 'package:whiskers_flutter_app/src/viewmodel/schedule_screen/schedule_storage.dart';
import 'package:whiskers_flutter_app/src/viewmodel/video/gif_controller.dart';
import 'package:whiskers_flutter_app/src/viewmodel/video/memory_frame_storage.dart';

import '../../common_utility/common_utility.dart';

class DataSyncService {
  final MediaDownloadService _downloadService = MediaDownloadService();

  Future<DataSyncResult?> syncData(
    BuildContext context,
    WidgetRef ref, {
    bool? isMediaNotAvailable,
    Function(int downloaded, int total)? onDownloadProgress,
  }) async {
    final supabaseService = ref.read(supabaseServiceProvider);
    try {
      final syncState = await MediaStorage.getSyncState();
      final allMedia = await MediaStorage.getAllMedia();

      log("allMedia :::::::>>>>>>>>>>$allMedia");

      final requestBody = syncState.toJson();
      requestBody.remove("WakeupTime");
      requestBody.remove("PetID");
      /*List<MediaStateModel> downloadMediaList = allMedia
          .where((item) => item.isDownloaded)
          .toList();
      List<String> lastDownloadKeyList = downloadMediaList
          .map((item) => item.key)
          .toList();
      requestBody.addEntries([
        MapEntry<String, dynamic>('LastDownloaded', lastDownloadKeyList),
      ]);
      final sharedPreferencesService = ref.read(
        sharedPreferencesServiceProvider,
      );
      final token = await sharedPreferencesService.getAccessToken();
      log("TOKEN::::::::TOKEN::::::::::$token");
      log("requestBody::::::::requestBody::::::::::${jsonEncode(requestBody)}");
      if (isMediaNotAvailable == true || downloadMediaList.isEmpty) {
        requestBody["LastMedia"] = "1970-01-01 00:00:00.000000+00";
      }*/
      if (isMediaNotAvailable == true) {
        requestBody["LastMedia"] = "1970-01-01 00:00:00.000000+00";
      }
      final response = await supabaseService.post(
        context,
        functionName: 'data-sync',
        body: requestBody,
        // body: {
        //   "LastMedia": "1970-01-01 00:00:00.000000+00",
        //   "LastReminder": "1970-01-01 00:00:00.000000+00",
        //   "LastMemory": "1970-01-01 00:00:00.000000+00",
        //   "LastDownloaded": []
        // },
      );

      if (response == null) {
        log(
          '❌ Sync API returned null response - this usually means a server error occurred',
        );
        log('Check server logs for the actual error');

        // Try to navigate to login to force re-auth
        try {
          ref
              .read(navigationServiceProvider)
              .pushReplacementNamed(RoutePaths.loginScreen);
        } catch (e) {
          log('Error navigating after null response: $e');
        }

        return null;
      }
      log('response::::::$response');
      final syncResult = DataSyncResult.fromJson(response);

      final prefsService = ref.read(sharedPreferencesServiceProvider);

      prefsService.setPetType(syncResult.petType ?? "");
      prefsService.setPetGender(syncResult.petGender ?? "");
      prefsService.setPetName(syncResult.petName ?? "");
      prefsService.setSleepTime(syncResult.sleepTime ?? "");

      if (syncResult.onboardingStageData != null) {
        await MediaStorage.saveOnboardingStage(syncResult.onboardingStageData!);
      }
      await prefsService.setLastOpenFlow(syncResult.onboardingStage ?? "");
      if (syncResult.onboardingStage == "No Data") {
        final prefsService = ref.read(sharedPreferencesServiceProvider);
        await prefsService.getOnboardingState().then((state) async {
          if (state == null || state.isEmpty) {
            ref
                .read(navigationServiceProvider)
                .pushReplacementNamed(RoutePaths.selectPetScreen);
          } else if (state == "on-1") {
            ref
                .read(navigationServiceProvider)
                .pushReplacementNamed(RoutePaths.petNameScreen, args: true);
          } else if (state == "on-2") {
            ref
                .read(navigationServiceProvider)
                .pushReplacementNamed(
                  RoutePaths.petBirthdayScreen,
                  args: true,
                );
          } else if (state == "on-3") {
            ref
                .read(navigationServiceProvider)
                .pushReplacementNamed(RoutePaths.petGenderScreen, args: true);
          } else if (state == "on-4") {
            ref
                .read(navigationServiceProvider)
                .pushReplacementNamed(
                  RoutePaths.petImageUploadScreen,
                  args: true,
                );
          } else if (state == "on-5") {
            ref
                .read(navigationServiceProvider)
                .pushReplacementNamed(
                  RoutePaths.uploadHouseImagesScreen,
                  args: true,
                );
          } else if (state == "on-6") {
            ref
                .read(navigationServiceProvider)
                .pushReplacementNamed(
                  RoutePaths.portraitConfirmScreen,
                  args: true,
                );
          } else if (state == "on-7") {
            ref
                .read(navigationServiceProvider)
                .pushReplacementNamed(
                  RoutePaths.describeYourSelfScreen,
                  args: true,
                );
          } else if (state == "on-8") {
            ref
                .read(navigationServiceProvider)
                .pushReplacementNamed(
                  RoutePaths.onboardingPetPersonalityScreen,
                  args: true,
                );
          } else if (state == "on-9") {
            ref
                .read(navigationServiceProvider)
                .pushReplacementNamed(
                  RoutePaths.onboardingPetPersonalityScreen,
                  args: true,
                );
          } else {
            print("HELLO THIS IS THE STATE OF NAVIGATION $state");
          }
        });

        return null;
      }
      final exists = await _checkStage1CompleteOrNot();
      if (exists == true) {
        if (syncResult.reminders.isNotEmpty) {
          await _processReminders(syncResult.reminders);
        }

        if (syncResult.memories.isNotEmpty) {
          await _processMemories(syncResult.memories);
        }
        if (syncResult.media.isNotEmpty) {
          await _processMediaItems(
            syncResult.media,
            onDownloadProgress: onDownloadProgress,
          );
        }
        await _updateSyncState(syncResult);

        final httpService = ref.read(httpServiceProvider);
        final response = await httpService.get('/pet/${syncResult.petId}');
        final responseData = json.decode(response.body);
        if (responseData != null) {
          if (responseData['data'] != null) {
            final data = responseData['data']['FoodStatus'];
            if (data != null) {
              var states = await FoodStorage.getFoodStates();
              if (states.isEmpty) {
                await getOrCreateFoodStates(data);
              }
            }
          }
        }
        await ref
            .read(petThoughtBubbleControllerProvider.notifier)
            .updateFromSync(syncResult.petThoughtBubble);
        // try {
        //   await ref.read(videoControllerProvider.notifier).refreshDynamicMedia();
        //   await ref.read(emotionVideoProvider.notifier).refresh();
        //   await ref.read(mediaViewModelProvider.notifier).refresh();
        //   log('✅ View models refreshed after data sync');
        // } catch (e) {
        //   log('⚠️ Error refreshing view models after sync: $e');
        // }
      }

      log('Data sync completed successfully');
      return syncResult;
    } on ServerErrorException catch (e) {
      log('Server error during data sync: $e');

      // Check if error is due to missing user record in database
      final errorMessage = e.message.toLowerCase();
      if (e.statusCode == 500 &&
          (errorMessage.contains('foreign key constraint') ||
              errorMessage.contains('user_id') ||
              errorMessage.contains('user not found'))) {
        log('❌ User record missing in database - forcing logout and re-login');

        try {
          // Clear auth session
          await Supabase.instance.client.auth.signOut();
          log('Session cleared - user signed out');
        } catch (signOutError) {
          log('Error signing out: $signOutError');
        }

        // Navigate to login screen
        try {
          ref
              .read(navigationServiceProvider)
              .pushReplacementNamed(RoutePaths.loginScreen);
        } catch (navError) {
          log('Error navigating to login: $navError');
        }

        return null;
      }

      rethrow;
    } catch (e) {
      log('Error during data sync: $e');
      return null;
    }
  }

  Future<void> getOrCreateFoodStates(List<dynamic> serverData) async {
    try {
      log('No food states found, inserting server data');
      for (var item in serverData) {
        final model = FoodStateModel.fromJson(item as Map<String, dynamic>);
        await FoodStorage.saveFoodState(model);
      }
    } catch (e) {
      log('Error in getOrCreateFoodStates: $e');
    }
  }

  Future<bool> _checkStage1CompleteOrNot() async {
    try {
      final onboardingData = await MediaStorage.getOnboardingStage();
      final stage1 = onboardingData?.mediaStatus.firstWhere(
        (item) => item.stage == 'stage-1',
        orElse: () => MediaStatusItem(stage: '', progress: ''),
      );
      return stage1?.progress.toLowerCase() == 'complete';
    } catch (e) {
      return false;
    }
  }

  /// Process and download media items - all downloads start simultaneously
  Future<void> _processMediaItems(
    List<MediaStateModel> mediaItems, {
    Function(int downloaded, int total)? onDownloadProgress,
  }) async {
    try {
      log('mediaItems::::::::::::${jsonEncode(mediaItems)}');
      log('Processing ${mediaItems.length} media items');

      final totalCount = mediaItems.length;
      int downloadedCount = 0;

      // Report initial progress
      onDownloadProgress?.call(0, totalCount);

      // Process downloads sequentially to avoid overwhelming the system
      // and ensure proper state management
      for (var media in mediaItems) {
        try {
          // Check if media with same action exists
          final existingMedia = await MediaStorage.getMediaByAction(
            media.action,
          );

          if (existingMedia != null &&
              !existingMedia.downloadedAssetPath.startsWith('assets/')) {
            log(
              'Found existing downloaded media for action "${media.action}": ${existingMedia.key}',
            );

            // Only delete and re-download if the key is different
            if (existingMedia.key != media.key) {
              log('New media key detected, deleting old media');
              await MediaStorage.deleteMedia(existingMedia.key);
            } else {
              // Same media already exists and is downloaded, skip
              log('Same media already exists and is downloaded, skipping');
              downloadedCount++;
              onDownloadProgress?.call(downloadedCount, totalCount);
              continue;
            }
          }

          final url = media.downloadedAssetPath;
          log('Downloading from URL: $url');

          // Save media in "downloading" state first
          final downloadingMedia = media.copyWith(
            downloadedAssetPath: '',
            isDownloaded: false,
          );
          await MediaStorage.saveMedia(downloadingMedia);

          // Attempt download
          final localPath = await _downloadService.downloadMedia(
            url: url,
            key: media.key,
            type: media.type,
          );

          log('localPath for ${media.key}: $localPath');

          if (localPath != null) {
            final file = File(localPath);
            if (await file.exists()) {
              final downloadedMedia = media.copyWith(
                downloadedAssetPath: localPath,
                isDownloaded: true,
                downloadedAt: DateTime.now(),
              );
              await MediaStorage.saveMedia(downloadedMedia);
              log('Media downloaded and saved: ${media.key}');
            } else {
              log('Downloaded file not found at path: $localPath');
              final failedMedia = media.copyWith(
                downloadedAssetPath: '',
                isDownloaded: false,
              );
              await MediaStorage.saveMedia(failedMedia);
            }
          } else {
            final failedMedia = media.copyWith(
              downloadedAssetPath: '',
              isDownloaded: false,
            );
            await MediaStorage.saveMedia(failedMedia);
            log('Media download failed: ${media.key}');
          }
          downloadedCount++;
          onDownloadProgress?.call(downloadedCount, totalCount);
          await Future.delayed(const Duration(milliseconds: 100));
        } on ServerErrorException catch (e) {
          log('Server error processing media item ${media.key}: $e');
          rethrow;
        } catch (e) {
          log('Error processing media item ${media.key}: $e');
          final failedMedia = media.copyWith(
            downloadedAssetPath: '',
            isDownloaded: false,
          );
          await MediaStorage.saveMedia(failedMedia);
          downloadedCount++;
          onDownloadProgress?.call(downloadedCount, totalCount);
        }
      }
      log(
        'Finished processing media items: $downloadedCount processed out of $totalCount',
      );
    } on ServerErrorException catch (e) {
      log('Server error in _processMediaItems: $e');
      rethrow;
    } catch (e) {
      log('Error processing media items: $e');
    }
  }

  // Future<void> _processMediaItems(
  //     List<MediaStateModel> mediaItems, {
  //       Function(int downloaded, int total)? onDownloadProgress,
  //     }) async {
  //   try {
  //     log('mediaItems::::::::::::${jsonEncode(mediaItems)}');
  //     log('Processing ${mediaItems.length} media items');
  //
  //     final totalCount = mediaItems.length;
  //     int downloadedCount = 0;
  //
  //     // Report initial progress
  //     onDownloadProgress?.call(0, totalCount);
  //
  //     // Start all downloads simultaneously
  //     final downloadFutures = mediaItems.map((media) async {
  //       try {
  //         final existingMedia = await MediaStorage.getMediaByAction(
  //           media.action,
  //         );
  //         if (existingMedia != null) {
  //           log(
  //             'Found existing media for action "${media.action}": ${existingMedia.key}',
  //           );
  //           await MediaStorage.deleteMedia(existingMedia.key);
  //           log('Deleted old media for action "${media.action}"');
  //         }
  //
  //         final url = media.downloadedAssetPath;
  //         final downloadUrl = url;
  //         log('Downloading from URL: $downloadUrl');
  //
  //         final localPath = await _downloadService.downloadMedia(
  //           url: downloadUrl,
  //           key: media.key,
  //           type: media.type,
  //         );
  //
  //         log('localPath for ${media.key}: $localPath');
  //
  //         if (localPath != null) {
  //           final downloadedMedia = media.copyWith(
  //             downloadedAssetPath: localPath,
  //             isDownloaded: true,
  //             downloadedAt: DateTime.now(),
  //           );
  //           await MediaStorage.saveMedia(downloadedMedia);
  //           log('Media downloaded and saved: ${media.key}');
  //
  //           // Update progress after each download completes
  //           downloadedCount++;
  //           onDownloadProgress?.call(downloadedCount, totalCount);
  //
  //           return true;
  //         } else {
  //           final failedMedia = media.copyWith(
  //             downloadedAssetPath: '',
  //             isDownloaded: false,
  //           );
  //           await MediaStorage.saveMedia(failedMedia);
  //           log('Media info saved (download failed): ${media.key}');
  //           return false;
  //         }
  //       } catch (e) {
  //         log('Error processing media item ${media.key}: $e');
  //         // Save failed media state
  //         final failedMedia = media.copyWith(
  //           downloadedAssetPath: '',
  //           isDownloaded: false,
  //         );
  //         await MediaStorage.saveMedia(failedMedia);
  //         return false;
  //       }
  //     }).toList();
  //
  //     // Wait for all downloads to complete
  //     final results = await Future.wait(downloadFutures);
  //     final successCount = results.where((success) => success).length;
  //
  //     log(
  //       'Finished processing media items: $successCount succeeded out of $totalCount',
  //     );
  //   } catch (e) {
  //     log('Error processing media items: $e');
  //   }
  // }

  Future<void> _processReminders(List<ReminderModel> reminders) async {
    try {
      log('Processing ${reminders.length} reminders from API');

      final existingReminders = await ReminderStorage.getReminders();
      final existingIds = existingReminders.map((r) => r.id).toSet();

      for (var reminder in reminders) {
        if (existingIds.contains(reminder.id)) {
          log(
            'Skipping duplicate reminder: ${reminder.id} - ${reminder.title}',
          );
          continue;
        }

        await ReminderStorage.saveReminder(reminder);
        log('Saved new reminder from API: ${reminder.id} - ${reminder.title}');
      }

      log('Finished processing reminders');
    } catch (e) {
      log('Error processing reminders: $e');
    }
  }

  Future<void> _processMemories(List<MemoryFrameModel> memories) async {
    try {
      log('Processing ${memories.length} memories from API');

      final existingMemories = await MemoryFrameStorage.getFrames();
      final existingIds = existingMemories.map((m) => m.id).toSet();

      for (var memory in memories) {
        if (existingIds.contains(memory.id)) {
          log('Skipping duplicate memory: ${memory.id} - ${memory.title}');
          continue;
        }
        await MemoryFrameStorage.saveFrame(memory);
        log('Saved new memory from API: ${memory.id} - ${memory.title}');
      }

      log('Finished processing memories');
    } catch (e) {
      log('Error processing memories: $e');
    }
  }

  Future<void> _updateSyncState(DataSyncResult syncResult) async {
    try {
      final currentState = await MediaStorage.getSyncState();
      log('Updating sync state from: $currentState');

      DateTime newLastMemory = currentState.lastMemory;
      DateTime newLastReminder = currentState.lastReminder;
      DateTime newLastMedia = currentState.lastMedia;
      String? newWakeupTime = currentState.wakeupTime;
      String? newPetId = currentState.petId;

      newLastMemory = syncResult.lastMemoryTimestamp ?? currentState.lastMemory;

      // if (syncResult.lastMemoryTimestamp != null) {
      //   if (syncResult.lastMemoryTimestamp!.isAfter(currentState.lastMemory)) {
      //     newLastMemory = syncResult.lastMemoryTimestamp!;
      //     log('Updated lastMemory to: $newLastMemory');
      //   }
      // }

      newLastReminder =
          syncResult.lastReminderTimestamp ?? currentState.lastReminder;

      // if (syncResult.lastReminderTimestamp != null) {
      //   if (syncResult.lastReminderTimestamp!.isAfter(
      //     currentState.lastReminder,
      //   )) {
      //     newLastReminder = syncResult.lastReminderTimestamp!;
      //     log('Updated lastReminder to: $newLastReminder');
      //   }
      // }

      newLastMedia = syncResult.lastMediaTimestamp ?? currentState.lastMedia;

      // if (syncResult.media.isNotEmpty) {
      //   final latestMediaTime = syncResult.media
      //       .map((m) => m.downloadedAt)
      //       .reduce((a, b) => a.isAfter(b) ? a : b);
      //
      //   if (latestMediaTime.isAfter(currentState.lastMedia)) {
      //     newLastMedia = latestMediaTime;
      //     log('Updated lastMedia to latest media time: $newLastMedia');
      //   }
      // } else if (syncResult.lastMediaTimestamp != null) {
      //   if (syncResult.lastMediaTimestamp!.isAfter(currentState.lastMedia)) {
      //     newLastMedia = syncResult.lastMediaTimestamp!;
      //     log('No media but using API LastMedia timestamp: $newLastMedia');
      //   }
      // } else {
      //   final initialDate = DateTime.parse('1970-01-01 00:00:00.000000+00:00');
      //   if (currentState.lastMedia.isAtSameMomentAs(initialDate)) {
      //     newLastMedia = DateTime.now();
      //     log('Initial sync with no media - using current time: $newLastMedia');
      //   } else {
      //     log('No media and no API timestamp - keeping existing lastMedia');
      //   }
      // }

      if (syncResult.wakeupTime != null && syncResult.wakeupTime!.isNotEmpty) {
        newWakeupTime = syncResult.wakeupTime;
        log('Updated wakeupTime to: $newWakeupTime');
      } else {
        log('No WakeupTime in sync result - keeping existing: $newWakeupTime');
      }

      if (syncResult.petId != null && syncResult.petId!.isNotEmpty) {
        newPetId = syncResult.petId;
        log('Updated petId to: $newPetId');
      } else {
        log('No PetID in sync result - keeping existing: $newPetId');
      }

      final allMedia = await MediaStorage.getAllMedia();
      final downloadedKeys = allMedia
          .where((m) => m.isDownloaded && m.downloadedAssetPath.isNotEmpty)
          .map((m) => m.key)
          .toList();

      // final downloadedKeys = syncResult.media
      //     .where((m) => m.isDownloaded)
      //     .map((m) => m.key)
      //     .toList();

      await MediaStorage.updateSyncState(
        lastMemory: newLastMemory,
        lastReminder: newLastReminder,
        lastMedia: newLastMedia,
        wakeupTime: newWakeupTime,
        petId: newPetId,
        lastDownloaded: downloadedKeys,
      );

      log('Sync state updated successfully');
      log('  - LastMemory: $newLastMemory');
      log('  - LastReminder: $newLastReminder');
      log('  - LastMedia: $newLastMedia');
      log('  - WakeupTime: $newWakeupTime');
      log('  - PetID: $newPetId');
      log('  - Downloaded keys: ${downloadedKeys.length}');
    } catch (e) {
      log('Error updating sync state: $e');
    }
  }
  Future<bool> areAllAssetsReady() async {
    return await MediaStorage.verifyAllMediaExist();
  }
}
