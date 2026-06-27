import 'dart:developer';

import 'package:whiskers_flutter_app/src/models/media_state_model.dart';
import 'package:whiskers_flutter_app/src/models/memory_frame_model.dart';
import 'package:whiskers_flutter_app/src/models/pet_thought_bubble_model.dart';

import 'schedule_reminder_model.dart';

class DataSyncResult {
  final List<MediaStateModel> media;
  final List<MemoryFrameModel> memories;

  final List<ReminderModel> reminders;
  final DateTime? lastMemoryTimestamp;
  final DateTime? lastReminderTimestamp;
  final DateTime? lastMediaTimestamp;
  final String? wakeupTime;
  final String? onboardingStage;
  final OnboardingStageModel? onboardingStageData;
  final String? petId;
  final String? petName;
  final String? petType;
  final String? petGender;
  final String? petBirthday;
  final String? sleepTime;
  final String? voiceCommand;
  final PetThoughtBubbleModel? petThoughtBubble;

  DataSyncResult({
    required this.media,
    required this.memories,
    required this.reminders,
    this.lastMemoryTimestamp,
    this.lastReminderTimestamp,
    this.lastMediaTimestamp,
    this.wakeupTime,
    this.onboardingStage,
    this.onboardingStageData,
    this.petId,
    this.petThoughtBubble,
    this.petName,
    this.petType,
    this.petGender,
    this.petBirthday,
    this.voiceCommand,
    this.sleepTime,
  });

