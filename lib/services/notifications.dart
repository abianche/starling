/// The words of a notification, already in the player's language.
class NotificationText {
  const NotificationText({required this.message, required this.channel});

  final String message;

  /// The name of the notification's category in Android's settings.
  final String channel;

  @override
  bool operator ==(Object other) =>
      other is NotificationText &&
      other.message == message &&
      other.channel == channel;

  @override
  int get hashCode => Object.hash(message, channel);

  @override
  String toString() => 'NotificationText($message, channel: $channel)';
}

/// The device's local notifications. The game has at most one.
abstract interface class Notifications {
  /// Whether this platform can show a notification at a later time.
  bool get supported;

  /// Shows the system's permission prompt, where there is one. The answer
  /// isn't returned: without permission the system shows nothing.
  Future<void> requestPermission();

  /// Shows [text] at [at], a time in the future.
  Future<void> schedule(NotificationText text, DateTime at);

  /// Removes the notification, scheduled or already shown.
  Future<void> cancel();
}
