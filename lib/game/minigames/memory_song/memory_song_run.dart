import 'dart:math' as math;

/// The four keys, each one a note of the song. Named after their shapes.
enum SongKey { circle, triangle, square, diamond }

enum SongPhase {
  /// The creature sings the sequence.
  singing,

  /// The player repeats it.
  repeating,

  /// The player got it right; the next round is about to start.
  cheering,

  /// The player got it wrong and is shown the right key, before the end.
  mistaken,
}

/// One run of Memory Song: the sequence, whose turn it is and the score. It
/// draws nothing.
class MemorySongRun {
  MemorySongRun(this._random) {
    _addNote();
  }

  /// How long a run lasts at most, in seconds.
  static const length = 60.0;

  /// The rounds that give the full score. The song goes on past them.
  static const fullScoreRounds = 8;

  /// The pause before the first note of a round.
  static const _leadIn = 0.4;

  /// The time from one note to the next: a little shorter each round, down to
  /// [_shortestBeat], which keeps a repeated key under three flashes a second.
  static const _firstBeat = 0.6;
  static const _beatStep = 0.03;
  static const _shortestBeat = 0.4;

  /// The share of a beat its key is lit for. The dark rest tells two notes on
  /// the same key apart.
  static const _litShare = 0.7;

  static const _cheerTime = 0.7;
  static const _mistakeTime = 1.2;

  /// How long a key the player pressed stays lit.
  static const _pressTime = 0.2;

  final math.Random _random;
  final List<SongKey> _sequence = [];

  double _time = 0;
  SongPhase _phase = SongPhase.singing;
  double _phaseStart = 0;

  /// How many notes of this round the player has repeated.
  int _repeated = 0;

  int _rounds = 0;
  SongKey? _pressed;
  double _pressedAt = 0;

  /// The notes of this round, in order.
  List<SongKey> get sequence => List.unmodifiable(_sequence);

  /// Seconds since the start.
  double get time => _time;

  SongPhase get phase => _phase;

  /// Seconds since [phase] started.
  double get phaseTime => _time - _phaseStart;

  /// How many notes of [sequence] the player has repeated.
  int get repeated => _repeated;

  /// The rounds the player got right.
  int get rounds => _rounds;

  /// The key the player pressed last, or null before the first.
  SongKey? get pressed => _pressed;

  bool get over =>
      _time >= length ||
      (_phase == SongPhase.mistaken && phaseTime >= _mistakeTime);

  /// From 0 to 1: the rounds the player got right, out of [fullScoreRounds].
  double get score => math.min(_rounds / fullScoreRounds, 1);

  /// The key that is lit now: the note being sung, the right one after a
  /// mistake, or else the one just pressed.
  SongKey? get lit {
    if (_phase == SongPhase.mistaken) return _sequence[_repeated];
    if (_phase == SongPhase.singing) {
      final sung = phaseTime - _leadIn;
      if (sung < 0) return null;
      final note = sung ~/ _beat;
      return sung - note * _beat < _beat * _litShare ? _sequence[note] : null;
    }
    return _time - _pressedAt < _pressTime ? _pressed : null;
  }

  double get _beat => math.max(
    _firstBeat - _beatStep * (_sequence.length - 1),
    _shortestBeat,
  );

  /// How long the creature sings this round. The player's turn starts as soon
  /// as the last key goes dark.
  double get _singTime => _leadIn + _beat * (_sequence.length - 1 + _litShare);

  /// Moves the run on by [dt] seconds.
  void update(double dt) {
    _time = math.min(_time + dt, length);
    if (_phase == SongPhase.cheering && phaseTime >= _cheerTime) {
      _addNote();
      _enter(SongPhase.singing, at: _phaseStart + _cheerTime);
    }
    if (_phase == SongPhase.singing && phaseTime >= _singTime) {
      _pressed = null;
      _enter(SongPhase.repeating, at: _phaseStart + _singTime);
    }
  }

  /// The player presses [key]. Does nothing unless it's their turn.
  void press(SongKey key) {
    if (over || _phase != SongPhase.repeating) return;
    _pressed = key;
    _pressedAt = _time;
    if (key != _sequence[_repeated]) {
      _enter(SongPhase.mistaken, at: _time);
      return;
    }
    _repeated++;
    if (_repeated == _sequence.length) {
      _rounds++;
      _enter(SongPhase.cheering, at: _time);
    }
  }

  /// Sings this round again from its first note, for a player who comes back
  /// from a pause.
  void singAgain() {
    if (_phase != SongPhase.singing && _phase != SongPhase.repeating) return;
    _repeated = 0;
    _enter(SongPhase.singing, at: _time);
  }

  void _addNote() {
    _sequence.add(SongKey.values[_random.nextInt(SongKey.values.length)]);
    _repeated = 0;
  }

  void _enter(SongPhase phase, {required double at}) {
    _phase = phase;
    _phaseStart = at;
  }
}
