import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:flutter/foundation.dart';

part 'user_model.freezed.dart';

@freezed
abstract class UserModel with _$UserModel {
  const factory UserModel({
    String? userId,
    String? name,
    String? deviceToken,
    String? birthday,
    int? videoCredits,
    int? imageCredits,
    String? emailId,
    String? phoneNumber,
    int? interruptionsPerDay,
    String? subscriptionType,
    String? onboardingStage,
    List<String>? personalityTags,
    String? gender,
    String? role,
    int? subscriptionLevel,
    String? accountStatus,
    String? voiceCommand,
    @Default(false) bool loading,
    @Default(false) bool updateLoading,
  }) = _UserModel;

  const UserModel._();

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final data = json["data"] ?? json;
    return UserModel(
      userId: data["UserID"] as String?,
      name: data["Name"] as String?,
      deviceToken: data["DeviceToken"] as String?,
      birthday: data["Birthday"] as String?,
      videoCredits: data["VideoCredits"] as int?,
      imageCredits: data["ImageCredits"] as int?,
      emailId: data["EmailID"] as String?,
      phoneNumber: data["PhoneNumber"] as String?,
      interruptionsPerDay: data["InterruptionsPerDay"] as int?,
      subscriptionType: data["SubscriptionType"] as String?,
      onboardingStage: data["OnboardingStage"] as String?,
      personalityTags: (data["personality_tags"] as List<dynamic>?)
          ?.map((e) => e.toString())
          .toList(),
      gender: data["Gender"] as String?,
      role: data["Role"] as String?,
      subscriptionLevel: data["SubscriptionLevel"] as int?,
      accountStatus: data["AccountStatus"] as String?,
      voiceCommand: data["VoiceCommand"] as String?,
      loading: data["Loading"] as bool? ?? false,
      updateLoading: data["UpdateLoading"] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      "UserID": userId,
      "Name": name,
      "DeviceToken": deviceToken,
      "Birthday": birthday,
      "VideoCredits": videoCredits,
      "ImageCredits": imageCredits,
      "EmailID": emailId,
      "PhoneNumber": phoneNumber,
      "InterruptionsPerDay": interruptionsPerDay,
      "SubscriptionType": subscriptionType,
      "OnboardingStage": onboardingStage,
      "personality_tags": personalityTags,
      "Gender": gender,
      "Role": role,
      "SubscriptionLevel": subscriptionLevel,
      "AccountStatus": accountStatus,
      "VoiceCommand": voiceCommand,
      "Loading": loading,
      "UpdateLoading": updateLoading,
    };
  }

  Map<String, dynamic> toApiJson() {
    return {
      "Name": name,
      "DeviceToken": deviceToken,
      "Birthday": birthday,
      "VideoCredits": videoCredits,
      "ImageCredits": imageCredits,
      "EmailID": emailId,
      "PhoneNumber": phoneNumber,
      "InterruptionsPerDay": interruptionsPerDay,
      "SubscriptionType": subscriptionType,
      "OnboardingStage": onboardingStage,
      "personality_tags": personalityTags,
      "Gender": gender,
      "Role": role,
      "SubscriptionLevel": subscriptionLevel,
      "AccountStatus": accountStatus,
      "VoiceCommand": voiceCommand,
    };
  }
}