  factory DataSyncResult.fromJson(Map<String, dynamic> json) {
    log('Parsing DataSyncResult from JSON');
    log('JSON keys: ${json.keys.toList()}');

    Map<String, dynamic> dataJson = json;

    if (json.containsKey('data') && json['data'] != null) {
      log('Found "data" wrapper in response');
      dataJson = json['data'] as Map<String, dynamic>;
      log('Actual data keys: ${dataJson.keys.toList()}');
    }

    final mediaList = <MediaStateModel>[];

    if (dataJson['Media'] != null && dataJson['Media'] is List) {
      final mediaJsonList = dataJson['Media'] as List;
      log('Media list found with ${mediaJsonList.length} items');

      for (var i = 0; i < mediaJsonList.length; i++) {
        try {
          final item = mediaJsonList[i] as Map<String, dynamic>;
          log(
            'Parsing media item $i: url=${item['url']}, key=${item['key']}, type=${item['type']}, action=${item['action']}',
          );
          final mediaItem = MediaStateModel(
            key: item['key'] as String,
            type: item['type'] as String,
            action: item['action'] as String,
            downloadedAssetPath: item['url'] as String,
            downloadedAt: DateTime.now(),
            isDownloaded: false,
          );
          // https://res.cloudinary.com/dpzh17suy/image/upload/v1766668139/ezgif-8232053f663880e6_mfl79b.webp
          mediaList.add(mediaItem);
          log('Successfully parsed media item $i');
        } catch (e) {
          log('Error parsing media item $i: $e');
        }
      }
    } else {
      log('No Media list in response or Media is not a List');
    }

    final reminderList = <ReminderModel>[];
    if (dataJson['Reminders'] != null && dataJson['Reminders'] is List) {
      final reminderJsonList = dataJson['Reminders'] as List;
      log('Reminders list found with ${reminderJsonList.length} items');

      for (var i = 0; i < reminderJsonList.length; i++) {
        try {
          final item = reminderJsonList[i] as Map<String, dynamic>;
          log(
            'Parsing reminder item $i: ${item['ReminderID']} - ${item['Title']}',
          );

          final reminder = ReminderModel.fromJson(item);
          reminderList.add(reminder);
          log('Successfully parsed reminder item $i');
        } catch (e) {
          log('Error parsing reminder item $i: $e');
        }
      }
    } else {
      log(
        'No Reminders list in response or Reminders is not a List. Reminders value: ${dataJson['Reminders']}',
      );
    }

    final memoryList = <MemoryFrameModel>[];
    if (dataJson['Memories'] != null && dataJson['Memories'] is List) {
      final memoryJsonList = dataJson['Memories'] as List;
      log('Memories list found with ${memoryJsonList.length} items');

      for (var i = 0; i < memoryJsonList.length; i++) {
        try {
          final item = memoryJsonList[i] as Map<String, dynamic>;
          log(
            'Parsing memory item $i: ${item['MemoryID']} - ${item['Caption']}',
          );
          final memory = MemoryFrameModel.fromJson(item);
          memoryList.add(memory);
          log('Successfully parsed memory item $i');
        } catch (e) {
          log('Error parsing memory item $i: $e');
        }
      }
    } else {
      log(
        'No Memories list in response or Memories is not a List. Memories value: ${dataJson['Memories']}',
      );
    }

    final lastMemory = dataJson['LastMemory'] != null
        ? DateTime.tryParse(dataJson['LastMemory'] as String)
        : null;
    final lastReminder = dataJson['LastReminder'] != null
        ? DateTime.tryParse(dataJson['LastReminder'] as String)
        : null;
    final lastMedia = dataJson['LastMedia'] != null
        ? DateTime.tryParse(dataJson['LastMedia'] as String)
        : null;

    String? onboardingStage;
    OnboardingStageModel? onboardingStageData;

    if (dataJson.containsKey("OnboardingStage") &&
        dataJson['OnboardingStage'] != null) {
      try {
        onboardingStageData = OnboardingStageModel.fromJson(
          dataJson['OnboardingStage'] as Map<String, dynamic>,
        );
        onboardingStage = onboardingStageData.appStatus;
        log('Parsed OnboardingStage: ${onboardingStageData.toJson()}');
      } catch (e) {
        log('Error parsing OnboardingStage: $e');
        onboardingStage = dataJson['OnboardingStage']['AppStatus'] as String?;
      }
    }

    final petId =
    dataJson['PetStatus'] != null && dataJson['PetStatus']['PetID'] != null
        ? dataJson['PetStatus']['PetID'] as String?
        : null;

    final wakeupTime = dataJson['WakeupTime'] as String?;
    final sleepTime = dataJson['SleepTime'] as String?;

    String? petName;
    String? petType;
    String? petGender;
    String? petBirthday;

    if (dataJson['PetStatus'] != null && dataJson['PetStatus'] is Map) {
      final petJson = dataJson['PetStatus'] as Map<String, dynamic>;
      petName = petJson['Name'] as String?;
      petType = petJson['Type'] as String?;
      petGender = petJson['Gender'] as String?;
      petBirthday = petJson['Birthday'] as String?;
    }

    PetThoughtBubbleModel? thoughtBubble;
    if (dataJson['PetThoughtBubble'] is Map<String, dynamic>) {
      try {
        thoughtBubble = PetThoughtBubbleModel.fromJson(
          dataJson['PetThoughtBubble'] as Map<String, dynamic>,
        );
        log(
          'Parsed thought bubble: message=${thoughtBubble.message}, type=${thoughtBubble.type}, action=${thoughtBubble.action}',
        );
      } catch (e) {
        log('Error parsing PetThoughtBubble: $e');
      }
    } else {
      log('No PetThoughtBubble data in response or invalid format');
    }

    final voiceCommand = dataJson['VoiceCommand'] as String?;

    log('Parsed DataSyncResult:');
    log('  - Media count: ${mediaList.length}');
    log('  - Reminders count: ${reminderList.length}');
    log('  - Memories count: ${memoryList.length}');
    log('  - LastMemory: $lastMemory');
    log('  - LastReminder: $lastReminder');
    log('  - LastMedia: $lastMedia');
    log('  - WakeupTime: $wakeupTime');
    log('  - PetID: $petId');
    log('  - SleepTime: $sleepTime');
    log('  - VoiceCommand: $voiceCommand');
    log(
      '  - ThoughtBubble: ${thoughtBubble != null ? thoughtBubble.toJson() : 'none'}',
    );

    return DataSyncResult(
      media: mediaList,
      memories: memoryList,
      reminders: reminderList,
      lastMemoryTimestamp: lastMemory,
      lastReminderTimestamp: lastReminder,
      lastMediaTimestamp: lastMedia,
      onboardingStage: onboardingStage,
      onboardingStageData: onboardingStageData,
      wakeupTime: wakeupTime,
      petId: petId,
      petName: petName,
      petType: petType,
      petGender: petGender,
      petBirthday: petBirthday,
      petThoughtBubble: thoughtBubble,
      voiceCommand: voiceCommand,
      sleepTime: sleepTime,
    );
  }
}

class OnboardingStageModel {
  final String appStatus;
  final List<MediaStatusItem> mediaStatus;

  OnboardingStageModel({required this.appStatus, required this.mediaStatus});

  factory OnboardingStageModel.fromJson(Map<String, dynamic> json) {
    final mediaStatusList = <MediaStatusItem>[];

    if (json['MediaStatus'] != null && json['MediaStatus'] is List) {
      for (var item in json['MediaStatus'] as List) {
        mediaStatusList.add(
          MediaStatusItem.fromJson(item as Map<String, dynamic>),
        );
      }
    }

    return OnboardingStageModel(
      appStatus: json['AppStatus'] as String? ?? '',
      mediaStatus: mediaStatusList,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'AppStatus': appStatus,
      'MediaStatus': mediaStatus.map((item) => item.toJson()).toList(),
    };
  }
}

class MediaStatusItem {
  final String stage;
  final String progress;

  MediaStatusItem({required this.stage, required this.progress});

  factory MediaStatusItem.fromJson(Map<String, dynamic> json) {
    return MediaStatusItem(
      stage: json['stage'] as String? ?? '',
      progress: json['progress'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {'stage': stage, 'progress': progress};
  }
}