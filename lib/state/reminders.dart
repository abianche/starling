import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/save.dart';
import '../domain/look_ahead.dart';
import '../domain/pet_state.dart';
import '../services/notifications.dart';
import 'clock.dart';
import 'save.dart';

/// The device's notifications. `main` overrides it with the real ones; tests
/// with a fake.
final notificationsProvider = Provider<Notifications>(
  (ref) => throw UnimplementedError('Override with the notifications'),
);

/// Words the reminder that a pet will want a need.
typedef ReminderTextBuilder = NotificationText Function(
  PetState pet,
  Need need,
);

/// The reminder's text. `main` overrides it with the one from `lib/ui/`, the
/// only place that produces text.
final reminderTextProvider = Provider<ReminderTextBuilder>(
  (ref) => throw UnimplementedError('Override with the reminder text'),
);

/// The player's answer about reminders, kept in the save.
final reminderChoiceProvider = NotifierProvider<Reminders, ReminderChoice>(
  Reminders.new,
);

class Reminders extends Notifier<ReminderChoice> {
  @override
  ReminderChoice build() => switch (ref.read(loadedSaveProvider)) {
    Loaded(:final save) => save.reminders,
    NoSave() || Unreadable() => ReminderChoice.notAsked,
  };

  void set(ReminderChoice choice) => state = choice;
}

final reminderSchedulerProvider = Provider<ReminderScheduler>(
  ReminderScheduler.new,
);

/// Keeps the one scheduled reminder in step with the pet.
class ReminderScheduler {
  ReminderScheduler(this._ref);

  final Ref _ref;

  Future<void> _queue = Future.value();

  /// Replaces the reminder with the one for [pet], as it is at [now]. Does
  /// nothing unless the player said yes to reminders.
  ///
  /// Updates run one at a time, in order, so two quick saves leave one.
  Future<void> update(PetState pet, DateTime now) async {
    if (_ref.read(reminderChoiceProvider) != ReminderChoice.accepted) {
      return;
    }
    final notifications = _ref.read(notificationsProvider);
    final next = LookAhead.nextNeed(pet, now);
    // The debug tools move the game's clock away from the device's.
    final time = _ref.read(gameTimeProvider);
    final clock = _ref.read(clockProvider);
    final text = next == null
        ? null
        : _ref.read(reminderTextProvider)(pet, next.need);
    final update = _queue.then((_) async {
      await notifications.cancel();
      // Sped up, it can be due before this runs, and the system refuses a
      // time in the past.
      if (next != null && text != null && next.at.isAfter(clock())) {
        await notifications.schedule(text, time.deviceTimeAt(next.at));
      }
    });
    // A failed update doesn't stop the ones after it.
    _queue = update.then((_) {}, onError: (_) {});
    await update;
  }
}
