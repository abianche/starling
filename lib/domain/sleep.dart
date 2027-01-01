import 'bond.dart';
import 'pet_state.dart';

/// How much earlier an Elder falls asleep, and how much later it wakes up, in
/// minutes.
const int elderExtraSleepMinutes = 60;

/// The longest a nap lasts, in minutes.
const int napMaxMinutes = 60;

/// Minutes of sleep that raise Energy by 1.
const int energyGainMinutes = 3;

/// The local hours the pet sleeps at night.
class SleepSchedule {
  const SleepSchedule({required this.fallAsleep, required this.wakeUp});

  /// When the pet falls asleep, as minutes after local midnight.
  final int fallAsleep;

  /// When the pet wakes up, as minutes after local midnight.
  final int wakeUp;

  /// Asleep from 22:00 to 07:00.
  static const standard = SleepSchedule(
    fallAsleep: 22 * Duration.minutesPerHour,
    wakeUp: 7 * Duration.minutesPerHour,
  );

  /// The hours a pet in [stage] sleeps: an Elder's night is longer by
  /// [elderExtraSleepMinutes] at each end.
  SleepSchedule forStage(LifeStage stage) => stage == LifeStage.elder
      ? SleepSchedule(
          fallAsleep:
              (fallAsleep - elderExtraSleepMinutes) % Duration.minutesPerDay,
          wakeUp: (wakeUp + elderExtraSleepMinutes) % Duration.minutesPerDay,
        )
      : this;

  /// Whether [time], read in its own time zone, falls inside the night.
  bool isNight(DateTime time) {
    final minute = time.hour * Duration.minutesPerHour + time.minute;
    if (fallAsleep <= wakeUp) {
      return minute >= fallAsleep && minute < wakeUp;
    }
    return minute >= fallAsleep || minute < wakeUp;
  }

  /// The first time after [now] the pet falls asleep, in [now]'s time zone.
  DateTime nextBedtime(DateTime now) => _next(now, fallAsleep);

  /// The first time after [now] the pet wakes up, in [now]'s time zone.
  DateTime nextWakeUp(DateTime now) => _next(now, wakeUp);

  /// The first time after [now] that is [minute] minutes past midnight.
  static DateTime _next(DateTime now, int minute) {
    DateTime on(int day) => now.copyWith(
      day: day,
      hour: minute ~/ Duration.minutesPerHour,
      minute: minute % Duration.minutesPerHour,
      second: 0,
      millisecond: 0,
      microsecond: 0,
    );
    final today = on(now.day);
    return today.isAfter(now) ? today : on(now.day + 1);
  }
}

/// The player's sleep actions.
abstract final class Sleep {
  /// Starts a nap at [now]. Only an awake, hatched pet below full Energy can nap; any
  /// other pet is returned unchanged.
  ///
  /// A nap answers low Energy, so it gives Bond by [Bond.answer].
  static PetState startNap(PetState pet, DateTime now) {
    if (pet.isEgg || pet.rest != Rest.awake || pet.energy >= statMax) {
      return pet;
    }
    return Bond.answer(
      pet.copyWith(rest: Rest.napping, napMinutes: 0),
      Need.energy,
      now,
    );
  }

  /// Wakes a napping pet. A pet asleep for the night keeps sleeping.
  static PetState wake(PetState pet) {
    if (pet.rest != Rest.napping) return pet;
    return pet.copyWith(rest: Rest.awake, napMinutes: 0);
  }
}
