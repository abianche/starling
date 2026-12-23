import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/save.dart';
import 'away_note.dart';
import 'pet.dart';
import 'reminders.dart';

/// Whether to ask the player if they want reminders.
final reminderOfferProvider = NotifierProvider<ReminderOffer, bool>(
  ReminderOffer.new,
);

/// Asks once, when the player closes an away note: a calm moment, after their
/// first visit. Never asks where notifications can't be scheduled.
class ReminderOffer extends Notifier<bool> {
  @override
  bool build() {
    ref.listen(awayNoteProvider, (previous, next) {
      final closed = previous != null && next == null;
      if (closed &&
          ref.read(reminderChoiceProvider) == ReminderChoice.notAsked &&
          ref.read(notificationsProvider).supported) {
        state = true;
      }
    });
    return false;
  }

  /// Turns reminders on, then shows the system's permission prompt.
  Future<void> accept() async {
    final pet = ref.read(petProvider.notifier);
    final notifications = ref.read(notificationsProvider);
    // Saved before the prompt, so the answer is kept if the app closes there.
    await _answer(ReminderChoice.accepted);
    await notifications.requestPermission();
    // Apple platforms drop a reminder scheduled before permission is given.
    await pet.save();
  }

  /// Leaves reminders off and never asks again.
  Future<void> decline() => _answer(ReminderChoice.declined);

  Future<void> _answer(ReminderChoice choice) {
    state = false;
    ref.read(reminderChoiceProvider.notifier).set(choice);
    return ref.read(petProvider.notifier).save();
  }
}
