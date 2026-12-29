import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:starling/game/minigames/catch/tilt.dart';
import 'package:starling/services/motion.dart';

import '../../../services/fake_motion.dart';

void main() {
  Matcher degrees(double value) => closeTo(value * math.pi / 180, 1e-6);

  test('is level before and at the first reading, however it is held', () {
    final tilt = Tilt();
    expect(tilt.angle, 0);
    tilt.add(leaning(12));
    expect(tilt.angle, 0);
  });

  test('measures from the angle of the first reading', () {
    final tilt = Tilt()
      ..add(leaning(12))
      ..add(leaning(22));
    expect(tilt.angle, degrees(10));
    tilt.add(leaning(-3));
    expect(tilt.angle, degrees(-15));
  });

  test('works on a device lying flat', () {
    final tilt = Tilt()
      ..add((x: 0, y: 0, z: 9.81))
      ..add((
        x: -9.81 * math.sin(math.pi / 18),
        y: 0,
        z: 9.81 * math.cos(math.pi / 18),
      ));
    expect(tilt.angle, degrees(10));
  });

  // Which way gravity points when each edge of the device is up, and after
  // turning it 10° clockwise as the player sees it.
  final (s, c) = (
    9.81 * math.sin(math.pi / 18),
    9.81 * math.cos(math.pi / 18),
  );
  for (final (edge, Gravity start, Gravity turned) in [
    ('top', (x: 0, y: 9.81, z: 0), (x: -s, y: c, z: 0)),
    ('right', (x: 9.81, y: 0, z: 0), (x: c, y: s, z: 0)),
    ('bottom', (x: 0, y: -9.81, z: 0), (x: s, y: -c, z: 0)),
    ('left', (x: -9.81, y: 0, z: 0), (x: -c, y: -s, z: 0)),
  ]) {
    test('leans right when turned clockwise with the $edge edge up', () {
      final tilt = Tilt()
        ..add(start)
        ..add(turned);
      expect(tilt.angle, degrees(10));
    });
  }

  test('ignores a reading in free fall', () {
    final tilt = Tilt()
      ..add((x: 0, y: 0, z: 0))
      ..add(leaning(5))
      ..add(leaning(15))
      ..add((x: 0.1, y: 0, z: 0));
    expect(tilt.angle, degrees(10));
  });
}
