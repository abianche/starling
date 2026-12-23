import 'care_quality.dart';
import 'pet_state.dart';

/// The time after hatching at which each later stage starts.
const Duration fledglingAge = Duration(days: 1);
const Duration juvenileAge = Duration(days: 4);
const Duration adultAge = Duration(days: 11);

/// The life stages: hatching, then growing up in real time since the hatch.
abstract final class Growth {
  /// The egg [pet] hatched at [now] into a Hatchling, with a new care quality
  /// count.
  static PetState hatch(PetState pet, DateTime now) {
    if (pet.stage != LifeStage.egg) throw StateError('Already hatched');
    return CareQuality.reset(
      pet,
    ).pet.copyWith(stage: LifeStage.hatchling, hatchedAt: now);
  }

  /// [pet] in the stage its age at [now] calls for. An egg stays an egg and a
  /// pet never goes back a stage.
  ///
  /// Every stage change resets care quality, and finishing the Juvenile stage
  /// keeps its percent. After a long absence several stages can pass at once;
  /// one with no minutes lived finishes at 100%.
  static PetState track(PetState pet, DateTime now) {
    final hatchedAt = pet.hatchedAt;
    if (hatchedAt == null) return pet;
    final due = _stageAt(now.difference(hatchedAt));
    var grown = pet;
    while (grown.stage.index < due.index) {
      final finished = grown.stage;
      final (pet: next, :quality) = CareQuality.reset(grown);
      grown = next.copyWith(
        stage: LifeStage.values[finished.index + 1],
        juvenileCareQuality: finished == LifeStage.juvenile ? quality : null,
      );
    }
    return grown;
  }

  static LifeStage _stageAt(Duration age) => switch (age) {
    >= adultAge => LifeStage.adult,
    >= juvenileAge => LifeStage.juvenile,
    >= fledglingAge => LifeStage.fledgling,
    _ => LifeStage.hatchling,
  };
}
