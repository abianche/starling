import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:starling/art/animation.dart';
import 'package:starling/domain/pet_state.dart';
import 'package:starling/game/room/idle_gestures.dart';

const _step = 0.05;

/// When each gesture of a pet of [line] came in an hour of idling.
List<(double, Gesture)> _hour(Line? line) {
  final idle = IdleGestures(Random(1));
  final made = <(double, Gesture)>[];
  for (var i = 0; i < 3600 / _step; i++) {
    idle.update(_step, line);
    if (idle.take(line) case final gesture?) made.add((i * _step, gesture));
  }
  return made;
}

/// The seconds between each of [times] and the next.
List<double> _waits(Iterable<double> times) {
  final all = times.toList();
  return [for (var i = 1; i < all.length; i++) all[i] - all[i - 1]];
}

Map<Gesture, int> _counts(Line? line) {
  final counts = {for (final gesture in Gesture.values) gesture: 0};
  for (final (_, gesture) in _hour(line)) {
    counts[gesture] = counts[gesture]! + 1;
  }
  return counts..remove(Gesture.blink);
}

int _total(Line? line) => _counts(line).values.reduce((a, b) => a + b);

void main() {
  test('blinks and gestures come at irregular times within their limits', () {
    final made = _hour(null);
    for (final (times, (shortest, longest)) in [
      (
        [
          for (final (time, gesture) in made)
            if (gesture == Gesture.blink) time,
        ],
        IdleGestures.blinkWait,
      ),
      (
        [
          for (final (time, gesture) in made)
            if (gesture != Gesture.blink) time,
        ],
        IdleGestures.gestureWait,
      ),
    ]) {
      final waits = _waits(times);
      // Two due at once come one after the other.
      expect(waits.reduce(min), greaterThanOrEqualTo(shortest - 2 * _step));
      expect(waits.reduce(max), lessThanOrEqualTo(longest + 2 * _step));
      expect(
        {for (final wait in waits) wait.round()}.length,
        greaterThan(3),
      );
    }
  });

  test('the young make every gesture about as often', () {
    final counts = _counts(null).values;
    expect(counts.reduce(max), lessThan(2 * counts.reduce(min)));
  });

  test('each line has a favourite gesture', () {
    for (final (line, favourite) in const [
      (Line.swift, Gesture.wingShuffle),
      (Line.clever, Gesture.lookAround),
      (Line.sturdy, Gesture.tailWag),
    ]) {
      final counts = _counts(line);
      final most = counts.remove(favourite)!;
      expect(most, greaterThan(counts.values.reduce(max)), reason: line.name);
    }
  });

  test('Swift is lively, Sturdy and Gentle are calm', () {
    expect(_total(Line.swift), greaterThan(_total(Line.clever)));
    expect(_total(Line.sturdy), lessThan(_total(Line.clever)));
    expect(_total(Line.gentle), lessThan(_total(Line.clever)));
    expect(_counts(Line.gentle)[Gesture.wingShuffle], 0);
  });
}
