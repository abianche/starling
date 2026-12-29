import 'dart:ui';

final _ink = Paint()..color = const Color(0xFF1E1633);
final _fill = Paint()..color = const Color(0xFFF7C948);

/// Draws a minigame's time bar in the top left corner, with [left] of it still
/// full, from 0 to 1.
void drawTimeBar(Canvas canvas, double left) {
  const frame = Rect.fromLTWH(6, 8, 92, 8);
  canvas.drawRect(frame, _ink);
  canvas.drawRect(
    Rect.fromLTWH(
      frame.left + 1,
      frame.top + 1,
      ((frame.width - 2) * left).roundToDouble(),
      frame.height - 2,
    ),
    _fill,
  );
}
