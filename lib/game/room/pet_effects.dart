import 'dart:ui';

import 'package:flame/components.dart';

/// The heart that rises beside the pet when it's cuddled, then goes away and
/// calls [onDone].
class CuddleHeart extends SpriteComponent {
  CuddleHeart(Sprite sprite, {required super.position, required this.onDone})
    : super(sprite: sprite);

  final void Function() onDone;

  /// How long it shows, in seconds, and how far it rises, in game pixels.
  static const length = 1.0;
  static const _rise = 6;

  late final double _startY = y;
  double _time = 0;

  @override
  void update(double dt) {
    super.update(dt);
    if (_time >= length) return;
    _time += dt;
    if (_time >= length) {
      removeFromParent();
      onDone();
      return;
    }
    // Whole pixels, so it stays on the pixel grid.
    y = _startY - (_time / length * _rise).floor();
  }
}

/// The "z"s that rise one after the other from a sleeping pet, [slowness] times
/// as slowly as usual.
class SleepingZs extends PositionComponent {
  SleepingZs(this._sprite, {required super.position, this.slowness = 1});

  final Sprite _sprite;
  final double slowness;

  static const _count = 2;

  /// Seconds between two "z"s, and how long each one rises.
  static const _interval = 1.6, _life = _count * _interval;

  /// How far each one goes, in game pixels: enough to keep them apart.
  static const _rise = 18, _drift = 8;

  double _time = 0;

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt / slowness;
  }

  @override
  void render(Canvas canvas) {
    for (var i = 0; i < _count; i++) {
      final age = _time - i * _interval;
      if (age < 0) continue;
      final done = age % _life / _life;
      // Whole pixels, so they stay on the pixel grid.
      _sprite.render(
        canvas,
        position: Vector2(
          (done * _drift).floorToDouble(),
          -(done * _rise).floorToDouble(),
        ),
      );
    }
  }
}
