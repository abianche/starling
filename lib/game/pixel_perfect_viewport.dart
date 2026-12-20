import 'package:flame/camera.dart';
import 'package:flame/extensions.dart';

import 'pixel_grid.dart';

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
    final grid = PixelGrid.fit(
      canvas: canvasSize.toSize(),
      devicePixelRatio: devicePixelRatio(),
      resolution: resolution.toSize(),
    );
    size = resolution * grid.pixel;
    position = Vector2(grid.origin.dx, grid.origin.dy);
    camera.viewfinder.zoom = grid.pixel;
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
