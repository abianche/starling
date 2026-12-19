import 'pet_state.dart';

/// The care the player gives the pet by hand.
enum CareAction { meal, snack, bath, cuddle }

/// Why a care action was refused.
enum CareRejection {
  /// The pet is asleep for the night; only medicine can be given.
  asleepAtNight,
}

/// The outcome of a care action: the cared-for pet, or why it was refused.
sealed class CareResult {
  const CareResult();
}

/// The action was given; [pet] is the pet afterwards.
final class CareDone extends CareResult {
  const CareDone(this.pet);

  final PetState pet;
}

/// The action was refused for [reason]; the pet is unchanged.
final class CareRejected extends CareResult {
  const CareRejected(this.reason);

  final CareRejection reason;
}

/// Fullness a meal adds.
const int mealFullness = 40;

/// Hygiene a meal takes away.
const int mealHygieneCost = 5;

/// Fullness a snack adds.
const int snackFullness = 15;

/// Mood a snack adds.
const int snackMood = 3;

/// Mood a cuddle adds.
const int cuddleMood = 5;

/// The player's care actions.
abstract final class Care {
  /// Gives [action] to [pet]. A pet asleep for the night refuses every care
  /// action; results are clamped to [statMax] by [PetState].
  static CareResult apply(PetState pet, CareAction action) {
    if (pet.rest == Rest.night) {
      return const CareRejected(CareRejection.asleepAtNight);
    }
    return CareDone(switch (action) {
      CareAction.meal => pet.copyWith(
        fullness: pet.fullness + mealFullness,
        hygiene: pet.hygiene - mealHygieneCost,
      ),
      CareAction.snack => pet.copyWith(
        fullness: pet.fullness + snackFullness,
        mood: pet.mood + snackMood,
      ),
      CareAction.bath => pet.copyWith(hygiene: statMax),
      CareAction.cuddle => pet.copyWith(mood: pet.mood + cuddleMood),
    });
  }
}
