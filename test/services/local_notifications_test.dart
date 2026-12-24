import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:starling/services/local_notifications.dart';
import 'package:starling/services/notifications.dart';

void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  const channel = MethodChannel('dexterous.com/flutter/local_notifications');
  late List<String> calls;

  setUp(() {
    calls = [];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      return call.method == 'zonedSchedule' ? null : true;
    });
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    debugDefaultTargetPlatformOverride = null;
  });

  for (final (platform, register, permission) in [
    (
      TargetPlatform.android,
      AndroidFlutterLocalNotificationsPlugin.registerWith,
      'requestNotificationsPermission',
    ),
    (
      TargetPlatform.iOS,
      IOSFlutterLocalNotificationsPlugin.registerWith,
      'requestPermissions',
    ),
  ]) {
    test('${platform.name} asks for permission and schedules', () async {
      debugDefaultTargetPlatformOverride = platform;
      register();
      final notifications = LocalNotifications();
      expect(calls, isEmpty);

      await notifications.requestPermission();
      await notifications.schedule(
        const NotificationText(message: 'Pip is hungry', channel: 'Reminders'),
        DateTime.now().add(const Duration(hours: 1)),
      );

      expect(calls, ['initialize', permission, 'zonedSchedule']);
    });
  }
}
