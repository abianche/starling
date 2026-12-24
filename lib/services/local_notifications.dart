import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'notifications.dart';

/// [Notifications] through `flutter_local_notifications`, which is set up on
/// first use, so nothing runs until the player wants reminders.
class LocalNotifications implements Notifications {
  // The one notification: a new one always takes the place of the last.
  static const _id = 0;
  static const _channelId = 'reminders';

  final _plugin = FlutterLocalNotificationsPlugin();
  late final Future<void> _ready = _initialize();

  Future<void> _initialize() async {
    // Permission is asked separately, and iOS stays silent while the game is
    // open.
    const darwin = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestSoundPermission: false,
      requestBadgePermission: false,
      defaultPresentAlert: false,
      defaultPresentSound: false,
      defaultPresentBadge: false,
      defaultPresentBanner: false,
      defaultPresentList: false,
    );
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
        iOS: darwin,
      ),
    );
  }

  @override
  Future<void> requestPermission() async {
    await _ready;
    // Each resolves only on its own platform.
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
    await _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, sound: true);
  }

  @override
  Future<void> schedule(NotificationText text, DateTime at) async {
    await _ready;
    await _plugin.zonedSchedule(
      id: _id,
      title: text.message,
      // An instant, so the zone doesn't matter and no zone data is loaded.
      scheduledDate: tz.TZDateTime.from(at, tz.UTC),
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(_channelId, text.channel),
      ),
      // Needs no exact alarm permission; a few minutes late is fine.
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  @override
  Future<void> cancel() async {
    await _ready;
    await _plugin.cancel(id: _id);
  }
}
