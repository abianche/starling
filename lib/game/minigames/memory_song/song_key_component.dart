import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/events.dart';

import 'memory_song_run.dart';

/// One of the four keys. Each has its own colour, shape and place, so none of
/// them alone tells the keys apart.
class SongKeyComponent extends PositionComponent with TapCallbacks {
  SongKeyComponent(
    this.songKey,
    this.run, {
    required this.dark,
    required this.lit,
    required super.position,
  }) : super(size: dark.srcSize);

  final SongKey songKey;
  final MemorySongRun run;

  /// The key at rest and while it sounds.
  final Sprite dark, lit;

  /// The sideways steps of a wrong key, in whole game pixels, and how long each
  /// one lasts in seconds.
  static const _shake = [-2, 2, -2, 2, -1, 1];
  static const _shakeStepTime = 0.05;

  // Pressed as the finger lands, not as it lifts: the player taps in a rhythm.
  @override
  void onTapDown(TapDownEvent event) => run.press(songKey);

  @override
  void render(Canvas canvas) => (run.lit == songKey ? lit : dark).render(
    canvas,
    position: Vector2(_shift, 0),
  );

  double get _shift {
    if (run.phase != SongPhase.mistaken || run.pressed != songKey) return 0;
    final step = run.phaseTime ~/ _shakeStepTime;
    return step < _shake.length ? _shake[step].toDouble() : 0;
  }
}
