import 'pet_state.dart';
import 'simulator.dart';

/// The one thing the away note tells about how the pet is now.
enum AwayTopic {
  /// Sick and not yet given medicine.
  needsMedicine,

  /// Sick, given medicine, and cured by sleeping.
  needsRest,
  lowFullness,
  lowEnergy,
  lowMood,
  lowHygiene,
  well;

  /// What matters most for [pet]: sickness, else its lowest need below
  /// [lowNeedThreshold] (the first of equals), else that it's well.
  ///
  /// Null for a sleeping pet that isn't sick: its needs can't be cared for
  /// until it wakes.
  static AwayTopic? of(PetState pet) {
    if (pet.sick) return pet.sickness.medicine ? needsRest : needsMedicine;
    if (pet.asleep) return null;
    Need? lowest;
    for (final need in Need.values) {
      final value = pet.valueOf(need);
      if (value < lowNeedThreshold &&
          (lowest == null || value < pet.valueOf(lowest))) {
        lowest = need;
      }
    }
    return switch (lowest) {
      Need.fullness => lowFullness,
      Need.energy => lowEnergy,
      Need.mood => lowMood,
      Need.hygiene => lowHygiene,
      null => well,
    };
  }
}
