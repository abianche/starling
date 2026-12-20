/// Grid helpers shared by the creature and item generators.
library;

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
