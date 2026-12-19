import 'pet_state.dart';

/// Minutes between drops of each need while the pet is awake.
const int fullnessDecayMinutes = 12;
const int energyDecayMinutes = 15;
const int moodDecayMinutes = 10;
const int hygieneDecayMinutes = 20;

/// Below this, a need makes Mood drop twice as fast.
const int lowNeedThreshold = 25;

/// Moves a pet forward in time.
abstract final class Simulator {
  /// The pet as it is at [to], having been [state] at [from].
  ///
  /// Steps once per wall-clock minute boundary crossed between [from] and
  /// [to], so the seconds of a short advance carry over to the next one. Time
  /// running backwards changes nothing.
  static PetState advance(PetState state, DateTime from, DateTime to) {
    final steps = _minuteIndex(to) - _minuteIndex(from);
    var pet = state;
    for (var i = 0; i < steps; i++) {
      pet = _step(pet);
    }
    return pet;
  }

  static int _minuteIndex(DateTime time) =>
      time.millisecondsSinceEpoch ~/ Duration.millisecondsPerMinute;

  static PetState _step(PetState pet) {
    final otherNeedLow =
        pet.fullness < lowNeedThreshold ||
        pet.energy < lowNeedThreshold ||
        pet.hygiene < lowNeedThreshold;
    final fullness = _tick(
      pet.fullness,
      pet.decay.fullness,
      1,
      fullnessDecayMinutes,
    );
    final energy = _tick(pet.energy, pet.decay.energy, 1, energyDecayMinutes);
    final mood = _tick(
      pet.mood,
      pet.decay.mood,
      otherNeedLow ? 2 : 1,
      moodDecayMinutes,
    );
    final hygiene = _tick(
      pet.hygiene,
      pet.decay.hygiene,
      1,
      hygieneDecayMinutes,
    );
    return pet.copyWith(
      fullness: fullness.value,
      energy: energy.value,
      mood: mood.value,
      hygiene: hygiene.value,
      decay: DecayProgress(
        fullness: fullness.progress,
        energy: energy.progress,
        mood: mood.progress,
        hygiene: hygiene.progress,
      ),
    );
  }

  /// Adds [minutes] of progress and drops the need by 1 for each full
  /// [interval]. The need is clamped at 0 by [PetState].
  static ({int value, int progress}) _tick(
    int value,
    int progress,
    int minutes,
    int interval,
  ) {
    final total = progress + minutes;
    return (value: value - total ~/ interval, progress: total % interval);
  }
}
