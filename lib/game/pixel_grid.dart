import 'dart:math';
import 'dart:ui';

/// The game's logical size in game pixels.
const Size gameResolution = Size(180, 320);

/// Where the game sits on a canvas: a whole number of physical pixels per
/// game pixel, centred on a whole physical pixel and letterboxed.
///
/// Shared by the Flame viewport and the Flutter overlays, so both draw on the
/// same grid.
class PixelGrid {
  const PixelGrid._({
    required this.scale,
    required this.devicePixelRatio,
    required this.origin,
  });

  /// Fits [resolution] into [canvas] (in logical pixels).
  factory PixelGrid.fit({
    required Size canvas,
    required double devicePixelRatio,
    Size resolution = gameResolution,
  }) {
    final dpr = devicePixelRatio;
    final fit = min(
      canvas.width * dpr / resolution.width,
      canvas.height * dpr / resolution.height,
    );
    // The epsilon absorbs float error, e.g. 411.4285 * 2.625 / 180 = 5.99999.
    final scale = max(1, (fit + 1e-6).floor());
    return PixelGrid._(
      scale: scale,
      devicePixelRatio: dpr,
      origin: Offset(
        _centredOffset(canvas.width, resolution.width, scale, dpr),
        _centredOffset(canvas.height, resolution.height, scale, dpr),
      ),
    );
  }

  /// Physical pixels per game pixel, never below 1.
  final int scale;

  final double devicePixelRatio;

  /// The game's top-left corner in logical pixels, on a whole physical pixel.
  final Offset origin;

  /// Logical pixels per game pixel.
  double get pixel => scale / devicePixelRatio;

  // The canvas is a whole number of physical pixels; rounding removes the
  // float error of converting it back from logical pixels.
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
}
