import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:starling/services/notifications.dart';
import 'package:starling/state/reminders.dart';
import 'package:starling/ui/reminder_text.dart';

/// Keeps scheduled notifications in memory. Scheduling adds one without replacing
/// the last, so a test sees when the last wasn't cancelled.
class FakeNotifications implements Notifications {
  FakeNotifications({this.supported = true});

  @override
  final bool supported;

  final List<({String message, DateTime at})> scheduled = [];
  int permissionRequests = 0;
  int cancels = 0;

  @override
  Future<void> requestPermission() async => permissionRequests++;

  @override
  Future<void> schedule(NotificationText text, DateTime at) async =>
      scheduled.add((message: text.message, at: at));

  @override
  Future<void> cancel() async {
    cancels++;
    scheduled.clear();
  }
}

/// Overrides for the reminder providers, with the real text.
List<Override> reminderOverrides(FakeNotifications notifications) => [
  notificationsProvider.overrideWithValue(notifications),
  reminderTextProvider.overrideWithValue(reminderText),
];
