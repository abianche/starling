import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'away_note.dart';
import 'evolution_moment.dart';
import 'minigame_session.dart';
import 'pet.dart';

/// Whether to show the goodbye to an Elder that has retired.
final goodbyeProvider = NotifierProvider<Goodbye, bool>(Goodbye.new);

/// Waits for the player to name the pet, see it grow and be back in the room.
/// That the pet has retired is saved with it, so a goodbye cut short by closing
/// the app shows at the next start.
class Goodbye extends Notifier<bool> {
  @override
  bool build() {
    final due = ref.watch(
      petProvider.select((pet) => pet.retired && !pet.needsName),
    );
    final evolving = ref.watch(evolutionMomentProvider) != null;
    final inMinigames = ref.watch(minigameSessionProvider) != null;
    return due && !evolving && !inMinigames;
  }

  /// The player has said goodbye: the egg takes the Elder's place. A note about
  /// the Elder is out of date by then.
  void close() {
    ref.read(petProvider.notifier).startNextGeneration();
    ref.read(awayNoteProvider.notifier).dismiss();
  }
}
