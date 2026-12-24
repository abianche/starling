/// The egg sprite: a pale shell with speckles, like a real starling's.
library;

import 'dart:math' as math;

import '../domain/genome.dart';
import 'palettes.dart';
import 'pixels.dart';

/// Speckles as (x, y, width, height).
const _speckles = [
  (27, 20, 2, 2),
  (36, 24, 3, 2),
  (22, 31, 3, 3),
  (31, 33, 2, 2),
  (41, 35, 2, 3),
  (26, 42, 2, 2),
  (35, 45, 3, 2),
  (19, 41, 2, 2),
  (43, 45, 2, 2),
  (29, 51, 2, 1),
];

/// Draws the egg of a pet with [palette].
Grid egg(PaletteGene palette) {
  final p = palettes[palette]!;
  final base = mix(p.light, '#FFFFFF', 0.45);
  final light = mix(p.light, '#FFFFFF', 0.8);
  final shade = mix(p.light, p.mid, 0.25);
  final speckle = mix(p.mid, p.dark, 0.5);
  final g = blank(64, 64);
  const cx = 32.0, cy = 38.0, width = 17.0;
  bool inside(int x, int y) =>
      // Taller above its widest line than below, which makes it an egg.
      ellipseIn(x, y, cx, cy, width, y < cy ? 25 : 18);
  for (var y = 0; y < 64; y++) {
    for (var x = 0; x < 64; x++) {
      if (!inside(x, y)) continue;
      final dx = (x + 0.5 - 26) / width, dy = (y + 0.5 - 28) / 21;
      final d = math.sqrt(dx * dx + dy * dy);
      g[y][x] = d < 0.35
          ? light
          : d < 1.05
          ? base
          : shade;
    }
  }
  for (final (left, top, w, h) in _speckles) {
    for (var y = top; y < top + h; y++) {
      for (var x = left; x < left + w; x++) {
        if (inside(x, y)) g[y][x] = speckle;
      }
    }
  }
  g[23][24] = g[24][23] = g[24][24] = '#FFFFFF';
  return outline(g);
}
