import 'pet_state.dart';
import 'simulator.dart';
import 'sleep.dart';

/// The longest absence the simulator plays out on resume.
const Duration catchUpCap = Duration(hours: 48);

/// The shortest absence the away note is shown for.
const Duration awayNoteMinimum = Duration(minutes: 30);

/// What happened while the player was away, as data for the away note.
class AwaySummary {
  const AwaySummary({
    required this.away,
    required this.simulated,
    required this.before,
    required this.after,
    required this.slept,
    required this.gotSick,
  });

  /// The real time since the last visit; zero if the clock moved back.
  final Duration away;

  /// The time actually simulated: [away] capped at [catchUpCap].
  final Duration simulated;

  /// The pet as it was left.
  final PetState before;

  /// The pet now, after catching up.
  final PetState after;

  /// Whether the pet napped or slept at night during the simulated time.
  final bool slept;

  /// Whether the pet fell sick during the simulated time.
  final bool gotSick;

  /// Whether the player was away long enough for the away note.
  bool get deservesNote => away >= awayNoteMinimum;
}

/// Plays out the time since the player's last visit.
abstract final class CatchUp {
  /// The pet at [now], having been [state] at [lastSeen].
  ///
  /// Simulates at most the last [catchUpCap] before [now], so the pet's rest
  /// matches the current time. If [now] is before [lastSeen] the pet is
  /// unchanged.
  static AwaySummary run(
    PetState state,
    DateTime lastSeen,
    DateTime now, {
    SleepSchedule schedule = SleepSchedule.standard,
  }) {
    final away = now.isAfter(lastSeen)
        ? now.difference(lastSeen)
        : Duration.zero;
    final simulated = away > catchUpCap ? catchUpCap : away;
    var time = now.subtract(simulated);
    var pet = state;
    var slept = false;
    // One minute at a time, so the pet's rest in every minute can be seen;
    // split advances give the same pet as one long one.
    while (time.isBefore(now)) {
      final boundary = DateTime.fromMillisecondsSinceEpoch(
        (time.millisecondsSinceEpoch ~/ Duration.millisecondsPerMinute + 1) *
            Duration.millisecondsPerMinute,
        isUtc: now.isUtc,
      );
      final next = boundary.isBefore(now) ? boundary : now;
      slept = slept || pet.asleep;
      pet = Simulator.advance(pet, time, next, schedule: schedule);
      time = next;
    }
    return AwaySummary(
      away: away,
      simulated: simulated,
      before: state,
      after: pet,
      slept: slept,
      gotSick: !state.sick && pet.sick,
    );
  }
}
