import 'bond.dart';
import 'counting_day.dart';
import 'pet_state.dart';
import 'wallet.dart';

/// Why the pet won't start a minigame.
enum MinigameRefusal {
  /// The pet is younger than [minigameStage].
  locked,

  /// The pet has retired and waits for the player's goodbye.
  retired,

  sick,

  /// Energy is below [minigameMinEnergy].
  lowEnergy,

  /// Mood is below [minigameMinMood].
  lowMood,
}

/// The stage at which the minigames unlock.
const LifeStage minigameStage = LifeStage.fledgling;

/// The pet refuses to play below this Energy.
const int minigameMinEnergy = 20;

/// The pet refuses to play below this Mood.
const int minigameMinMood = 20;

/// Energy a play takes away.
const int minigameEnergyCost = 10;

/// Hygiene a play takes away.
const int minigameHygieneCost = 5;

/// Mood a play adds.
const int minigameMood = 10;

/// The growth a perfect score gives.
const int minigameMaxGrowth = 6;

/// The coins a score of 0 and a perfect score give.
const int minigameMinCoins = 5;
const int minigameMaxCoins = 20;

/// How many plays of one minigame a day give full growth, and how many after
/// those give half. Any later play gives none.
const int fullGrowthPlays = 3;
const int halfGrowthPlays = 3;

/// A finished play: the pet afterwards, and what it earned.
class MinigameReward {
  const MinigameReward({
    required this.pet,
    required this.growth,
    required this.coins,
  });

  final PetState pet;

  /// How much the minigame's stat went up.
  final int growth;

  final int coins;
}

/// The minigame rules: when the pet plays and what a play gives.
abstract final class Minigames {
  /// Why [pet] won't start a minigame, or null if it will. With several
  /// reasons it gives the first in the order of [MinigameRefusal].
  ///
  /// A napping or sleeping pet plays too.
  static MinigameRefusal? refusal(PetState pet) => switch (pet) {
    _ when pet.stage.index < minigameStage.index => MinigameRefusal.locked,
    PetState(retired: true) => MinigameRefusal.retired,
    PetState(sick: true) => MinigameRefusal.sick,
    PetState(energy: < minigameMinEnergy) => MinigameRefusal.lowEnergy,
    PetState(mood: < minigameMinMood) => MinigameRefusal.lowMood,
    _ => null,
  };

  /// [pet] after a play of [game] that ended at [now] with [score], from 0
  /// to 1.
  ///
  /// [refusal] is for the start of a play and isn't checked again: a pet that
  /// got sick or tired during it, or retired, still gets its reward. A sick pet doesn't
  /// grow, though, and the play doesn't count towards the daily plays.
  ///
  /// Mood raised by the play can answer a low need ([Bond.reward]).
  static MinigameReward finish(
    PetState pet,
    Minigame game,
    double score,
    DateTime now,
  ) {
    if (!(score >= 0 && score <= 1)) {
      throw ArgumentError.value(score, 'score', 'must be from 0 to 1');
    }
    if (pet.stage.index < minigameStage.index) {
      throw StateError('Minigames are locked for a ${pet.stage.name}');
    }
    final today = countingDay(pet.minigamePlays.day, now);
    final counts = pet.minigamePlays.day == today
        ? pet.minigamePlays.counts
        : const <Minigame, int>{};
    final earlier = counts[game] ?? 0;
    final coins =
        minigameMinCoins +
        (score * (minigameMaxCoins - minigameMinCoins)).round();

    var played = Wallet.earn(pet, coins).copyWith(
      energy: pet.energy - minigameEnergyCost,
      hygiene: pet.hygiene - minigameHygieneCost,
      mood: pet.mood + minigameMood,
    );
    if (!pet.sick) {
      played =
          _grow(
            played,
            game,
            (score * minigameMaxGrowth * _growthShare(earlier)).round(),
          ).copyWith(
            minigamePlays: MinigamePlays(
              day: today,
              counts: Map.unmodifiable({...counts, game: earlier + 1}),
            ),
          );
    }
    return MinigameReward(
      pet: Bond.reward(pet, played, now),
      growth: _statOf(played, game) - _statOf(pet, game),
      coins: coins,
    );
  }

  /// The share of growth a play gives after [earlier] ones the same day.
  static double _growthShare(int earlier) => switch (earlier) {
    < fullGrowthPlays => 1,
    < fullGrowthPlays + halfGrowthPlays => 0.5,
    _ => 0,
  };

  static int _statOf(PetState pet, Minigame game) => switch (game) {
    Minigame.catchFruit => pet.agility,
    Minigame.memorySong => pet.smarts,
    Minigame.tugOfWar => pet.strength,
  };

  static PetState _grow(PetState pet, Minigame game, int growth) =>
      switch (game) {
        Minigame.catchFruit => pet.copyWith(agility: pet.agility + growth),
        Minigame.memorySong => pet.copyWith(smarts: pet.smarts + growth),
        Minigame.tugOfWar => pet.copyWith(strength: pet.strength + growth),
      };
}
