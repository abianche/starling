import 'dart:math';

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'pixel_canvas.dart';
import 'pixel_theme.dart';

/// A cream panel with a one-pixel ink frame, cut corners and a shaded bottom
/// edge. Sized in game pixels, like everything inside a `PixelCanvas`.
class PixelPanel extends StatelessWidget {
  const PixelPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(4),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: const PixelFramePainter(
      fill: PixelPalette.panel,
      shade: PixelPalette.panelShade,
    ),
    child: WholePixels(
      child: Padding(padding: padding + const EdgeInsets.all(1), child: child),
    ),
  );
}

/// A framed button holding one line of text; disabled while [onPressed] is
/// null. It sinks one pixel while held.
///
/// Its tap area is at least [minTapSize] logical pixels each way, centred on
/// the frame, so small frames stay easy to hit on low-scale screens.
class PixelButton extends StatefulWidget {
  const PixelButton({
    super.key,
    required this.onPressed,
    required this.label,
    this.semanticLabel,
  });

  final VoidCallback? onPressed;
  final String label;

  /// Read by screen readers instead of [label], for one that's only a symbol.
  final String? semanticLabel;

  /// The smallest tap area, in logical pixels: the usual touch target.
  static const double minTapSize = 48;

  bool get enabled => onPressed != null;

  @override
  State<PixelButton> createState() => _PixelButtonState();
}

class _PixelButtonState extends State<PixelButton> {
  bool _held = false;

