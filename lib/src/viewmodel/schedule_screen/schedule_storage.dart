import 'dart:developer';
import 'package:hive/hive.dart';
import 'package:whiskers_flutter_app/src/services/SharedPreferencesService.dart';
import '../../models/schedule_reminder_model.dart';

class ReminderStorage {
  static String _getReminderBoxName(String userId) => 'reminders_$userId';

  static Future<Box> _getReminderBox() async {
    final service = SharedPreferencesService();
    final userId = await service.getUserId();
    final boxName = _getReminderBoxName(userId ?? "");

    if (!Hive.isBoxOpen(boxName)) {
      return await Hive.openBox(boxName);
    }
    return Hive.box(boxName);
  }

  static Future<void> saveReminder(ReminderModel reminder) async {
    try {
      final box = await _getReminderBox();
      final reminders = (box.get('reminders', defaultValue: []) as List).cast<Map>();

      final index = reminders.indexWhere((r) => r['ReminderID'] == reminder.id);

      if (index >= 0) {
        reminders[index] = reminder.toJson();
        log("🔄 Updated reminder with id: ${reminder.id}");
      } else {
        reminders.add(reminder.toJson());
        log("➕ Added new reminder with id: ${reminder.id}");
      }

      await box.put('reminders', reminders);
    } catch (e) {
      log('Error saving reminder: $e');
    }
  }

  static Future<void> updateReminderIdInHive(
      String oldId,
      ReminderModel updatedReminder,
      ) async {
    try {
      final box = await _getReminderBox();
      final reminders = (box.get('reminders', defaultValue: []) as List).cast<Map>();

      final index = reminders.indexWhere((r) => r['ReminderID'] == oldId);

      if (index >= 0) {
        reminders[index] = updatedReminder.toJson();
        log("🔄 Updated reminder ID from $oldId to ${updatedReminder.id}");
      }

      await box.put('reminders', reminders);
    } catch (e) {
      log('Error updating reminder ID: $e');
    }
  }

  static Future<List<ReminderModel>> getReminders() async {
    try {
      final box = await _getReminderBox();
      final reminders = box.get('reminders', defaultValue: []) as List;
      return reminders
          .map((e) => ReminderModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (e) {
      log('Error getting reminders: $e');
      return [];
    }
  }

  static Future<List<ReminderModel>> getRemindersByType(ReminderType type) async {
    try {
      final allReminders = await getReminders();
      return allReminders.where((r) => r.reminderType == type.name).toList();
    } catch (e) {
      log('Error getting reminders by type: $e');
      return [];
    }
  }

  static Future<List<ReminderModel>> getUserReminders([String? userId]) async {
    try {
      final reminders = await getRemindersByType(ReminderType.user);
      return reminders;
    } catch (e) {
      log('Error getting user reminders: $e');
      return [];
    }
  }

  static Future<List<ReminderModel>> getPetReminders([String? petId]) async {
    try {
      final reminders = await getRemindersByType(ReminderType.pet);
      return reminders;
    } catch (e) {
      log('Error getting pet reminders: $e');
      return [];
    }
  }

  static Future<void> deleteReminder(String reminderId) async {
    try {
      final box = await _getReminderBox();
      final reminders = (box.get('reminders', defaultValue: []) as List).cast<Map>();

      reminders.removeWhere((r) => r['ReminderID'] == reminderId);
      await box.put('reminders', reminders);
      log("🗑️ Deleted reminder with id: $reminderId");
    } catch (e) {
      log('Error deleting reminder: $e');
    }
  }

  static Future<void> clearReminders() async {
    try {
      final box = await _getReminderBox();
      await box.put('reminders', []);
      log('Cleared all reminders');
    } catch (e) {
      log('Error clearing reminders: $e');
    }
  }

  static Future<void> overwriteReminders(List<ReminderModel> reminders) async {
    try {
      final box = await _getReminderBox();
      await box.put('reminders', reminders.map((r) => r.toJson()).toList());
      log('Overwritten ${reminders.length} reminders');
    } catch (e) {
      log('Error overwriting reminders: $e');
    }
  }

  static Future<void> toggleReminderStatus(String reminderId, bool isEnabled) async {
    try {
      final reminders = await getReminders();
      final index = reminders.indexWhere((r) => r.id == reminderId);

      if (index >= 0) {
        final updated = reminders[index].copyWith();
        final updatedList = [...reminders];
        updatedList[index] = updated;
        await overwriteReminders(updatedList);
        log("${isEnabled ? '✅' : '⏸️'} Reminder status updated: $reminderId");
      }
    } catch (e) {
      log('Error toggling reminder status: $e');
    }
  }
}