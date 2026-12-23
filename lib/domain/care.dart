import 'bond.dart';
import 'pet_state.dart';
import 'sickness.dart';

/// The care the player gives the pet by hand.
enum CareAction { meal, snack, bath, cuddle, medicine }

/// Why a care action was refused.
enum CareRejection {
  /// The pet is still an egg, which only needs warming.
  egg,

  /// The pet is napping or asleep for the night; only medicine can be given.
  asleep,

  /// Medicine was given to a pet that isn't sick.
  notSick,

  /// Medicine was already given for this sickness.
  medicineGiven,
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
  /// Gives [action] to [pet] at [now]. An egg refuses every action. A napping or sleeping pet refuses
  /// every care action but medicine; results are clamped to [statMax] by
  /// [PetState]. Medicine is only for a sick pet, once per sickness
  /// ([Sickness.giveMedicine]).
  ///
  /// Bond grows by the [Bond] rules: for each low need answered quickly, and
  /// for a cuddle within the daily cap.
  static CareResult apply(PetState pet, CareAction action, DateTime now) =>
      switch (action) {
        _ when pet.isEgg => const CareRejected(CareRejection.egg),
        CareAction.medicine => _medicine(pet),
        _ when pet.asleep => const CareRejected(CareRejection.asleep),
        CareAction.meal => _done(
          pet,
          pet.copyWith(
            fullness: pet.fullness + mealFullness,
            hygiene: pet.hygiene - mealHygieneCost,
          ),
          now,
        ),
        CareAction.snack => _done(
          pet,
          pet.copyWith(
            fullness: pet.fullness + snackFullness,
            mood: pet.mood + snackMood,
          ),
          now,
        ),
        CareAction.bath => _done(pet, pet.copyWith(hygiene: statMax), now),
        CareAction.cuddle => CareDone(
          Bond.cuddle(
            Bond.reward(pet, pet.copyWith(mood: pet.mood + cuddleMood), now),
            now,
          ),
        ),
      };

  /// [cared], the pet after the action, rewarded by the [Bond] rules.
  static CareResult _done(PetState pet, PetState cared, DateTime now) =>
      CareDone(Bond.reward(pet, cared, now));

  static CareResult _medicine(PetState pet) {
    if (!pet.sick) return const CareRejected(CareRejection.notSick);
    if (pet.sickness.medicine) {
      return const CareRejected(CareRejection.medicineGiven);
    }
    return CareDone(Sickness.giveMedicine(pet));
  }
}
