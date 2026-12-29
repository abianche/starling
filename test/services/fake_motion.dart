import 'dart:async';
import 'dart:math' as math;

import 'package:starling/services/motion.dart';

/// Gravity on a device pitched back by 40°, as it's usually held, leaning by
/// [degrees] to the right.
Gravity leaning(double degrees) {
  final lean = degrees * math.pi / 180;
  const pitch = 40 * math.pi / 180;
  return (
    x: -9.81 * math.sin(lean),
    y: 9.81 * math.cos(lean) * math.cos(pitch),
    z: 9.81 * math.cos(lean) * math.sin(pitch),
  );
}

/// A device moved by the test.
class FakeMotion implements Motion {
  final _readings = StreamController<Gravity>.broadcast(sync: true);

  bool screenOn = false;

  bool get sensorUsed => _readings.hasListener;

  void lean(double degrees) => _readings.add(leaning(degrees));

  @override
  Stream<Gravity> get gravity => _readings.stream;

  @override
  Future<void> keepScreenOn(bool on) async => screenOn = on;
}
