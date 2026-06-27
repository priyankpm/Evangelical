import 'package:whiskers_flutter_app/src/models/schedule_reminder_model.dart';

class ScheduleModel {
  final List<ReminderModel> yourReminder;
  final List<ReminderModel> petReminder;
  final int selectedTab;
  final bool loading;
  final String? errorMessage;
  final String? petName;
  final String? userId;
  final String? petId;

  ScheduleModel({
    List<ReminderModel>? yourReminder,
    List<ReminderModel>? petReminder,
    this.selectedTab = 0,
    this.loading = false,
    this.errorMessage,
    this.petName,
    this.userId,
    this.petId,
  }) : yourReminder = yourReminder ?? [],
       petReminder = petReminder ?? [];

  List<ReminderModel> get currentReminders {
    final now = DateTime.now();
    final reminders = selectedTab == 0 ? yourReminder : petReminder;

    if (selectedTab == 0) {
      return reminders.where((reminder) {
        try {
          if (reminder.reminderDate == null || reminder.reminderDate!.isEmpty) {
            return false;
          }
          final date = DateTime.parse(reminder.reminderDate!);
          final timeParts = reminder.time.split(':');
          if (timeParts.length < 2) return false;
          final hour = int.parse(timeParts[0]);
          final minute = int.parse(timeParts[1]);
          DateTime reminderDateTime = DateTime(
            date.year,
            date.month,
            date.day,
            hour,
            minute,
          );
          return reminderDateTime.isAfter(now);
        } catch (e) {
          return false;
        }
      }).toList();
    }
    return reminders.toList();
  }


  ScheduleModel copyWith({
    List<ReminderModel>? yourReminder,
    List<ReminderModel>? petReminder,
    int? selectedTab,
    bool? loading,
    String? errorMessage,
    String? petName,
    String? userId,
    String? petId,
  }) {
    return ScheduleModel(
      yourReminder: yourReminder ?? this.yourReminder,
      petReminder: petReminder ?? this.petReminder,
      selectedTab: selectedTab ?? this.selectedTab,
      loading: loading ?? this.loading,
      errorMessage: errorMessage,
      petName: petName ?? this.petName,
      userId: userId ?? this.userId,
      petId: petId ?? this.petId,
    );
  }
}
