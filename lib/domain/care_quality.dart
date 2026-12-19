import 'pet_state.dart';

/// A minute counts as well kept while every need is above this.
const int careQualityMark = 25;

/// Care quality: the share of the current stage's minutes during which all
/// four needs stayed above [careQualityMark].
abstract final class CareQuality {
  /// [after] with the minute that [before] lived through counted: always as a
  /// minute of the stage, and as well kept if every need of [before] was
  /// above [careQualityMark]. Asleep or awake makes no difference.
  static PetState track(PetState before, PetState after) {
    final progress = after.careQuality;
    final well = Need.values.every(
      (need) => before.valueOf(need) > careQualityMark,
    );
    return after.copyWith(
      careQuality: CareQualityProgress(
        minutes: progress.minutes + 1,
        wellMinutes: progress.wellMinutes + (well ? 1 : 0),
      ),
    );
  }

  /// The care quality of [pet]'s current stage, from 0 to 100, rounded down
  /// so it never reaches a threshold it hasn't earned. 100 before the first
  /// minute, as nothing has been neglected yet.
  static int percent(PetState pet) {
    final progress = pet.careQuality;
    if (progress.minutes == 0) return 100;
    return progress.wellMinutes * 100 ~/ progress.minutes;
  }

  /// Starts a new count for the next stage: [pet] with an empty count, and
  /// the [percent] of the stage that just finished.
  static ({PetState pet, int quality}) reset(PetState pet) => (
    pet: pet.copyWith(careQuality: const CareQualityProgress()),
    quality: percent(pet),
  );
}
