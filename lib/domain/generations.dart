import 'dart:math' as math;

import 'evolution.dart';
import 'pet_state.dart';

/// The time after hatching at which an Elder lays its egg and retires.
const Duration retireAge = Duration(days: 28);

/// How much of its highest growth stat a pet leaves to its egg, in points.
const int inheritedGrowth = 10;

/// The end of a pet's time with the player and the start of the next one's.
abstract final class Generations {
  /// The Elder [pet] retired if it's old enough at [now]: awake, well and with
  /// full needs, because it leaves happy. From then on time does nothing to it
  /// until the player says goodbye ([nextEgg]).
  static PetState retireIfDue(PetState pet, DateTime now) {
    final hatchedAt = pet.hatchedAt;
    if (pet.stage != LifeStage.elder ||
        pet.retired ||
        hatchedAt == null ||
        now.difference(hatchedAt) < retireAge) {
      return pet;
    }
    return pet.copyWith(
      retired: true,
      fullness: statMax,
      energy: statMax,
      mood: statMax,
      hygiene: statMax,
      rest: Rest.awake,
      napMinutes: 0,
      sick: false,
      sickness: const SicknessProgress(),
    );
  }

  /// The egg the retired [parent] leaves, laid at [now]: it has the parent's
  /// look and name, [inheritedGrowth] in the parent's highest growth stat (ties
  /// as in [Evolution.line]) and its coins, or a new game's if that's more.
  static PetState nextEgg(PetState parent, DateTime now) {
    if (!parent.retired) throw StateError('The parent has not retired');
    final line = Evolution.line(
      agility: parent.agility,
      smarts: parent.smarts,
      strength: parent.strength,
      bond: parent.bond,
    );
    int start(Line of) => line == of ? inheritedGrowth : statMin;
    return PetState.egg(
      laidAt: now,
      genome: parent.genome,
      seed: parent.seed,
      name: parent.name,
      agility: start(Line.swift),
      smarts: start(Line.clever),
      strength: start(Line.sturdy),
      bond: start(Line.gentle),
      coins: math.max(parent.coins, startingCoins),
    );
  }
}
