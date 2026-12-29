import 'dart:math' as math;

import '../../pixel_grid.dart';

enum DropKind { apple, pear, rock }

/// Something that falls straight down at its own steady [speed], in game pixels
/// a second, and reaches the basket's rim at [landsAt] seconds into the run.
class Drop {
  const Drop({
    required this.kind,
    required this.x,
    required this.speed,
    required this.landsAt,
  });

  final DropKind kind;

  /// Its centre.
  final double x;

  final double speed;
  final double landsAt;

  /// The height of its centre at [time].
  double yAt(double time) => CatchRun.rimY - speed * (landsAt - time);
}

/// One run of Catch: what falls, where the basket is and the score. It draws
/// nothing and knows nothing of sensors.
class CatchRun {
  CatchRun(math.Random random) : drops = _plan(random);

  /// How long a run lasts, in seconds.
  static const length = 45.0;

  /// The height of the basket's rim, where drops are caught.
  static const rimY = 252.0;

  /// The height at which a missed drop hits the ground and is gone.
  static const groundY = 268.0;

  /// The lean that takes the basket all the way to a side, in radians (20°).
  static const _fullTilt = math.pi / 9;

  /// How far the basket's centre stays from the sides.
  static const _basketMargin = 16.0;

  /// How quickly the basket follows the tilt; higher is quicker and shakier.
  static const _follow = 12.0;

  /// How fast the buttons move the basket, in game pixels a second.
  static const _steerSpeed = 160.0;

  /// How far the player has to lean, from where the device was when a button was
  /// last held, for the tilt to move the basket again (10°).
  static const _deliberateLean = math.pi / 18;

  /// How far from the basket's centre a drop can land in it. Wider for fruit
  /// than for rocks, so a close call goes the player's way.
  static const _fruitReach = 20.0;
  static const _rockReach = 14.0;

  static final _width = gameResolution.width;
  static final _centre = _width / 2;

  /// Everything that falls during the run, in the order it lands. All of it
  /// lands before the end.
  final List<Drop> drops;

  /// How many of [drops] have landed, caught or not.
  int _landed = 0;

  /// The missed drops still falling to the ground.
  final List<Drop> _missed = [];

  double _time = 0;
  double _basketX = _centre;

  /// The tilt when a button was last held, or null while the tilt is in charge.
  double? _steeredAt;

  int _caught = 0;
  int _hit = 0;
  double? _lastCatch;
  double? _lastHit;

  /// Seconds since the start.
  double get time => _time;

  /// The basket's centre.
  double get basketX => _basketX;

  /// Seconds since the last fruit caught, or null before the first.
  double? get sinceCatch => _since(_lastCatch);

  /// Seconds since the last rock hit, or null before the first.
  double? get sinceHit => _since(_lastHit);

  double? _since(double? moment) => moment == null ? null : _time - moment;

  bool get over => _time >= length;

  /// The drops on screen.
  Iterable<Drop> get falling => _missed.followedBy(
    drops.skip(_landed).takeWhile((drop) => drop.yAt(_time) > _startY),
  );

  /// From 0 to 1: the fruit caught minus the rocks hit, out of all the fruit of
  /// the run.
  double get score {
    final fruit = drops.where((drop) => drop.kind != DropKind.rock).length;
    return ((_caught - _hit) / fruit).clamp(0.0, 1.0);
  }

  /// Moves the run on by [dt] seconds with the device leaning by [tilt] radians
  /// to the right, and the player pressing the buttons towards [steer]: -1 for
  /// left, 1 for right and 0 for neither.
  ///
  /// A button moves the basket from where it is, and there it stays until the
  /// player leans the device on purpose.
  void update(double dt, double tilt, {int steer = 0}) {
    _time = math.min(_time + dt, length);

    final reach = _centre - _basketMargin;
    if (steer != 0) {
      _steeredAt = tilt;
      _basketX = (_basketX + steer * _steerSpeed * dt).clamp(
        _centre - reach,
        _centre + reach,
      );
    } else if (_tiltInCharge(tilt)) {
      _steeredAt = null;
      final target = _centre + (tilt / _fullTilt).clamp(-1.0, 1.0) * reach;
      _basketX += (target - _basketX) * (1 - math.exp(-_follow * dt));
    }

    while (_landed < drops.length && drops[_landed].landsAt <= _time) {
      _land(drops[_landed++]);
    }
    _missed.removeWhere((drop) => drop.yAt(_time) >= groundY);
  }

  bool _tiltInCharge(double tilt) => switch (_steeredAt) {
    null => true,
    final steeredAt => (tilt - steeredAt).abs() > _deliberateLean,
  };

  /// Tells the run that the tilt is measured from a new angle, which is 0 now.
  void tiltRestarted() {
    if (_steeredAt != null) _steeredAt = 0;
  }

  void _land(Drop drop) {
    final distance = (drop.x - _basketX).abs();
    final rock = drop.kind == DropKind.rock;
    if (distance > (rock ? _rockReach : _fruitReach)) {
      _missed.add(drop);
    } else if (rock) {
      _hit++;
      _lastHit = _time;
    } else {
      _caught++;
      _lastCatch = _time;
    }
  }

  /// Where drops start: a 16-pixel sprite is just out of sight.
  static const _startY = -8.0;

  /// The landing of the first drop and the latest one possible, in seconds.
  static const _firstLanding = 4.2;
  static const _lastLanding = 44.4;

  /// The speed of drops, and the seconds between two landings, at the start and
  /// the end of a run.
  static const _speeds = (75.0, 180.0);
  static const _gaps = (1.3, 0.65);

  /// How far from a side drops fall, and how far apart two in a row can be, so
  /// the basket can always get from one to the next.
  static const _dropMargin = 14.0;
  static const _maxStep = 90.0;

  static List<Drop> _plan(math.Random random) {
    final drops = <Drop>[];
    var bag = <bool>[];
    var x = _centre;
    var landsAt = _firstLanding;
    while (landsAt <= _lastLanding) {
      // One drop in four is a rock, never many in a row.
      if (bag.isEmpty) bag = [true, false, false, false]..shuffle(random);
      final rock = bag.removeLast();
      final left = math.max(_dropMargin, x - _maxStep);
      final right = math.min(_width - _dropMargin, x + _maxStep);
      x = left + random.nextDouble() * (right - left);
      drops.add(
        Drop(
          kind: rock
              ? DropKind.rock
              : (random.nextBool() ? DropKind.apple : DropKind.pear),
          x: x,
          speed: _during(_speeds, landsAt),
          landsAt: landsAt,
        ),
      );
      landsAt += _during(_gaps, landsAt);
    }
    return drops;
  }

  /// The value at [time] of something that goes evenly from [range]'s first
  /// value to its second during a run.
  static double _during((double, double) range, double time) =>
      range.$1 + (range.$2 - range.$1) * time / length;
}