  void _hold(bool held) {
    if (widget.enabled && held != _held) setState(() => _held = held);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.enabled;
    final tap = (PixelButton.minTapSize / PixelCanvas.gridOf(context).pixel)
        .ceilToDouble();
    return Semantics(
      button: true,
      enabled: enabled,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _hold(true),
        onTapUp: (_) => _hold(false),
        onTapCancel: () => _hold(false),
        onTap: widget.onPressed,
        child: WholePixels(
          minSize: Size.square(tap),
          child: CustomPaint(
            painter: PixelFramePainter(
              fill: enabled ? PixelPalette.button : PixelPalette.disabled,
              light: enabled && !_held ? PixelPalette.buttonLight : null,
              shade: _held
                  ? null
                  : enabled
                  ? PixelPalette.buttonShade
                  : PixelPalette.disabledShade,
            ),
            child: WholePixels(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  5,
                  _held ? 3 : 2,
                  5,
                  _held ? 2 : 3,
                ),
                child: Text(
                  widget.label,
                  semanticsLabel: widget.semanticLabel,
                  style: TextStyle(
                    color: enabled
                        ? PixelPalette.ink
                        : PixelPalette.disabledText,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A framed one-line text field, focused as soon as it shows unless
/// [autofocus] is false. Takes at most [maxLength] characters, counted as the
/// player sees them.
class PixelTextField extends StatefulWidget {
  const PixelTextField({
    super.key,
    required this.controller,
    required this.hint,
    required this.maxLength,
    required this.onSubmitted,
    this.width = 110,
    this.autofocus = true,
    this.keyboardType = TextInputType.text,
  });

  final TextEditingController controller;
  final String hint;
  final int maxLength;
  final ValueChanged<String> onSubmitted;
  final double width;
  final bool autofocus;
  final TextInputType keyboardType;

  @override
  State<PixelTextField> createState() => _PixelTextFieldState();
}

class _PixelTextFieldState extends State<PixelTextField> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    if (!widget.autofocus) return;
    // Not `TextField.autofocus`, which does nothing while the game has the focus.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: widget.width,
    child: CustomPaint(
      painter: const PixelFramePainter(fill: PixelPalette.buttonLight),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
        child: Material(
          type: MaterialType.transparency,
          child: TextField(
            controller: widget.controller,
            focusNode: _focus,
            onSubmitted: widget.onSubmitted,
            inputFormatters: [
              LengthLimitingTextInputFormatter(widget.maxLength),
            ],
            keyboardType: widget.keyboardType,
            textInputAction: TextInputAction.done,
            textCapitalization: TextCapitalization.words,
            autocorrect: false,
            enableSuggestions: false,
            textAlign: TextAlign.center,
            style: PixelText.body,
            cursorColor: PixelPalette.ink,
            cursorWidth: 1,
            decoration: InputDecoration.collapsed(
              hintText: widget.hint,
              hintStyle: PixelText.body.copyWith(
                color: PixelPalette.disabledText,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// A framed bar filled to [value] (0 to 1), in whole pixels; [low] colours
/// the fill as needing attention and adds a "!" at the bar's right end.
class PixelBar extends StatelessWidget {
  const PixelBar({
    super.key,
    required this.value,
    this.low = false,
    this.width = 90,
    this.height = 8,
  });

  final double value;
  final bool low;
  final double width;
  final double height;

  Color get fillColor => low ? PixelPalette.barLowFill : PixelPalette.barFill;

  /// The filled width inside the frame, in whole pixels.
  double get fillWidth => ((width - 2) * value.clamp(0.0, 1.0)).roundToDouble();

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size(width, height),
    painter: _BarPainter(fill: fillColor, fillWidth: fillWidth, mark: low),
  );
}

class _BarPainter extends CustomPainter {
  const _BarPainter({
    required this.fill,
    required this.fillWidth,
    required this.mark,
  });

  final Color fill;
  final double fillWidth;
  final bool mark;

  @override
  void paint(Canvas canvas, Size size) {
    PixelFramePainter.paintFrame(canvas, size, PixelPalette.barTrack);
    final inner = Rect.fromLTWH(1, 1, fillWidth, size.height - 2);
    canvas.drawRect(inner, Paint()..color = fill);
    // A one-pixel highlight along the top of the fill.
    if (fillWidth > 0) {
      canvas.drawRect(
        Rect.fromLTWH(1, 1, fillWidth, 1),
        Paint()..color = PixelPalette.barShine,
      );
    }
    // A "!" near the right end, so a low bar shows without relying on
    // colour. A low fill never reaches it.
    if (mark) {
      final x = size.width - 5;
      final paint = Paint()..color = PixelPalette.lowMark;
      canvas
        ..drawRect(Rect.fromLTWH(x, 1, 2, size.height - 4), paint)
        ..drawRect(Rect.fromLTWH(x, size.height - 2, 2, 1), paint);
    }
  }

  @override
  bool shouldRepaint(_BarPainter old) =>
      old.fill != fill || old.fillWidth != fillWidth || old.mark != mark;
}

/// Paints a one-pixel ink frame with cut corners around [fill], with an
/// optional [light] top edge and [shade] bottom edge inside it.
class PixelFramePainter extends CustomPainter {
  const PixelFramePainter({required this.fill, this.light, this.shade});

  final Color fill;
  final Color? light;
  final Color? shade;

  /// Paints the ink frame and fills its inside with [fill].
  static void paintFrame(Canvas canvas, Size size, Color fill) {
    final w = size.width, h = size.height;
    final ink = Paint()..color = PixelPalette.ink;
    canvas
      ..drawRect(Rect.fromLTWH(1, 0, w - 2, 1), ink)
      ..drawRect(Rect.fromLTWH(1, h - 1, w - 2, 1), ink)
      ..drawRect(Rect.fromLTWH(0, 1, 1, h - 2), ink)
      ..drawRect(Rect.fromLTWH(w - 1, 1, 1, h - 2), ink)
      ..drawRect(Rect.fromLTWH(1, 1, w - 2, h - 2), Paint()..color = fill);
  }

  @override
  void paint(Canvas canvas, Size size) {
    paintFrame(canvas, size, fill);
    final w = size.width, h = size.height;
    if (light case final light?) {
      canvas.drawRect(Rect.fromLTWH(1, 1, w - 2, 1), Paint()..color = light);
    }
    if (shade case final shade?) {
      canvas.drawRect(
        Rect.fromLTWH(1, h - 2, w - 2, 1),
        Paint()..color = shade,
      );
    }
  }

  @override
  bool shouldRepaint(PixelFramePainter old) =>
      old.fill != fill || old.light != light || old.shade != shade;
}

/// Rounds its child's size up to whole pixels and at least [minSize], with
/// an even width so a centred row of these still starts on a whole pixel, and
/// centres the child, rounding its offset down to a whole pixel.
class WholePixels extends SingleChildRenderObjectWidget {
  const WholePixels({super.key, this.minSize = Size.zero, super.child});

  final Size minSize;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderWholePixels(minSize);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderWholePixels).minSize = minSize;
}

class _RenderWholePixels extends RenderShiftedBox {
  _RenderWholePixels(this._minSize) : super(null);

  Size _minSize;
  set minSize(Size value) {
    if (value == _minSize) return;
    _minSize = value;
    markNeedsLayout();
  }

  // Absorbs float error, e.g. a 10 px font at height 1.2 is 12.000000002.
  static double _up(double v) => (v - 1e-6).ceilToDouble();

  @override
  void performLayout() {
    final child = this.child!;
    child.layout(constraints.loosen(), parentUsesSize: true);
    var width = _up(max(child.size.width, _minSize.width));
    if (width.toInt().isOdd) width += 1;
    size = constraints.constrain(
      Size(width, _up(max(child.size.height, _minSize.height))),
    );
    (child.parentData! as BoxParentData).offset = Offset(
      ((size.width - child.size.width) / 2).floorToDouble(),
      ((size.height - child.size.height) / 2).floorToDouble(),
    );
  }
}
