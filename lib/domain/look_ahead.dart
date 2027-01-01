import 'catch_up.dart';
import 'pet_state.dart';
import 'simulator.dart';
import 'sleep.dart';

/// A need dropping below this is worth a reminder.
const int reminderMark = 20;

/// The next need that will want the player.
class UpcomingNeed {
  const UpcomingNeed({required this.need, required this.at});

  final Need need;

  /// When to remind the player: when [need] drops below [reminderMark], or
  /// the wake-up time if that happens at night.
  final DateTime at;

  @override
  bool operator ==(Object other) =>
      other is UpcomingNeed && other.need == need && other.at == at;

  @override
  int get hashCode => Object.hash(need, at);

  @override
  String toString() => 'UpcomingNeed($need, at: $at)';
}

/// Plays out the time ahead, as if the player stayed away.
abstract final class LookAhead {
  /// The first need of [pet], as it is at [now], to drop below
  /// [reminderMark]; the first in [Need] order if two do in the same minute.
  ///
  /// A need already below the mark is skipped: the player has just seen it.
  /// So is Energy dropping as the pet falls asleep for the night, which fills
  /// it up again before the player could help.
  /// Null if nothing drops below it within [catchUpCap], the longest absence
  /// the game plays out.
  static UpcomingNeed? nextNeed(
    PetState pet,
    DateTime now, {
    SleepSchedule schedule = SleepSchedule.standard,
  }) {
    final end = now.add(catchUpCap);
    var before = pet;
    var time = now;
    while (time.isBefore(end)) {
      final minute = DateTime.fromMillisecondsSinceEpoch(
        (time.millisecondsSinceEpoch ~/ Duration.millisecondsPerMinute + 1) *
            Duration.millisecondsPerMinute,
        isUtc: now.isUtc,
      );
      final after = Simulator.advance(before, time, minute, schedule: schedule);
      final hours = schedule.forStage(before.stage);
      final night = hours.isNight(minute);
      for (final need in Need.values) {
        if (night && need == Need.energy) continue;
        if (before.valueOf(need) >= reminderMark &&
            after.valueOf(need) < reminderMark) {
          return UpcomingNeed(
            need: need,
            at: night ? hours.nextWakeUp(minute) : minute,
          );
        }
      }
      before = after;
      time = minute;
    }
    return null;
  }
}
