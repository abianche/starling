/// Pixel grids and the helpers that draw on them, shared by the creature, the
/// egg and the sprite script's items.
library;

import 'dart:math' as math;
import 'dart:typed_data';

/// A sprite as rows of hex colours (`#RRGGBB` or `#RRGGBBAA`); null is
/// transparent.
typedef Grid = List<List<String?>>;

/// The outline colour.
const ink = '#1E1633';

Grid blank(int w, int h) => List.generate(h, (_) => List.filled(w, null));

/// Adds a one-pixel [color] outline around every non-transparent shape.
Grid outline(Grid g, [String color = ink]) {
  final h = g.length, w = g[0].length;
  final out = [for (final row in g) List.of(row)];
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      if (g[y][x] != null) continue;
      for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
        final nx = x + dx, ny = y + dy;
        if (nx >= 0 && nx < w && ny >= 0 && ny < h) {
          final c = g[ny][nx];
          if (c != null && c != color) {
            out[y][x] = color;
            break;
          }
        }
      }
    }
  }
  return out;
}

/// The pixels of [g] row by row, four bytes (RGBA) each.
Uint8List rgbaBytes(Grid g) {
  final out = Uint8List(g.length * g[0].length * 4);
  var i = 0;
  for (final row in g) {
    for (final c in row) {
      if (c != null) {
        int at(int start) =>
            int.parse(c.substring(start, start + 2), radix: 16);
        out[i] = at(1);
        out[i + 1] = at(3);
        out[i + 2] = at(5);
        out[i + 3] = c.length == 9 ? at(7) : 255;
      }
      i += 4;
    }
  }
  return out;
}

double sq(double v) => v * v;

/// Whether the centre of pixel ([x], [y]) is inside the ellipse.
bool ellipseIn(int x, int y, double cx, double cy, double rx, double ry) =>
    sq((x + 0.5 - cx) / rx) + sq((y + 0.5 - cy) / ry) <= 1;

/// Blends two `#RRGGBB` colours, [t] of the way from [a] to [b].
String mix(String a, String b, [double t = 0.5]) {
  final buf = StringBuffer('#');
  for (final i in const [1, 3, 5]) {
    final x = int.parse(a.substring(i, i + 2), radix: 16);
    final y = int.parse(b.substring(i, i + 2), radix: 16);
    buf.write(
      _roundHalfEven(x + (y - x) * t).toRadixString(16).padLeft(2, '0'),
    );
  }
  return buf.toString().toUpperCase();
}

/// Rounds like Python's `round`, which the original script used: ties go to
/// the even neighbour.
int _roundHalfEven(double v) {
  final f = v.floorToDouble();
  final diff = v - f;
  if (diff > 0.5) return f.toInt() + 1;
  if (diff < 0.5) return f.toInt();
  return f.toInt().isEven ? f.toInt() : f.toInt() + 1;
}

/// The WCAG contrast between two `#RRGGBB` colours, from 1 (the same) to 21
/// (black on white).
double contrast(String a, String b) {
  final la = _luminance(a), lb = _luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

double _luminance(String c) {
  double channel(int start) {
    final v = int.parse(c.substring(start, start + 2), radix: 16) / 255;
    return v <= 0.04045
        ? v / 12.92
        : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  }

  return 0.2126 * channel(1) + 0.7152 * channel(3) + 0.0722 * channel(5);
}
