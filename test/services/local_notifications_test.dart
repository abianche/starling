import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:starling/services/local_notifications.dart';

void main() {
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  for (final platform in [
    TargetPlatform.android,
    TargetPlatform.iOS,
    TargetPlatform.macOS,
    TargetPlatform.windows,
    TargetPlatform.linux,
  ]) {
    final supported = platform != TargetPlatform.linux;
    test('${platform.name} ${supported ? 'supports' : 'has no'} reminders', () {
      debugDefaultTargetPlatformOverride = platform;

      expect(LocalNotifications(development: false).supported, supported);
    });
  }
}
