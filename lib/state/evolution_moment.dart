import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/pet_state.dart';
import 'minigame_session.dart';
import 'pet.dart';

/// The parts of the moment the pet grows into a new stage.
enum EvolutionPhase {
  /// The room plays the animation, from the form last seen to the new one.
  growing,

  /// The new stage or form is announced, until the player closes it.
  announced,
}

/// Where the evolution moment is, or null when there is none.
final evolutionMomentProvider =
    NotifierProvider<EvolutionMoment, EvolutionPhase?>(EvolutionMoment.new);

/// Starts when the pet has grown into a stage the player hasn't seen
/// ([PetState.grewUnseen]) and has a name,
/// once the player is in the room, out of the minigames. What was seen is part of the pet, so
/// a moment cut short by closing the app plays at the next start.
class EvolutionMoment extends Notifier<EvolutionPhase?> {
  @override
  EvolutionPhase? build() {
    // Both stages too, so a pet that grows again before the player closes the
    // moment gets a new one.
    final (due, _, _) = ref.watch(
      petProvider.select(
        (pet) => (
          pet.grewUnseen && !pet.needsName,
          pet.stage,
          pet.seenStage,
        ),
      ),
    );
    final inRoom = ref.watch(
      minigameSessionProvider.select((session) => session == null),
    );
    return due && inRoom ? EvolutionPhase.growing : null;
  }

  /// The animation has ended.
  void announce() {
    if (state == EvolutionPhase.growing) state = EvolutionPhase.announced;
  }

  /// The player has read that the pet is now in [stage].
  void dismiss(LifeStage stage) =>
      ref.read(petProvider.notifier).markSeen(stage);
}
