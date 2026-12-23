import 'care_quality.dart';
import 'pet_state.dart';

/// The time after hatching at which each later stage starts.
const Duration fledglingAge = Duration(days: 1);
const Duration juvenileAge = Duration(days: 4);
const Duration adultAge = Duration(days: 11);

/// The life stages: warming and hatching the egg, then growing up in real time since the hatch.
abstract final class Growth {
  /// The egg [pet] warmed by a tap at [now], which makes it hatch
  /// [warmTapTime] sooner, at once if that time has come. Only the first
  /// [maxWarmTaps] count; a hatched pet is unchanged.
  static PetState warm(PetState pet, DateTime now) {
    final egg = pet.egg;
    if (egg == null || egg.warmTaps >= maxWarmTaps) return pet;
    return hatchIfDue(
      pet.copyWith(
        egg: EggProgress(laidAt: egg.laidAt, warmTaps: egg.warmTaps + 1),
      ),
      now,
    );
  }

  /// [pet] hatched if it's an egg whose time has come by [now]. It hatches at
  /// the time it was due, however long ago that was.
  static PetState hatchIfDue(PetState pet, DateTime now) {
    final due = pet.egg?.hatchesAt;
    return due == null || due.isAfter(now) ? pet : hatch(pet, due);
  }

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
