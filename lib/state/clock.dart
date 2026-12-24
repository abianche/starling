import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/save.dart';
import 'flavor.dart';
import 'save.dart';

/// Gives the current time.
typedef Clock = DateTime Function();

/// The device clock, in local time. Only [clockProvider] and
/// [GameTimeNotifier] read it; tests override it with a fake clock.
final deviceClockProvider = Provider<Clock>((ref) => DateTime.now);

/// The game's clock, in local time: the device clock moved and sped up by
/// [gameTimeProvider].
final clockProvider = Provider<Clock>((ref) {
  final device = ref.watch(deviceClockProvider);
  final time = ref.watch(gameTimeProvider);
  return () => time.at(device());
});

/// The speeds the debug panel offers. At 1440, a minute is a day.
const List<int> timeSpeeds = [1, 60, 1440];

/// How the game's time follows the device's: [ahead] of it at the device time
/// [since], and running [speed] times as fast from there.
@immutable
class GameTime {
  const GameTime({
    required this.since,
    this.ahead = Duration.zero,
    this.speed = 1,
  });

  final DateTime since;
  final Duration ahead;
  final int speed;

  /// The game's time when the device's is [device].
  DateTime at(DateTime device) =>
      device.add(ahead + device.difference(since) * (speed - 1));

  /// The device's time when the game's is [game].
  DateTime deviceTimeAt(DateTime game) =>
      since.add(game.difference(since.add(ahead)) ~/ speed);
}

/// The device's time at normal speed, unless the debug tools change it.
final gameTimeProvider = NotifierProvider<GameTimeNotifier, GameTime>(
  GameTimeNotifier.new,
);

/// Changed by the debug tools' time jumps and speed. A save from after either
/// has a `lastSeen` in the future, so with the debug tools the clock starts
/// from there, at normal speed, and the pet keeps ageing.
class GameTimeNotifier extends Notifier<GameTime> {
  @override
  GameTime build() {
    final now = ref.watch(deviceClockProvider)();
    final normal = GameTime(since: now);
    if (!ref.watch(debugToolsEnabledProvider)) return normal;
    final loaded = ref.watch(loadedSaveProvider);
    if (loaded is! Loaded) return normal;
    final ahead = loaded.save.lastSeen.difference(now);
    return ahead.isNegative ? normal : GameTime(since: now, ahead: ahead);
  }

  /// Moves the game's clock [time] further ahead.
  void jump(Duration time) => state = GameTime(
    since: state.since,
    ahead: state.ahead + time,
    speed: state.speed,
  );

  /// Runs the game's clock at [speed] from its current time on.
  void setSpeed(int speed) {
    final now = ref.read(deviceClockProvider)();
    state = GameTime(
      since: now,
      ahead: state.at(now).difference(now),
      speed: speed,
    );
  }

  /// Goes back to the device's time, keeping the speed from there on.
  void reset() => state = GameTime(
    since: ref.read(deviceClockProvider)(),
    speed: state.speed,
  );
}
