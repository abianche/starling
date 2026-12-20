import 'package:starling/state/clock.dart';

/// A clock that only moves when a test moves it.
class FakeClock {
  FakeClock(this.now);

  DateTime now;

  void advance(Duration duration) => now = now.add(duration);

  Clock get clock =>
      () => now;
}
