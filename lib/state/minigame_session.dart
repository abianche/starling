import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/minigame.dart';
import '../domain/pet_state.dart';
import 'pet.dart';

/// Where the player is between the room and a minigame.
sealed class MinigameSession {
  const MinigameSession();
}

/// The menu is open. [refusal] is why the pet wouldn't start the game the
/// player picked last, if it wouldn't.
class MinigameMenu extends MinigameSession {
  const MinigameMenu({this.refusal});

  final MinigameRefusal? refusal;
}

/// [game] is being played, or waits for the player while [paused].
class MinigamePlaying extends MinigameSession {
  const MinigamePlaying(this.game, {this.paused = false});

  final Minigame game;
  final bool paused;
}

/// [game] has ended and the player is back in the room, reading what it gave.
class MinigameResults extends MinigameSession {
  const MinigameResults({
    required this.game,
    required this.score,
    required this.growth,
    required this.coins,
  });

  final Minigame game;

  /// From 0 to 1.
  final double score;

  /// How much the minigame's stat went up.
  final int growth;

  final int coins;
}

/// The minigame menu, run or results, or null when the player is just in the
/// room.
final minigameSessionProvider =
    NotifierProvider<MinigameSessionNotifier, MinigameSession?>(
      MinigameSessionNotifier.new,
    );

/// Leads the player from the room into a minigame and back. The game's router
/// and the overlays follow it.
class MinigameSessionNotifier extends Notifier<MinigameSession?> {
  @override
  MinigameSession? build() => null;

  void openMenu() => state ??= const MinigameMenu();

  /// Starts [game] from the menu, unless the pet refuses.
  void start(Minigame game) {
    if (state is! MinigameMenu) return;
    final refusal = ref.read(petProvider.notifier).refuseMinigame();
    state = refusal == null
        ? MinigamePlaying(game)
        : MinigameMenu(refusal: refusal);
  }

  /// Pauses a running game until [resume], e.g. when the app is hidden.
  void pause() => _setPaused(true);

  void resume() => _setPaused(false);

  void _setPaused(bool paused) {
    if (state case MinigamePlaying(:final game)) {
      state = MinigamePlaying(game, paused: paused);
    }
  }

  /// Ends the running game with [score], from 0 to 1, and rewards the pet. A
  /// run counts once: without one running this does nothing.
  void finish(double score) {
    if (state case MinigamePlaying(:final game)) {
      final reward = ref.read(petProvider.notifier).finishMinigame(game, score);
      state = MinigameResults(
        game: game,
        score: score,
        growth: reward.growth,
        coins: reward.coins,
      );
    }
  }

  /// Goes back to the room from anywhere. Leaving a running game costs and
  /// gives nothing.
  void close() => state = null;
}
