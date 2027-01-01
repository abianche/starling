import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../art/animation.dart';
import '../../domain/pet_state.dart';

/// What the times and the choice of gestures are drawn from. Only for show:
/// nothing of it is saved.
final gestureRandomProvider = Provider<Random>((_) => Random());

/// How a line behaves when idle: how many times longer than usual it waits
/// between gestures, and how likely each one is next to the others.
typedef Temperament = ({double wait, Map<Gesture, int> gestures});

/// The temperament of [line], which an adult keeps, Aurora included; null is a
/// pet too young to have one.
Temperament temperamentOf(Line? line) => switch (line) {
  null => (
    wait: 1,
    gestures: const {
      Gesture.lookAround: 1,
      Gesture.wingShuffle: 1,
      Gesture.tailWag: 1,
      Gesture.crestRuffle: 1,
    },
  ),
  Line.swift => (
    wait: 0.6,
    gestures: const {
      Gesture.lookAround: 1,
      Gesture.wingShuffle: 4,
      Gesture.tailWag: 1,
      Gesture.crestRuffle: 1,
    },
  ),
  Line.clever => (
    wait: 1,
    gestures: const {
      Gesture.lookAround: 4,
      Gesture.wingShuffle: 1,
      Gesture.tailWag: 1,
      Gesture.crestRuffle: 1,
    },
  ),
  Line.sturdy => (
    wait: 1.5,
    gestures: const {
      Gesture.lookAround: 1,
      Gesture.wingShuffle: 1,
      Gesture.tailWag: 4,
      Gesture.crestRuffle: 1,
    },
  ),
  // Calm: no flapping about.
  Line.gentle => (
    wait: 1.5,
    gestures: const {
      Gesture.lookAround: 2,
      Gesture.tailWag: 1,
      Gesture.crestRuffle: 2,
    },
  ),
};

/// Decides when an idle pet blinks or makes another gesture, at irregular
/// times.
class IdleGestures {
  IdleGestures(this._random);

  final Random _random;

  /// The shortest and longest wait for a blink and for any other gesture, in
  /// seconds.
  static const blinkWait = (2.0, 6.0), gestureWait = (5.0, 12.0);

  late double _untilBlink = _within(blinkWait);
  late double _untilGesture = _within(gestureWait);

  double _within((double, double) wait) =>
      wait.$1 + _random.nextDouble() * (wait.$2 - wait.$1);

  /// Lets [dt] seconds of idling pass for a pet of [line].
  void update(double dt, Line? line) {
    _untilBlink -= dt;
    _untilGesture -= dt / temperamentOf(line).wait;
  }

  /// The gesture that is due for a pet of [line], if any. Its next one is then
  /// a new wait away.
  Gesture? take(Line? line) {
    if (_untilGesture <= 0) {
      _untilGesture = _within(gestureWait);
      return _pick(temperamentOf(line).gestures);
    }
    if (_untilBlink <= 0) {
      _untilBlink = _within(blinkWait);
      return Gesture.blink;
    }
    return null;
  }

  Gesture _pick(Map<Gesture, int> gestures) {
    final bag = [
      for (final MapEntry(key: gesture, value: count) in gestures.entries)
        for (var i = 0; i < count; i++) gesture,
    ];
    return bag[_random.nextInt(bag.length)];
  }
}
