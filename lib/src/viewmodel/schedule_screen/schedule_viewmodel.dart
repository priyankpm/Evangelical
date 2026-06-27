import 'dart:developer';

import 'package:flutter/cupertino.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:whiskers_flutter_app/src/provider.dart';
import 'package:whiskers_flutter_app/src/services/reminder_notification_service.dart';
import 'package:whiskers_flutter_app/src/services/supabase_service.dart';
import 'package:whiskers_flutter_app/src/viewmodel/schedule_screen/schedule_storage.dart';

import '../../models/schedule_model.dart';
import '../../models/schedule_reminder_model.dart';

class ScheduleNotifier extends StateNotifier<ScheduleModel> {
  ScheduleNotifier(this.ref) : super(ScheduleModel()) {
    init();
  }

  final Ref ref;

  Future<void> init() async {
    if (!mounted) return;

    try {
      state = state.copyWith(loading: true, errorMessage: null);

      final userReminders = await ReminderStorage.getUserReminders();
      final petReminders = await ReminderStorage.getPetReminders();

      if (!mounted) return;

      state = state.copyWith(
        yourReminder: userReminders,
        petReminder: petReminders,
        loading: false,
      );
    } catch (e) {
      if (!mounted) return;

      state = state.copyWith(
        loading: false,
        errorMessage: 'Error loading reminders: $e',
      );
    }
  }

  String _formatTime(String hour, String minute, bool isAM) {
    final int hour24 = isAM
        ? (int.parse(hour) % 12)
        : ((int.parse(hour) % 12) + 12);

    // Format hour and minute into 2-digit string
    final String formattedHour = hour24.toString().padLeft(2, '0');
    final String formattedMinute = minute.toString().padLeft(2, '0');

    // Always seconds as 00, timezone as +05:30
    return "$formattedHour:$formattedMinute:00+05:30";
  }

  String? _validateTimeInputs(
    String title,
    String hour,
    bool isAm,
    String minute, {
    DateTime? reminderDate,
    bool isUserReminder = false,
  }) {
    if (title.isEmpty) {
      return 'Title cannot be empty';
    }
    if (hour.isEmpty || minute.isEmpty) {
      return 'Please enter time';
    }
    final hourInt = int.tryParse(hour);
    final minuteInt = int.tryParse(minute);

    if (hourInt == null || hourInt < 1 || hourInt > 12) {
      return 'Hour must be between 1-12';
    }
    if (minuteInt == null || minuteInt < 0 || minuteInt > 59) {
      return 'Minute must be between 0-59';
    }

    if (isUserReminder && reminderDate == null) {
      return 'Please select a date for your reminder';
    }

    if (isUserReminder && reminderDate != null) {
      int hour24 = hourInt;
      if (!isAm && hour24 != 12) {
        hour24 += 12;
      } else if (isAm && hour24 == 12) {
        hour24 = 0;
      }

      final selectedDateTime = DateTime(
        reminderDate.year,
        reminderDate.month,
        reminderDate.day,
        hour24,
        minuteInt,
      );

      if (selectedDateTime.isBefore(DateTime.now())) {
        return 'Please select a future date and time';
      }
    }

    return null;
  }

