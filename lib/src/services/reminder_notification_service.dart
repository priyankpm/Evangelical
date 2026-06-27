import 'dart:developer';
import 'dart:ui';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class ReminderNotificationService {
  static final FlutterLocalNotificationsPlugin _notifications =
  FlutterLocalNotificationsPlugin();

  static Future<void> initialize() async {
    // Timezone setup
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Kolkata'));

    const AndroidInitializationSettings androidSettings =
    AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const InitializationSettings settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notifications.initialize(
      settings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
      },
    );

    await _createNotificationChannels();

    await _requestPermissions();
  }

  static Future<void> _createNotificationChannels() async {
    final androidImplementation = _notifications
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    if (androidImplementation != null) {
      const AndroidNotificationChannel catChannel = AndroidNotificationChannel(
        'cat_reminder_channel',
        'Cat Reminders',
        description: 'Notifications for cat reminders',
        importance: Importance.high,
        playSound: true,
        sound: RawResourceAndroidNotificationSound('cat_voice'),
        enableVibration: true,
        enableLights: true,
      );

      const AndroidNotificationChannel dogChannel = AndroidNotificationChannel(
        'dog_reminder_channel',
        'Dog Reminders',
        description: 'Notifications for dog reminders',
        importance: Importance.high,
        playSound: true,
        sound: RawResourceAndroidNotificationSound('dog_voice'),
        enableVibration: true,
        enableLights: true,
      );

      const AndroidNotificationChannel defaultChannel = AndroidNotificationChannel(
        'default_reminder_channel',
        'Default Reminders',
        description: 'Notifications for general reminders',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
        enableLights: true,
      );

      await androidImplementation.createNotificationChannel(catChannel);
      await androidImplementation.createNotificationChannel(dogChannel);
      await androidImplementation.createNotificationChannel(defaultChannel);

    }
  }

  static Future<void> _requestPermissions() async {
    final androidImplementation = _notifications
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    if (androidImplementation != null) {
      final granted = await androidImplementation.requestNotificationsPermission();
      log('=== Notification permission granted: $granted ===');
      final exactAlarmGranted = await androidImplementation.requestExactAlarmsPermission();
      log('=== Exact alarm permission granted: $exactAlarmGranted ===');
    }
  }

  static Future<void> scheduleReminderNotification({
    required int id,
    required String title,
    required String body,
    required DateTime reminderDateTime,
    String? petType,
  }) async {
    await _scheduleNotification(
      id: id,
      title: title,
      body: body,
      reminderDateTime: reminderDateTime,
      petType: petType,
    );
  }

  static Future<void> scheduleDailyReminderNotification({
    required int id,
    required String title,
    required String body,
    required DateTime reminderDateTime,
    String? petType,
  }) async {
    await _scheduleNotification(
      id: id,
      title: title,
      body: body,
      reminderDateTime: reminderDateTime,
      petType: petType,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  static Future<void> _scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime reminderDateTime,
    String? petType,
    DateTimeComponents? matchDateTimeComponents,
  }) async {
    String channelId = 'default_reminder_channel';
    String? soundFile;

    if (petType != null) {
      final type = petType.toLowerCase().trim();
      if (type.contains('cat')) {
        channelId = 'cat_reminder_channel';
        soundFile = 'cat_voice';
      } else if (type.contains('dog')) {
        channelId = 'dog_reminder_channel';
        soundFile = 'dog_voice';
      }
    }


    final AndroidNotificationDetails androidDetails =
    AndroidNotificationDetails(
      channelId,
      channelId == 'cat_reminder_channel'
          ? 'Cat Reminders'
          : channelId == 'dog_reminder_channel'
          ? 'Dog Reminders'
          : 'Default Reminders',
      channelDescription: 'Reminder notifications',
      importance: Importance.max,
      priority: Priority.high,
      showWhen: true,
      playSound: true,
      sound: soundFile != null
          ? RawResourceAndroidNotificationSound(soundFile)
          : null,
      enableVibration: true,
      enableLights: true,
      ledColor: const Color(0xFF00FF00),
      ledOnMs: 1000,
      ledOffMs: 500,
      ticker: 'Reminder',
      visibility: NotificationVisibility.public,
      ongoing: false,
      autoCancel: true,
    );

    final DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      sound: soundFile != null ? '$soundFile.mp3' : null,
      presentSound: true,
      presentAlert: true,
      presentBadge: true,
    );

    final NotificationDetails details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    final scheduledDate = tz.TZDateTime.from(reminderDateTime, tz.local);
    await _notifications.zonedSchedule(
      id,
      title,
      body,
      scheduledDate,
      details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: matchDateTimeComponents,
      // uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
    );

    final recurrence = matchDateTimeComponents == null ? 'one-time' : 'daily';
    log(
      'Scheduled $recurrence reminder for: $reminderDateTime with sound: $soundFile',
    );
  }



  static Future<void> cancelNotification(int id) async =>
      await _notifications.cancel(id);

  static Future<void> cancelAllNotifications() async =>
      await _notifications.cancelAll();

  static Future<List<PendingNotificationRequest>> getPendingNotifications() async =>
      await _notifications.pendingNotificationRequests();
}