import 'dart:math' as math;

/// One run of Tug of War: the beats, the rope and the score. It draws nothing.
///
/// Each beat gives one pull: to the pet if the player taps in time, to the
/// rival if the tap is off or never comes. A tap counts for the beat nearest to
/// it, and any further tap out of time is another pull for the rival, so tapping
/// wildly doesn't win.
class TugOfWarRun {
  /// How long a run lasts, in seconds.
  static const length = 30.0;

  /// How far from a beat, before or after, a tap is still in time.
  static const window = 0.15;

  /// The first beat, and the latest one possible. The rest of the run shows
  /// where the rope ended up.
  static const _firstBeat = 2.0;
  static const _lastBeat = 29.2;

  /// The seconds from one beat to the next, at the start and the end of a run.
  static const _gaps = (1.0, 0.6);

  /// How long before the first beat, and after the last, taps start and stop
  /// counting.
  static const _spare = 0.3;

  /// How long a run stands still after a pause.
  static const _restTime = 1.0;

  /// When each beat falls, in seconds from the start.
  static final List<double> beats = List.unmodifiable(_plan());

  double _time = 0;
  double _rest = 0;

  /// How many of [beats] can't be tapped any more.
  int _passed = 0;

  /// The beat of the last tap that counted, or -1 before the first.
  int _tapped = -1;

  /// The pulls to the pet minus those to the rival.
  int _pulls = 0;

  double? _lastHit;
  double? _lastMiss;

  /// Seconds since the start.
  double get time => _time;

  bool get over => _time >= length;

  /// Where the rope is: 0 in the middle, 1 all the way to the pet and -1 all
  /// the way to the rival. Only a hit on every beat gets it to 1.
  double get rope => _pulls / beats.length;

  /// From 0 to 1, by where the rope is.
  double get score => (rope + 1) / 2;

  /// Seconds since the last tap in time, or null before the first.
  double? get sinceHit => _since(_lastHit);

  /// Seconds since the rival last pulled, or null before the first time.
  double? get sinceMiss => _since(_lastMiss);

  double? _since(double? moment) => moment == null ? null : _time - moment;

  /// Whether a tap now would be in time.
  bool get onBeat =>
      _passed < beats.length && (beats[_passed] - _time).abs() <= window;

  /// How close the next beat is, from 0 at the one before it to 1 on the beat;
  /// null once all of them have fallen.
  double? get approach {
    final next = beats.indexWhere((beat) => beat >= _time);
    if (next < 0) return null;
    final gap = next == 0 ? _gaps.$1 : beats[next] - beats[next - 1];
    return math.max(0, 1 - (beats[next] - _time) / gap);
  }

  /// Moves the run on by [dt] seconds.
  void update(double dt) {
    final rested = math.min(_rest, dt);
    _rest -= rested;
    _time = math.min(_time + dt - rested, length);
    while (_passed < beats.length && _time > beats[_passed] + window) {
      if (_tapped < _passed) _miss();
      _passed++;
    }
  }

  /// The player taps.
  void tap() {
    if (over || _rest > 0) return;
    final beat = _nearestBeat();
    if (beat == null) return;
    final inTime = (beats[beat] - _time).abs() <= window;
    if (_tapped < beat) {
      _tapped = beat;
      if (inTime) {
        _pulls++;
        _lastHit = _time;
      } else if (beat >= _passed) {
        _miss();
      }
      // Else it's just late: the rival has already pulled for this beat.
    } else if (!inTime) {
      _miss();
    }
  }

  /// Stands still for a moment, for a player who comes back from a pause to
  /// find the beat again.
  void rest() => _rest = _restTime;

  void _miss() {
    _pulls = math.max(_pulls - 1, -beats.length);
    _lastMiss = _time;
  }

  /// The beat a tap now is for, or null well before the first one and well
  /// after the last.
  int? _nearestBeat() {
    if (_time < beats.first - _spare || _time > beats.last + _spare) {
      return null;
    }
    var nearest = 0;
    for (var beat = 1; beat < beats.length; beat++) {
      if ((beats[beat] - _time).abs() < (beats[nearest] - _time).abs()) {
        nearest = beat;
      }
    }
    return nearest;
  }

  static Iterable<double> _plan() sync* {
    for (
      var beat = _firstBeat;
      beat <= _lastBeat;
      beat += _gaps.$1 + (_gaps.$2 - _gaps.$1) * beat / length
    ) {
      yield beat;
    }
  }
}
