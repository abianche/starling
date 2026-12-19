import 'dart:math';

import 'package:flame/camera.dart';
import 'package:flame/extensions.dart';

/// Largest whole number of physical pixels per game pixel at which
/// [resolution] fits in [canvasSize] (in logical pixels), never below 1.
int pixelScale({
  required Vector2 canvasSize,
  required Vector2 resolution,
  required double devicePixelRatio,
}) {
  final fit = min(
    canvasSize.x * devicePixelRatio / resolution.x,
    canvasSize.y * devicePixelRatio / resolution.y,
  );
  // The epsilon absorbs float error, e.g. 411.4285 * 2.625 / 180 = 5.99999.
  return max(1, (fit + 1e-6).floor());
}

/// Shows a fixed [resolution] scaled by a whole number of physical pixels,
/// centred and letterboxed, so pixel art stays crisp.
///
/// The viewport sizes and centres itself, and sets the camera's zoom to the
/// scale. Flame's `FixedResolutionViewport` scales by any factor, which makes
/// game pixels uneven on most screens.
class PixelPerfectViewport extends Viewport {
  PixelPerfectViewport({
    required this.resolution,
    required this.devicePixelRatio,
  });

  final Vector2 resolution;

  /// Read on every resize, since the device pixel ratio can change at runtime
  /// (e.g. moving a desktop window to another monitor).
  final double Function() devicePixelRatio;

  Rect _clipRect = Rect.zero;

  @override
  void onLoad() => _handleResize(findGame()!.canvasSize);

  @override
  void onGameResize(Vector2 size) {
    if (isLoaded) {
      super.onGameResize(size);
    }
    _handleResize(size);
  }

  void _handleResize(Vector2 canvasSize) {
    final dpr = devicePixelRatio();
    final scale = pixelScale(
      canvasSize: canvasSize,
      resolution: resolution,
      devicePixelRatio: dpr,
    );
    size = resolution * (scale / dpr);
    // Centre on a whole physical pixel so game pixels line up with screen
    // pixels. The canvas is a whole number of physical pixels; rounding
    // removes the float error of converting it back from logical pixels.
    position = Vector2(
      _centredOffset(canvasSize.x, resolution.x, scale, dpr),
      _centredOffset(canvasSize.y, resolution.y, scale, dpr),
    );
    camera.viewfinder.zoom = scale / dpr;
  }

  static double _centredOffset(
    double canvas,
    double resolution,
    int scale,
    double dpr,
  ) {
    final physicalCanvas = (canvas * dpr).round();
    final physicalGame = resolution.round() * scale;
    return ((physicalCanvas - physicalGame) ~/ 2) / dpr;
  }

  @override
  void onViewportResize() {
    _clipRect = Rect.fromLTWH(0, 0, size.x, size.y);
  }

  @override
  void clip(Canvas canvas) => canvas.clipRect(_clipRect, doAntiAlias: false);

  @override
  bool containsLocalPoint(Vector2 point) =>
      point.x >= 0 && point.y >= 0 && point.x <= size.x && point.y <= size.y;
}
