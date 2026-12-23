import 'bond.dart';
import 'pet_state.dart';

/// The health the debug panel can give the pet.
enum DebugHealth {
  well,
  sick,

  /// Sick, with medicine given but no sleep since.
  medicated;

  /// The health of [pet].
  static DebugHealth of(PetState pet) => switch (pet) {
    PetState(sick: false) => well,
    PetState(sickness: SicknessProgress(medicine: true)) => medicated,
    _ => sick,
  };
}

/// Sets parts of the pet's state directly, for the debug panel. Keeps what
/// the rules remember in step, so the pet carries on as if it got there by
/// itself. An egg has no needs, rest or health to set, so it's returned
/// unchanged.
abstract final class DebugEdit {
  /// [pet] with [need] at [value]. A need dropping low is marked at [now],
  /// and one raised gives no Bond ([Bond.track]).
  static PetState need(PetState pet, Need need, int value, DateTime now) =>
      pet.isEgg
      ? pet
      : Bond.track(
          pet,
          switch (need) {
            Need.fullness => pet.copyWith(fullness: value),
            Need.energy => pet.copyWith(energy: value),
            Need.mood => pet.copyWith(mood: value),
            Need.hygiene => pet.copyWith(hygiene: value),
          },
          now,
        );

  /// [pet] awake, or at the start of a nap.
  static PetState rest(PetState pet, {required bool napping}) => pet.isEgg
      ? pet
      : pet.copyWith(rest: napping ? Rest.napping : Rest.awake, napMinutes: 0);

  /// [pet] with [health], and its sickness counts started over.
  static PetState health(PetState pet, DebugHealth health) => pet.isEgg
      ? pet
      : pet.copyWith(
          sick: health != DebugHealth.well,
          sickness: SicknessProgress(
            medicine: health == DebugHealth.medicated,
          ),
        );
}
