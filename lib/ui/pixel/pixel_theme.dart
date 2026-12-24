import 'package:flutter/widgets.dart';

/// The overlays' colours, taken from the sprites' palette
/// (`lib/art/` and `tool/sprites/`) so frames and text match the sprites.
abstract final class PixelPalette {
  /// Outlines and text: the sprites' outline colour.
  static const ink = Color(0xFF1E1633);

  /// Laid over the room while a note waits for an answer. Black, so it doesn't
  /// show on the letterbox.
  static const dim = Color(0x80000000);

  static const panel = Color(0xFFFFF3CC);
  static const panelShade = Color(0xFFF2DDA0);

  static const button = Color(0xFFBFE6FA);
  static const buttonLight = Color(0xFFFFFFFF);
  static const buttonShade = Color(0xFF4FA3D9);

  static const disabled = Color(0xFFD5DEE2);
  static const disabledShade = Color(0xFFB3C3C9);
  static const disabledText = Color(0xFF6E6B7E);

  static const barTrack = Color(0xFF6E6B7E);
  static const barFill = Color(0xFF5FB36A);
  static const barLowFill = Color(0xFFF2A33A);

  /// The one-pixel highlight along the top of a bar's fill.
  static const barShine = Color(0x40FFFFFF);

  /// The "!" on a low bar, drawn on the empty track.
  static const lowMark = Color(0xFFFFFFFF);

  /// Text of something that needs attention, e.g. a low need's label.
  static const lowText = Color(0xFFB83A32);
}

/// The overlays' text, sized in game pixels (see `PixelCanvas`).
abstract final class PixelText {
  /// The bundled pixel font (`assets/fonts/`, OFL).
  static const fontFamily = 'PixelifySans';

  /// About one font pixel per game pixel.
  static const double size = 10;

  static const body = TextStyle(
    fontFamily: fontFamily,
    fontSize: size,
    height: 1.2,
    color: PixelPalette.ink,
    decoration: TextDecoration.none,
  );
}
