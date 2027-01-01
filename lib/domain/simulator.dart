import 'bond.dart';
import 'care_quality.dart';
import 'generations.dart';
import 'growth.dart';
import 'pet_state.dart';
import 'sickness.dart';
import 'sleep.dart';

/// Minutes between drops of each need while the pet is awake.
const int fullnessDecayMinutes = 12;
const int energyDecayMinutes = 15;
const int moodDecayMinutes = 10;
const int hygieneDecayMinutes = 20;

/// Decay progress units per awake minute. Asleep, a minute adds one unit, so
/// needs drop at a quarter of the awake rate.
const int _awakeUnits = 4;

/// How many times faster a Hatchling's needs drop, on top of the other rates.
const int hatchlingDecayFactor = 2;

/// Below this, a need makes Mood drop twice as fast.
const int lowNeedThreshold = 25;

/// Moves a pet forward in time.
abstract final class Simulator {
  /// The pet as it is at [to], having been [state] at [from].
  ///
  /// Steps once per wall-clock minute boundary crossed between [from] and
  /// [to], so the seconds of a short advance carry over to the next one. Time
  /// running backwards changes nothing.
  ///
  /// An egg only waits: nothing about it changes until it hatches
  /// ([Growth.hatchIfDue]), and the steps start from there.
  ///
  /// Each step applies the minute that just passed, then puts the pet to
  /// sleep or wakes it by [schedule] for its stage
  /// ([SleepSchedule.forStage]), read in [to]'s time zone, and ends a
  /// nap at full Energy or after [napMaxMinutes]. A need that drops below
  /// [lowNeedMark] is marked low from that minute ([Bond.track]), and every
  /// minute counts towards care quality ([CareQuality.track]) and towards
  /// getting sick or cured ([Sickness.track]). Last, the pet changes stage if
  /// it's old enough ([Growth.track]), so the minute counts for the old one. An
  /// Elder retires ([Generations.retireIfDue]), and nothing changes after that.
  static PetState advance(
    PetState state,
    DateTime from,
    DateTime to, {
    SleepSchedule schedule = SleepSchedule.standard,
  }) {
    var pet = Growth.hatchIfDue(state, to);
    if (pet.isEgg || pet.retired) return pet;
    final hatchedAt = pet.hatchedAt;
    final start = state.isEgg && hatchedAt!.isAfter(from) ? hatchedAt : from;
    final first = _minuteIndex(start) + 1;
    final last = _minuteIndex(to);
    for (var minute = first; minute <= last; minute++) {
      final now = DateTime.fromMillisecondsSinceEpoch(
        minute * Duration.millisecondsPerMinute,
        isUtc: to.isUtc,
      );
      final next = _rest(
        _decay(pet),
        schedule.forStage(pet.stage).isNight(now),
      );
      pet = Growth.track(
        Sickness.track(
          pet,
          CareQuality.track(pet, Bond.track(pet, next, now)),
        ),
        now,
      );
      pet = Generations.retireIfDue(pet, now);
      if (pet.retired) break;
    }
    return pet;
  }

  static int _minuteIndex(DateTime time) =>
      time.millisecondsSinceEpoch ~/ Duration.millisecondsPerMinute;

  /// One minute of decay, or of sleep, at the pet's current rest.
  static PetState _decay(PetState pet) {
    final factor = pet.stage == LifeStage.hatchling ? hatchlingDecayFactor : 1;
    final units = (pet.asleep ? 1 : _awakeUnits) * factor;
    final otherNeedLow =
        pet.fullness < lowNeedThreshold ||
        pet.energy < lowNeedThreshold ||
        pet.hygiene < lowNeedThreshold;
    final fullness = _tick(
      pet.fullness,
      pet.decay.fullness,
      units,
      fullnessDecayMinutes * _awakeUnits,
    );
    final mood = _tick(
      pet.mood,
      pet.decay.mood,
      otherNeedLow ? units * 2 : units,
      moodDecayMinutes * _awakeUnits,
    );
    final hygiene = _tick(
      pet.hygiene,
      pet.decay.hygiene,
      units,
      hygieneDecayMinutes * _awakeUnits,
    );
    var energy = pet.energy;
    var energyDrop = pet.decay.energy;
    var energyGain = pet.decay.energyGain;
    if (pet.asleep) {
      final gain = _tick(0, energyGain, 1, energyGainMinutes);
      energy -= gain.value;
      energyGain = gain.progress;
    } else {
      final drop = _tick(
        energy,
        energyDrop,
        units,
        energyDecayMinutes * _awakeUnits,
      );
      energy = drop.value;
      energyDrop = drop.progress;
    }
    return pet.copyWith(
      fullness: fullness.value,
      energy: energy,
      mood: mood.value,
      hygiene: hygiene.value,
      decay: DecayProgress(
        fullness: fullness.progress,
        energy: energyDrop,
        mood: mood.progress,
        hygiene: hygiene.progress,
        energyGain: energyGain,
      ),
    );
  }

  /// The pet's rest after a minute ending at night (or not): night sleep by
  /// the schedule, and the end of a nap at full Energy or its time limit.
  static PetState _rest(PetState pet, bool night) {
    if (night) return pet.copyWith(rest: Rest.night, napMinutes: 0);
    return switch (pet.rest) {
      Rest.night => pet.copyWith(rest: Rest.awake),
      Rest.napping
          when pet.energy >= statMax || pet.napMinutes + 1 >= napMaxMinutes =>
        pet.copyWith(rest: Rest.awake, napMinutes: 0),
      Rest.napping => pet.copyWith(napMinutes: pet.napMinutes + 1),
      Rest.awake => pet,
    };
  }

  /// Adds [units] of progress and drops the need by 1 for each full
  /// [interval]. The need is clamped at 0 by [PetState].
  static ({int value, int progress}) _tick(
    int value,
    int progress,
    int units,
    int interval,
  ) {
    final total = progress + units;
    return (value: value - total ~/ interval, progress: total % interval);
  }
}
