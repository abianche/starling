import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/save.dart';
import 'flavor.dart';
import 'save.dart';

/// Gives the current time.
typedef Clock = DateTime Function();

/// The device clock, in local time. Only [clockProvider] and [ClockOffset]
/// read it; tests override it with a fake clock.
final deviceClockProvider = Provider<Clock>((ref) => DateTime.now);

/// The game's clock, in local time: the device clock moved by
/// [clockOffsetProvider].
final clockProvider = Provider<Clock>((ref) {
  final device = ref.watch(deviceClockProvider);
  final offset = ref.watch(clockOffsetProvider);
  return () => device().add(offset);
});

/// How far the game's clock is ahead of the device's; always zero without the
/// debug tools.
final clockOffsetProvider = NotifierProvider<ClockOffset, Duration>(
  ClockOffset.new,
);

/// Moved by the debug tools' time jumps. A save from after a jump has a
/// `lastSeen` in the future, so with the debug tools the clock starts from
/// there and the pet keeps ageing.
class ClockOffset extends Notifier<Duration> {
  @override
  Duration build() {
    if (!ref.watch(debugToolsEnabledProvider)) return Duration.zero;
    final loaded = ref.watch(loadedSaveProvider);
    if (loaded is! Loaded) return Duration.zero;
    final ahead = loaded.save.lastSeen.difference(
      ref.watch(deviceClockProvider)(),
    );
    return ahead.isNegative ? Duration.zero : ahead;
  }

  /// Moves the game's clock [time] further ahead.
  void jump(Duration time) => state += time;

  /// Goes back to the device's time.
  void reset() => state = Duration.zero;
}
