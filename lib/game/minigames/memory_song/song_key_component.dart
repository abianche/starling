import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/events.dart';

import 'memory_song_run.dart';

/// One of the four keys. Each has its own colour, shape and place, so none of
/// them alone tells the keys apart.
class SongKeyComponent extends PositionComponent with TapCallbacks {
  SongKeyComponent(this.songKey, this.run, {required super.position})
    : super(size: Vector2(76, 58));

  final SongKey songKey;
  final MemorySongRun run;

  /// The sideways steps of a wrong key, in whole game pixels, and how long each
  /// one lasts in seconds.
  static const _shake = [-2, 2, -2, 2, -1, 1];
  static const _shakeStepTime = 0.05;

  /// The half-width of each shape and the rows it's drawn in, in game pixels.
  static const _radius = 13;

  static final _ink = Paint()..color = const Color(0xFF1E1633);
  static final _white = Paint()..color = const Color(0xFFFFFFFF);

  late final _face = Paint()
    ..color = switch (songKey) {
      SongKey.circle => const Color(0xFFB5432B),
      SongKey.triangle => const Color(0xFFC98A1B),
      SongKey.square => const Color(0xFF376D43),
      SongKey.diamond => const Color(0xFF2A6583),
    };

  late final _litFace = Paint()
    ..color = switch (songKey) {
      SongKey.circle => const Color(0xFFFFAE9C),
      SongKey.triangle => const Color(0xFFFFE680),
      SongKey.square => const Color(0xFFA5E8A0),
      SongKey.diamond => const Color(0xFF9ADBEE),
    };

  /// The colour of the shape while the key is dark.
  late final _mark = Paint()
    ..color = switch (songKey) {
      SongKey.circle => const Color(0xFFF08272),
      SongKey.triangle => const Color(0xFFFBD968),
      SongKey.square => const Color(0xFF7CC47F),
      SongKey.diamond => const Color(0xFF6DBBD4),
    };

  // Pressed as the finger lands, not as it lifts: the player taps in a rhythm.
  @override
  void onTapDown(TapDownEvent event) => run.press(songKey);

  @override
  void render(Canvas canvas) {
    final lit = run.lit == songKey;
    final w = width, h = height;
    canvas
      ..save()
      ..translate(_shift, 0)
      // A key with its corners cut, like the overlays' buttons.
      ..drawRect(Rect.fromLTWH(1, 0, w - 2, h), _ink)
      ..drawRect(Rect.fromLTWH(0, 1, w, h - 2), _ink)
      ..drawRect(Rect.fromLTWH(1, 1, w - 2, h - 2), lit ? _white : _face)
      ..drawRect(Rect.fromLTWH(4, 4, w - 8, h - 8), lit ? _litFace : _face);
    for (final (dx, dy) in const [(-1, 0), (1, 0), (0, -1), (0, 1)]) {
      _drawShape(canvas, dx, dy, _ink);
    }
    _drawShape(canvas, 0, 0, lit ? _white : _mark);
    canvas.restore();
  }

  double get _shift {
    if (run.phase != SongPhase.mistaken || run.pressed != songKey) return 0;
    final step = run.phaseTime ~/ _shakeStepTime;
    return step < _shake.length ? _shake[step].toDouble() : 0;
  }

  void _drawShape(Canvas canvas, int dx, int dy, Paint paint) {
    for (var row = 0; row < _radius * 2; row++) {
      final half = _halfWidth(row);
      canvas.drawRect(
        Rect.fromLTWH(
          width / 2 - half + dx,
          height / 2 - _radius + row + dy,
          half * 2,
          1,
        ),
        paint,
      );
    }
  }

  /// Half the width of the shape's [row], counted from its top.
  double _halfWidth(int row) {
    final fromMiddle = (row + 0.5 - _radius).abs();
    final half = switch (songKey) {
      SongKey.circle => math.sqrt(_radius * _radius - fromMiddle * fromMiddle),
      SongKey.triangle => (row + 1) / 2,
      // Shorter than the others, so it doesn't look bigger.
      SongKey.square => fromMiddle < _radius - 2 ? _radius - 2 : 0,
      SongKey.diamond => _radius + 0.5 - fromMiddle,
    };
    return half.roundToDouble();
  }
}
