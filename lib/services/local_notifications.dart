import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'notifications.dart';

/// [Notifications] through `flutter_local_notifications`, which is set up on
/// first use, so nothing runs until the player wants reminders.
class LocalNotifications implements Notifications {
  LocalNotifications({required this._development});

  // The one notification: a new one always takes the place of the last.
  static const _id = 0;
  static const _channelId = 'reminders';

  /// Whether this is the development flavor, which has its own identity on
  /// Windows.
  final bool _development;

  final _plugin = FlutterLocalNotificationsPlugin();
  late final Future<void> _ready = _initialize();

  /// Everywhere but Linux, which has no way to schedule a notification.
  @override
  bool get supported => defaultTargetPlatform != TargetPlatform.linux;

  Future<void> _initialize() async {
    // Permission is asked separately, and Apple platforms stay silent while
    // the game is open.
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
      settings: InitializationSettings(
        android: const AndroidInitializationSettings('ic_notification'),
        iOS: darwin,
        macOS: darwin,
        windows: WindowsInitializationSettings(
          appName: _development ? 'Starling Dev' : 'Starling',
          appUserModelId: _development
              ? 'com.althenos.starling.dev'
              : 'com.althenos.starling',
          guid: _development
              ? '7f05d025-9aff-4139-b18b-02ddb1dd2d13'
              : '51748ce3-cb46-4a7f-8f31-adf6f7ee0a03',
          // Lets an app without an MSIX package remove a shown notification.
          groupName: _channelId,
        ),
      ),
    );
  }

  @override
  Future<void> requestPermission() async {
    await _ready;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        await _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()!
            .requestNotificationsPermission();
      case TargetPlatform.iOS:
        await _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >()!
            .requestPermissions(alert: true, sound: true);
      case TargetPlatform.macOS:
        await _plugin
            .resolvePlatformSpecificImplementation<
              MacOSFlutterLocalNotificationsPlugin
            >()!
            .requestPermissions(alert: true, sound: true);
      case TargetPlatform.windows ||
          TargetPlatform.linux ||
          TargetPlatform.fuchsia:
        // No permission prompt.
        break;
    }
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
