import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'models.dart';

final notifications = FlutterLocalNotificationsPlugin();
Future<void> initNotifications() async {
  tzdata.initializeTimeZones();
  await notifications.initialize(const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false)));
}

int notificationId(String id) =>
    id.codeUnits.fold<int>(0, (a, b) => (a * 31 + b) & 0x7fffffff);
Future<void> schedule(Entry e) async {
  final id = notificationId(e.id);
  await notifications.cancel(id);
  if (e.deleted ||
      e.done ||
      !dueKinds.contains(e.kind) ||
      e.due <= DateTime.now().millisecondsSinceEpoch) {
    return;
  }
  await notifications
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.requestNotificationsPermission();
  await notifications
      .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>()
      ?.requestPermissions(alert: true, badge: true, sound: true);
  await notifications.zonedSchedule(
      id,
      'LifeVault reminder',
      'Open LifeVault to view your reminder.',
      tz.TZDateTime.from(DateTime.fromMillisecondsSinceEpoch(e.due), tz.UTC),
      const NotificationDetails(
          android: AndroidNotificationDetails('reminders', 'Reminders',
              importance: Importance.high, priority: Priority.high),
          iOS: DarwinNotificationDetails()),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle);
}