  Future<bool> addReminder(
    String title,
    String hour,
    String minute,
    bool isAM,
    BuildContext context, {
    String? reminderFor,
    DateTime? reminderDate, // NEW: Added date parameter
  }) async {
    try {
      final reminderType = state.selectedTab == 0
          ? ReminderType.user
          : ReminderType.pet;

      final isUserReminder = reminderType == ReminderType.user;
      final isPetReminder = reminderType == ReminderType.pet;

      final validation = _validateTimeInputs(
        title,
        hour,
        isAM,
        minute,
        reminderDate: reminderDate,
        isUserReminder: isUserReminder,
      );

      print('===validation===${validation}');

      if (validation != null) {
        state = state.copyWith(errorMessage: validation);
        return false;
      }

      final formattedTime = _formatTime(hour, minute, isAM);

      String? formattedDate;
      if (isUserReminder && reminderDate != null) {
        formattedDate =
            '${reminderDate.year}-${reminderDate.month.toString().padLeft(2, '0')}-${reminderDate.day.toString().padLeft(2, '0')}';
      }

      final newReminder = ReminderModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: title.trim(),
        time: formattedTime,
        reminderType: reminderFor ?? reminderType.name,
        reminderDate: formattedDate,
        createdAt: DateTime.now(),
      );

      await ReminderStorage.saveReminder(newReminder);

      final reminderIdFromSupabase = await addReminderToSupabase(
        context,
        newReminder,
      );

      if (reminderIdFromSupabase != null) {
        final updatedReminder = newReminder.copyWith(
          id: reminderIdFromSupabase,
        );

        final reminderDateTime = _calculateReminderDateTime(
          hour,
          minute,
          isAM,
          reminderDate: reminderDate,
        );
        final notificationId = reminderIdFromSupabase.hashCode.abs();

        // Schedule notification based on time difference
        if (reminderDateTime != null) {
          final now = DateTime.now();
          final timeDifference = reminderDateTime.difference(now);

          final sharedPreferencesService = ref.read(
            sharedPreferencesServiceProvider,
          );
          final petGender = await sharedPreferencesService.getPetType();

          if (isPetReminder) {
            if (timeDifference.inHours < 1) {
              await _scheduleImmediateNotification(
                id: notificationId,
                title: title.trim(),
                reminderId: reminderIdFromSupabase,
                reminderTime: formattedTime,
                petType: petGender,
              );
            }
            await _scheduleDailyPetReminderNotification(
              id: notificationId,
              title: title.trim(),
              reminderDateTime: reminderDateTime,
              reminderId: reminderIdFromSupabase,
              petType: petGender,
            );
          } else {
            if (timeDifference.inHours < 1) {
              await _scheduleImmediateNotification(
                id: notificationId,
                title: title.trim(),
                reminderId: reminderIdFromSupabase,
                reminderTime: formattedTime,
                petType: petGender,
              );
            } else {
              await _scheduleReminderNotification(
                id: notificationId,
                title: title.trim(),
                reminderDateTime: reminderDateTime,
                reminderId: reminderIdFromSupabase,
                petType: petGender,
              );
            }
          }
        }

        // Update local state
        if (state.selectedTab == 0) {
          state = state.copyWith(
            yourReminder: [...state.yourReminder, updatedReminder],
            errorMessage: null,
          );
        } else {
          state = state.copyWith(
            petReminder: [...state.petReminder, updatedReminder],
            errorMessage: null,
          );
        }

        await ReminderStorage.updateReminderIdInHive(
          newReminder.id,
          updatedReminder,
        );

        return true;
      } else {
        state = state.copyWith(
          errorMessage: 'Failed to sync reminder with server',
        );
      }
    } catch (e) {
      log('Error adding reminder: $e');
      state = state.copyWith(errorMessage: 'Error adding reminder: $e');
      return false;
    }
    return false;
  }

  DateTime? _calculateReminderDateTime(
    String hour,
    String minute,
    bool isAM, {
    DateTime? reminderDate,
  }) {
    try {
      final now = DateTime.now();
      int hourInt = int.parse(hour);
      final minuteInt = int.parse(minute);

      // Convert to 24-hour format
      if (!isAM && hourInt != 12) {
        hourInt += 12;
      } else if (isAM && hourInt == 12) {
        hourInt = 0;
      }

      DateTime reminderDateTime;

      if (reminderDate != null) {
        reminderDateTime = DateTime(
          reminderDate.year,
          reminderDate.month,
          reminderDate.day,
          hourInt,
          minuteInt,
        );
      } else {
        reminderDateTime = DateTime(
          now.year,
          now.month,
          now.day,
          hourInt,
          minuteInt,
        );

        // If the time has already passed today, schedule for tomorrow
        if (reminderDateTime.isBefore(now)) {
          reminderDateTime = reminderDateTime.add(const Duration(days: 1));
        }
      }

      return reminderDateTime;
    } catch (e) {
      print('=== Error calculating reminder DateTime: $e ===');
      return null;
    }
  }

  // Schedule immediate notification (5 seconds from now)
  Future<void> _scheduleImmediateNotification({
    required int id,
    required String title,
    required String reminderId,
    required String reminderTime,
    String? petType,
  }) async {
    try {
      final notificationTime = DateTime.now().add(const Duration(seconds: 5));

      await ReminderNotificationService.scheduleReminderNotification(
        id: id,
        title: 'Reminder Alert!',
        body: title,
        reminderDateTime: notificationTime,
        petType: petType,
      );
    } catch (e) {
      print('=== Error scheduling immediate notification: $e ===');
    }
  }

  // Schedule notification 1 hour before reminder time
  Future<void> _scheduleReminderNotification({
    required int id,
    required String title,
    required DateTime reminderDateTime,
    required String reminderId,
    String? petType,
  }) async {
    try {
      // Format the time for the notification body
      final hour = reminderDateTime.hour > 12
          ? reminderDateTime.hour - 12
          : (reminderDateTime.hour == 0 ? 12 : reminderDateTime.hour);
      final period = reminderDateTime.hour >= 12 ? 'PM' : 'AM';
      final _ =
          '$hour:${reminderDateTime.minute.toString().padLeft(2, '0')} $period';

      final notificationTime = reminderDateTime.subtract(
        const Duration(hours: 1),
      );

      await ReminderNotificationService.scheduleReminderNotification(
        id: id,
        title: 'Reminder Alert!',
        body: title,
        reminderDateTime: notificationTime,
        petType: petType,
      );
    } catch (e) {
      print('=== Error scheduling notification: $e ===');
    }
  }

  Future<void> _scheduleDailyPetReminderNotification({
    required int id,
    required String title,
    required DateTime reminderDateTime,
    required String reminderId,
    String? petType,
  }) async {
    try {
      DateTime notificationTime = reminderDateTime.subtract(
        const Duration(hours: 1),
      );
      final now = DateTime.now();
      if (notificationTime.isBefore(now)) {
        notificationTime = notificationTime.add(const Duration(days: 1));
      }

      await ReminderNotificationService.scheduleDailyReminderNotification(
        id: id,
        title: 'Reminder Alert!',
        body: title,
        reminderDateTime: notificationTime,
        petType: petType,
      );
    } catch (e) {
      print('=== Error scheduling daily pet notification: $e ===');
    }
  }

  Future<String?> addReminderToSupabase(
    BuildContext context,
    ReminderModel reminder,
  ) async {
    try {
      final supabaseService = ref.read(supabaseServiceProvider);
      final data = await supabaseService.post(
        context,
        functionName: 'reminders',
        body: reminder.toJson(),
      );

      if (data != null && data is Map) {
        final reminderId =
            data['data']['ReminderID'] ??
            data['ReminderID']; // Adjust based on your API response
        return reminderId?.toString();
      }

      return null;
    } catch (e) {
      print('=== Error adding reminder to Supabase: $e ===');
      return null;
    }
  }

  Future<void> updateReminder(
    String reminderId,
    String title,
    String hour,
    String minute,
    bool isAM,
    BuildContext context, {
    DateTime? reminderDate,
  }) async {
    try {
      final allReminders = await ReminderStorage.getReminders();
      final existingReminder = allReminders.firstWhere(
        (r) => r.id == reminderId,
        orElse: () => allReminders.first,
      );
      final isUserReminder = existingReminder.reminderType == 'user';

      final validation = _validateTimeInputs(
        title,
        hour,
        isAM,
        minute,
        reminderDate: reminderDate,
        isUserReminder: isUserReminder,
      );
      if (validation != null) {
        state = state.copyWith(errorMessage: validation);
        return;
      }
      final formattedTime = _formatTime(hour, minute, isAM);

      String? formattedDate;
      if (isUserReminder && reminderDate != null) {
        formattedDate =
            '${reminderDate.year}-${reminderDate.month.toString().padLeft(2, '0')}-${reminderDate.day.toString().padLeft(2, '0')}';
      }

      final reminderIndex = allReminders.indexWhere((r) {
        return r.id == reminderId;
      });

      if (reminderIndex >= 0) {
        final updated = allReminders[reminderIndex].copyWith(
          title: title.trim(),
          time: formattedTime,
          reminderDate: formattedDate,
        );

        allReminders[reminderIndex] = updated;
        await ReminderStorage.overwriteReminders(allReminders);

        final reminderDateTime = _calculateReminderDateTime(
          hour,
          minute,
          isAM,
          reminderDate: reminderDate,
        );
        final notificationId = reminderId.hashCode.abs();

        await ReminderNotificationService.cancelNotification(notificationId);
        if (reminderDateTime != null) {
          final now = DateTime.now();
          final timeDifference = reminderDateTime.difference(now);
          final sharedPreferencesService = ref.read(
            sharedPreferencesServiceProvider,
          );
          final petGender = await sharedPreferencesService.getPetType();
          if (existingReminder.reminderType == ReminderType.pet.name) {
            if (timeDifference.inHours < 1) {
              await _scheduleImmediateNotification(
                id: notificationId,
                title: title.trim(),
                reminderId: reminderId,
                reminderTime: formattedTime,
                petType: petGender,
              );
            }
            await _scheduleDailyPetReminderNotification(
              id: notificationId,
              title: title.trim(),
              reminderDateTime: reminderDateTime,
              reminderId: reminderId,
              petType: petGender,
            );
          } else {
            if (timeDifference.inHours < 1) {
              await _scheduleImmediateNotification(
                id: notificationId,
                title: title.trim(),
                reminderId: reminderId,
                reminderTime: formattedTime,
                petType: petGender,
              );
            } else {
              await _scheduleReminderNotification(
                id: notificationId,
                title: title.trim(),
                reminderDateTime: reminderDateTime,
                reminderId: reminderId,
                petType: petGender,
              );
            }
          }
        }

        await _updateReminderInSupabase(context, reminderId, updated);

        await init();
      }
    } catch (e) {
      log('Error updating reminder: $e');
      state = state.copyWith(errorMessage: 'Error updating reminder: $e');
    }
  }

  // Later, when you want to cancel this specific reminder's notification
  Future<void> cancelReminderNotification(String reminderId) async {
    final notificationId = reminderId.hashCode.abs();
    await ReminderNotificationService.cancelNotification(notificationId);
  }

  Future<void> _updateReminderInSupabase(
    BuildContext context,
    String reminderId,
    ReminderModel reminder,
  ) async {
    try {
      final supabaseService = ref.read(supabaseServiceProvider);
      final _ = await supabaseService.patch(
        context,
        functionName: 'reminders/$reminderId',
        body: reminder.toJson(),
      );
    } catch (e) {
      print('=== Error updating reminder in Supabase: $e ===');
      state = state.copyWith(
        errorMessage: 'Synced locally but failed to update server: $e',
      );
    }
  }

  Future<void> deleteReminder(String reminderId, BuildContext context) async {
    try {
      await ReminderStorage.deleteReminder(reminderId);
      await cancelReminderNotification(reminderId);
      final updatedYour = state.yourReminder
          .where((r) => r.id != reminderId)
          .toList();
      final updatedPet = state.petReminder
          .where((r) => r.id != reminderId)
          .toList();

      state = state.copyWith(
        yourReminder: updatedYour,
        petReminder: updatedPet,
        errorMessage: null,
      );

      await _deleteReminderInSupabase(context, reminderId);
    } catch (e) {
      log('Error deleting reminder: $e');
      state = state.copyWith(errorMessage: 'Error deleting reminder: $e');
    }
  }

  Future<void> _deleteReminderInSupabase(
    BuildContext context,
    String reminderId,
  ) async {
    try {
      final supabaseService = ref.read(supabaseServiceProvider);
      final _ = await supabaseService.delete(
        context,
        functionName: 'reminders/$reminderId',
      );
    } catch (e) {
      print('=== Error deleting reminder in Supabase: $e ===');
      state = state.copyWith(
        errorMessage: 'Synced locally but failed to delete from server: $e',
      );
    }
  }

  Future<void> toggleReminder(String reminderId, bool isEnabled) async {
    try {
      await ReminderStorage.toggleReminderStatus(reminderId, isEnabled);
      await init();
    } catch (e) {
      log('Error toggling reminder: $e');
      state = state.copyWith(errorMessage: 'Error toggling reminder: $e');
    }
  }

  void switchTab(int tabIndex) {
    state = state.copyWith(selectedTab: tabIndex, errorMessage: null);
  }

  Future<void> clearAllReminders() async {
    try {
      await ReminderStorage.clearReminders();
      state = state.copyWith(
        yourReminder: [],
        petReminder: [],
        errorMessage: null,
      );
    } catch (e) {
      log('Error clearing reminders: $e');
      state = state.copyWith(errorMessage: 'Error clearing reminders: $e');
    }
  }

  Map<String, dynamic> parseTime(String timeString) {
    if (timeString.isEmpty) {
      return {'hour': 0, 'minute': 0, 'isAM': true};
    }

    try {
      final parts = timeString.split(':');
      if (parts.length != 2) {
        return {'hour': 0, 'minute': 0, 'isAM': true};
      }

      int hour24 = int.parse(parts[0].trim());
      int minute = int.parse(parts[1].split(' ').first.trim());

      bool isAM = hour24 < 12;
      int hour12 = hour24 % 12;
      if (hour12 == 0) {
        hour12 = 12;
      }

      return {'hour': hour12, 'minute': minute, 'isAM': isAM};
    } catch (e) {
      log('==e====$e');
      return {'hour': 0, 'minute': 0, 'isAM': true};
    }
  }
}
