import 'package:freezed_annotation/freezed_annotation.dart';
part 'achievement_model.freezed.dart';

@freezed
abstract class AchievementModel with _$AchievementModel {
  const factory AchievementModel({
    int? id,
    String? userId,
    int? achievementId,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? shownAt,
    AchievementData? achievementData,
  }) = _AchievementModel;

  const AchievementModel._();

  factory AchievementModel.fromJson(Map<String, dynamic> json) {
    return AchievementModel(
      id: json['id'] as int?,
      userId: json['user_id'] as String?,
      achievementId: json['achievement_id'] as int?,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'])
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'])
          : null,
      shownAt: json['shown_at'] != null
          ? DateTime.tryParse(json['shown_at'])
          : null,
      achievementData: json['acheivement_data'] != null
          ? AchievementData.fromJson(json['acheivement_data'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'achievement_id': achievementId,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
      'shown_at': shownAt?.toIso8601String(),
      'acheivement_data': achievementData?.toJson(),
    };
  }
}

@freezed
abstract class AchievementData with _$AchievementData {
  const factory AchievementData({
    int? id,
    DateTime? createdAt,
    String? name,
    String? iconUrl,
    bool? active,
    int? metricFeed,
    int? metricSleep,
    int? metricAppOpen,
    int? metricPet,
    int? metricChat,
    int? metricReminders,
    int? metricMemories,
    int? metricDaysActive,
    int? metricStreak,
    String? forTask,
  }) = _AchievementData;

  const AchievementData._();

  factory AchievementData.fromJson(Map<String, dynamic> json) {
    return AchievementData(
      id: json['id'] as int?,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'])
          : null,
      name: json['name'] as String?,
      iconUrl: json['icon_url'] as String?,
      active: json['active'] as bool?,
      metricFeed: json['metric_feed'] as int?,
      metricSleep: json['metric_sleep'] as int?,
      metricAppOpen: json['metric_app_open'] as int?,
      metricPet: json['metric_pet'] as int?,
      metricChat: json['metric_chat'] as int?,
      metricReminders: json['metric_reminders'] as int?,
      metricMemories: json['metric_memories'] as int?,
      metricDaysActive: json['metric_days_active'] as int?,
      metricStreak: json['metric_streak'] as int?,
      forTask: json['for_task'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'created_at': createdAt?.toIso8601String(),
      'name': name,
      'icon_url': iconUrl,
      'active': active,
      'metric_feed': metricFeed,
      'metric_sleep': metricSleep,
      'metric_app_open': metricAppOpen,
      'metric_pet': metricPet,
      'metric_chat': metricChat,
      'metric_reminders': metricReminders,
      'metric_memories': metricMemories,
      'metric_days_active': metricDaysActive,
      'metric_streak': metricStreak,
      'for_task': forTask,
    };
  }
}
