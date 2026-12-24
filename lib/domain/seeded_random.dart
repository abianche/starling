/// A small random number generator (SplitMix64) whose sequence never changes.
///
/// `dart:math`'s `Random` can give other numbers for a seed after a Dart
/// update, which would turn a seed into another pet.
class SeededRandom {
  /// Numbers for [seed]. Each [stream] of a seed is its own sequence, so
  /// drawing more or fewer numbers from one doesn't move the others.
  SeededRandom(int seed, {int stream = 0})
    : _state =
          RangeError.checkValueInInterval(seed, 0, maxSeed, 'seed') |
          RangeError.checkValueInInterval(stream, 0, maxStream, 'stream') << 32;

  /// The highest seed; the lowest is 0.
  static const int maxSeed = 0xFFFFFFFF;

  /// The highest stream; the lowest is 0.
  static const int maxStream = 0x7FFFFFFF;

  int _state;

  /// The next 64 random bits, as a signed integer.
  int nextBits() {
    _state += 0x9E3779B97F4A7C15;
    var z = _state;
    z = (z ^ (z >>> 30)) * 0xBF58476D1CE4E5B9;
    z = (z ^ (z >>> 27)) * 0x94D049BB133111EB;
    return z ^ (z >>> 31);
  }

  /// A whole number from 0 up to, but not including, [max].
  int nextInt(int max) => (nextBits() >>> 1) % max;
}
