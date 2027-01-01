import 'package:flutter_test/flutter_test.dart';
import 'package:starling/domain/minigame.dart';
import 'package:starling/domain/pet_state.dart';

import 'raised_pet.dart';

final _noon = DateTime(2026, 12, 20, 12);

/// [pet] after [times] perfect plays of [game], and the growth of each.
({PetState pet, List<int> growth}) _play(
  PetState pet,
  Minigame game,
  int times, {
  DateTime? at,
}) {
  final growth = <int>[];
  var current = pet;
  for (var i = 0; i < times; i++) {
    final reward = Minigames.finish(current, game, 1, at ?? _noon);
    growth.add(reward.growth);
    current = reward.pet;
  }
  return (pet: current, growth: growth);
}

void main() {
  group('refusal', () {
    test('minigames unlock at Fledgling', () {
      for (final stage in LifeStage.values) {
        final pet = stage == LifeStage.egg
            ? PetState.newEgg(_noon, seed: 1)
            : raisedPet.copyWith(stage: stage);
        final locked = stage == LifeStage.egg || stage == LifeStage.hatchling;

        expect(
          Minigames.refusal(pet),
          locked ? MinigameRefusal.locked : isNull,
          reason: stage.name,
        );
      }
    });

    test('below 20 Energy', () {
      expect(
        Minigames.refusal(raisedPet.copyWith(energy: 19)),
        MinigameRefusal.lowEnergy,
      );
      expect(Minigames.refusal(raisedPet.copyWith(energy: 20)), isNull);
    });

    test('below 20 Mood', () {
      expect(
        Minigames.refusal(raisedPet.copyWith(mood: 19)),
        MinigameRefusal.lowMood,
      );
      expect(Minigames.refusal(raisedPet.copyWith(mood: 20)), isNull);
    });

    test('while sick, before any low need', () {
      expect(
        Minigames.refusal(raisedPet.copyWith(sick: true, energy: 0, mood: 0)),
        MinigameRefusal.sick,
      );
    });

    test('once retired, however well it is', () {
      expect(
        Minigames.refusal(raisedPet.copyWith(retired: true)),
        MinigameRefusal.retired,
      );
    });

    test('a napping or sleeping pet plays', () {
      for (final rest in [Rest.napping, Rest.night]) {
        expect(Minigames.refusal(raisedPet.copyWith(rest: rest)), isNull);
      }
    });
  });

  group('reward', () {
    for (final (score, growth, coins) in [
      (0.0, 0, 5),
      (0.5, 3, 13),
      (1.0, 6, 20),
    ]) {
      test('a score of $score gives +$growth and $coins coins', () {
        final reward = Minigames.finish(
          raisedPet,
          Minigame.catchFruit,
          score,
          _noon,
        );

        expect(reward.growth, growth);
        expect(reward.coins, coins);
        expect(reward.pet.agility, growth);
        expect(reward.pet.coins, startingCoins + coins);
      });
    }

    for (final (game, stats) in [
      (Minigame.catchFruit, [6, 0, 0]),
      (Minigame.memorySong, [0, 6, 0]),
      (Minigame.tugOfWar, [0, 0, 6]),
    ]) {
      test('${game.name} grows only its own stat', () {
        final pet = Minigames.finish(raisedPet, game, 1, _noon).pet;

        expect([pet.agility, pet.smarts, pet.strength], stats);
        expect(pet.bond, 0);
      });
    }

    test('a play costs 10 Energy and 5 Hygiene and gives 10 Mood', () {
      final pet = Minigames.finish(
        raisedPet.copyWith(energy: 60, hygiene: 60, mood: 60),
        Minigame.tugOfWar,
        0,
        _noon,
      ).pet;

      expect([pet.energy, pet.hygiene, pet.mood], [50, 55, 70]);
      expect(pet.fullness, 100);
    });

    test('growth is what the stat could still gain', () {
      final reward = Minigames.finish(
        raisedPet.copyWith(agility: 98),
        Minigame.catchFruit,
        1,
        _noon,
      );

      expect(reward.growth, 2);
      expect(reward.pet.agility, 100);
    });

    test('a pet asleep gets it and stays asleep', () {
      final reward = Minigames.finish(
        raisedPet.copyWith(rest: Rest.night),
        Minigame.memorySong,
        1,
        _noon,
      );

      expect(reward.growth, 6);
      expect(reward.pet.rest, Rest.night);
    });

    test('a pet that got sick gets coins and Mood but no growth, and the play '
        "doesn't count", () {
      final reward = Minigames.finish(
        raisedPet.copyWith(sick: true, mood: 50),
        Minigame.catchFruit,
        1,
        _noon,
      );

      expect(reward.growth, 0);
      expect(reward.coins, 20);
      expect(reward.pet.agility, 0);
      expect(reward.pet.mood, 60);
      expect(reward.pet.minigamePlays, const MinigamePlays());
    });

    test('a low Mood raised quickly gives Bond', () {
      final pet = raisedPet.copyWith(
        mood: 25,
        bondProgress: BondProgress(
          lowSince: {Need.mood: _noon.subtract(const Duration(minutes: 5))},
        ),
      );

      final played = Minigames.finish(pet, Minigame.catchFruit, 0, _noon).pet;

      expect(played.bond, 2);
      expect(played.bondProgress.lowSince, isEmpty);
    });

    test('a need the play drops below 30 is marked low', () {
      final played = Minigames.finish(
        raisedPet.copyWith(energy: 35),
        Minigame.catchFruit,
        0,
        _noon,
      ).pet;

      expect(played.bondProgress.lowSince, {Need.energy: _noon});
    });

    test('a score outside 0 to 1 throws', () {
      for (final score in [-0.1, 1.1, double.nan]) {
        expect(
          () => Minigames.finish(raisedPet, Minigame.catchFruit, score, _noon),
          throwsArgumentError,
        );
      }
    });

    test('a play before Fledgling throws', () {
      expect(
        () => Minigames.finish(
          raisedPet.copyWith(stage: LifeStage.hatchling),
          Minigame.catchFruit,
          1,
          _noon,
        ),
        throwsStateError,
      );
    });
  });

  group('daily plays', () {
    test('three give full growth, three half, then only coins and Mood', () {
      final six = _play(raisedPet, Minigame.catchFruit, 6);
      expect(six.growth, [6, 6, 6, 3, 3, 3]);

      final seventh = Minigames.finish(
        six.pet.copyWith(mood: 50),
        Minigame.catchFruit,
        1,
        _noon,
      );
      expect(seventh.growth, 0);
      expect(seventh.coins, 20);
      expect(seventh.pet.mood, 60);
    });

    test('each minigame has its own count', () {
      final pet = _play(raisedPet, Minigame.catchFruit, 6).pet;

      expect(_play(pet, Minigame.memorySong, 1).growth, [6]);
      expect(_play(pet, Minigame.catchFruit, 1).growth, [0]);
    });

    test('they reset at local midnight', () {
      final late = DateTime(2026, 12, 20, 23, 59);
      final pet = _play(raisedPet, Minigame.catchFruit, 3, at: late).pet;

      expect(_play(pet, Minigame.catchFruit, 1, at: late).growth, [3]);
      expect(
        _play(pet, Minigame.catchFruit, 1, at: DateTime(2026, 12, 21)).growth,
        [6],
      );
    });

    test('a local day that goes back keeps the count', () {
      final pet = _play(raisedPet, Minigame.catchFruit, 3).pet;
      final dayBefore = _play(
        pet,
        Minigame.catchFruit,
        3,
        at: DateTime(2026, 12, 19, 20),
      );

      expect(dayBefore.growth, [3, 3, 3]);
      expect(_play(dayBefore.pet, Minigame.catchFruit, 1).growth, [0]);
    });
  });
}
