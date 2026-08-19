import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final FlutterLocalNotificationsPlugin notifications =
  FlutterLocalNotificationsPlugin();

  static Future<void> initialize() async {
    tz.initializeTimeZones();

    tz.setLocalLocation(
      tz.getLocation('Asia/Karachi'),
    );

    const AndroidInitializationSettings androidSettings =
    AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    const InitializationSettings settings =
    InitializationSettings(
      android: androidSettings,
    );

    await notifications.initialize(
      settings: settings,
    );

    final AndroidFlutterLocalNotificationsPlugin?
    androidPlugin =
    notifications
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    await androidPlugin?.requestNotificationsPermission();
  }

  static Future<void> showTestNotification() async {
    const AndroidNotificationDetails androidDetails =
    AndroidNotificationDetails(
      'medicine_reminders',
      'Medicine Reminders',
      channelDescription:
      'Notifications for medicine reminders',
      importance: Importance.high,
      priority: Priority.high,
    );

    const NotificationDetails details =
    NotificationDetails(
      android: androidDetails,
    );

    await notifications.show(
      id: 999999,
      title: 'MediReminder 💊',
      body: 'Your notifications are working!',
      notificationDetails: details,
    );
  }

  static Future<void> scheduleMedicine({
    required int id,
    required String medicineName,
    required String dosage,
    required int hour,
    required int minute,
  }) async {
    final tz.TZDateTime now =
    tz.TZDateTime.now(tz.local);

    tz.TZDateTime scheduledDate =
    tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    if (scheduledDate.isBefore(now)) {
      scheduledDate =
          scheduledDate.add(
            const Duration(days: 1),
          );
    }

    const AndroidNotificationDetails
    androidDetails =
    AndroidNotificationDetails(
      'medicine_reminders',
      'Medicine Reminders',
      channelDescription:
      'Daily medicine reminder notifications',
      importance: Importance.high,
      priority: Priority.high,
    );

    const NotificationDetails details =
    NotificationDetails(
      android: androidDetails,
    );

    await notifications.zonedSchedule(
      id: id,
      title: 'Medicine Reminder 💊',
      body:
      'Time to take $medicineName ($dosage)',
      scheduledDate: scheduledDate,
      notificationDetails: details,
      androidScheduleMode:
      AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents:
      DateTimeComponents.time,
    );
  }

  static Future<void> cancelMedicine(
      int id,
      ) async {
    await notifications.cancel(
      id: id,
    );
  }
}