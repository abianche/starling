/// The 64×64 creature: one parametric design, with palette, body shape and
/// expression as parameters.
library;

import 'dart:math' as math;

import 'pixels.dart';

/// The colours of one plumage. Every adult form has one, and an egg inherits
/// its parent's as a tint.
class Palette {
  const Palette({
    required this.dark,
    required this.mid,
    required this.light,
    required this.belly,
    required this.bellyShade,
    required this.speck,
    required this.cheek,
  });

  final String dark, mid, light, belly, bellyShade, speck, cheek;
}

const palettes = <String, Palette>{
  'pip': Palette(
    dark: '#2A1F44',
    mid: '#45366E',
    light: '#6A56A0',
    belly: '#A08DDB',
    bellyShade: '#7C68B8',
    speck: '#E8E4F7',
    cheek: '#EF8AA8',
  ),
  'darter': Palette(
    dark: '#173F55',
    mid: '#2E6E8E',
    light: '#5299BC',
    belly: '#9ADBEE',
    bellyShade: '#6DBBD4',
    speck: '#E8F6FB',
    cheek: '#EF8AA8',
  ),
  'sage': Palette(
    dark: '#24472D',
    mid: '#3F7A4B',
    light: '#68A672',
    belly: '#D2EDBE',
    bellyShade: '#A6D18F',
    speck: '#F0FAE8',
    cheek: '#EF8AA8',
  ),
  'bulwark': Palette(
    dark: '#5E2E15',
    mid: '#A3562A',
    light: '#D08048',
    belly: '#F6D9AE',
    bellyShade: '#E0B47E',
    speck: '#FFF1DC',
    cheek: '#E5706A',
  ),
  'lumen': Palette(
    dark: '#5D74A6',
    mid: '#8FA6D6',
    light: '#C2D3F5',
    belly: '#FFFFFF',
    bellyShade: '#E3E9F7',
    speck: '#FFFFFF',
    cheek: '#F2A0B8',
  ),
  'aurora': Palette(
    dark: '#B86E97',
    mid: '#E9A7C9',
    light: '#F8D0E3',
    belly: '#FFF3CC',
    bellyShade: '#F2DDA0',
    speck: '#FFFFFF',
    cheek: '#F07A9E',
  ),
  'scrapwing': Palette(
    dark: '#2E3A43',
    mid: '#53646F',
    light: '#71838E',
    belly: '#B3C3C9',
    bellyShade: '#93A5AD',
    speck: '#D5DEE2',
    cheek: '#C9909E',
  ),
};

/// Light palettes get dark closed-eye lines; the rest get pale ones.
const _lightPalettes = {'aurora', 'lumen'};

enum Expression { idle, happy, sad, asleep, sick, lookUp }

/// The adult forms drawn so far: each one's body shape, and the palette it
/// has of its own.
enum CreatureForm {
  darter(slim: 0.86, tufts: 3),
  sage(slim: 1.0, tufts: 2),
  bulwark(slim: 1.12, tufts: 1),
  lumen(slim: 1.0, tufts: 2),
  aurora(slim: 1.0, tufts: 3),
  scrapwing(slim: 0.86, tufts: 3, scruffy: true);

  const CreatureForm({
    required this.slim,
    required this.tufts,
    this.scruffy = false,
  });

  /// Scales the body's width.
  final double slim;

  /// The number of head feathers, 1 to 3.
  final int tufts;

  /// Whether it has stray feathers.
  final bool scruffy;

  /// This form in its own palette.
  Grid draw(Expression expression) => creature(
    expression: expression,
    palette: name,
    slim: slim,
    tufts: tufts,
    scruffy: scruffy,
  );
}

const _white = '#FFFFFF';
const _pupil = '#121019';
const _iris = '#3A2D5C';
const _sickCheek = '#B5D68E';
const _sweat = '#8FD0F2';

/// Draws the creature.
///
/// [slim] scales the body's width, [tufts] is the number of head feathers
/// (1 to 3), [scruffy] adds stray feathers, and [glow] swaps the outline for
/// a golden halo (the evolution moment).
Grid creature({
  Expression expression = Expression.idle,
  String palette = 'pip',
  double slim = 1.0,
  int tufts = 1,
  bool glow = false,
  bool scruffy = false,
}) {
  final p = palettes[palette]!;
  final d = p.dark, m = p.mid, l = p.light, bb = p.belly, bs = p.bellyShade;
  final d2 = mix(d, m, 0.5);
  const w = 64, h = 64;
  var g = blank(w, h);
  const cx = 16.0;

  double bodyRx(double t) =>
      (12.6 - 2.2 * math.max(0.0, -t) + 0.4 * math.max(0.0, t)) * slim;

  // Body with light from the top left, dithered between shades.
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final u = (x + 0.5) / 2, v = (y + 0.5) / 2;
      final t = (v - 18.5) / 12.0;
      if (t.abs() > 1) continue;
      final nx = (u - cx) / bodyRx(t);
      if (nx * nx + t * t > 1) continue;
      final s = -0.55 * nx - 0.75 * t + 0.15;
      final dith = (x + y) % 2 == 0;
      if (s > 0.62 || (s > 0.55 && dith)) {
        g[y][x] = l;
      } else if (s > -0.05 || (s > -0.12 && dith)) {
        g[y][x] = m;
      } else if (s > -0.5 || (s > -0.58 && dith)) {
        g[y][x] = d2;
      } else {
        g[y][x] = d;
      }
    }
  }

  // Head feathers.
  const feathers = [
    (17.2, 4.6, 1.5, 3.3, 28.0),
    (12.6, 5.8, 1.2, 2.6, -38.0),
    (20.8, 5.0, 1.2, 2.8, 48.0),
  ];
  for (final (fx, fy, frx, fry, deg) in feathers.take(tufts)) {
    for (var y = 0; y < 20; y++) {
      for (var x = 0; x < w; x++) {
        final u = (x + 0.5) / 2, v = (y + 0.5) / 2;
        if (_rotEllipse(u, v, fx, fy, frx, fry, deg)) {
          g[y][x] = u < fx - 0.3 ? l : m;
        }
      }
    }
  }

  // Wings with feather lines.
  for (final (side, deg) in const [(-1, 14.0), (1, -14.0)]) {
    final wx = cx + side * 10.5 * slim;
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final u = (x + 0.5) / 2, v = (y + 0.5) / 2;
        if (g[y][x] != null && _rotEllipse(u, v, wx, 19.5, 2.8, 5.8, deg)) {
          g[y][x] = y % 5 == 0 ? d : d2;
        }
      }
    }
  }

  // Belly with soft feather marks.
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final u = (x + 0.5) / 2, v = (y + 0.5) / 2;
      if (g[y][x] != null &&
          sq((u - cx) / (7.6 * slim)) + sq((v - 23.5) / 6.3) <= 1) {
        final lower = v > 26.2;
        var c = lower || (v > 25.6 && (x + y) % 2 == 1) ? bs : bb;
        if (!lower &&
            y % 6 == 3 &&
            const {2, 3}.contains((x + y ~/ 6 * 3) % 6)) {
          c = mix(bb, bs, 0.55);
        }
        g[y][x] = c;
      }
    }
  }

  // Speckles (2×2) on the dark plumage.
  const specks = [
    (9.0, 10.0), (21.0, 9.0), (12.5, 7.5), (24.0, 13.0), (7.0, 15.0), //
    (25.0, 22.0), (6.5, 22.5), (19.0, 6.8), (13.0, 27.5), (19.5, 28.0),
    (26.0, 17.0), (5.5, 18.0),
  ];
  final plumage = {d, d2, m, l};
  for (final (u, v) in specks) {
    final x = (u * 2).toInt(), y = (v * 2).toInt();
    if (plumage.contains(g[y][x]) && plumage.contains(g[y + 1][x + 1])) {
      g[y][x] = g[y][x + 1] = g[y + 1][x] = p.speck;
      g[y + 1][x + 1] = mix(p.speck, m, 0.4);
    }
  }

  // Eyes.
  final spread = 4.5 * math.pow(slim, 0.5);
  for (final ecx in [cx - spread + 0.5, cx + spread - 0.5]) {
    final ex = ecx * 2, ey = 29.0;
    final left = ecx < cx;
    if (expression == Expression.happy || expression == Expression.asleep) {
      final lineInk = _lightPalettes.contains(palette) ? ink : '#F3EEFF';
      for (var dx = -4; dx < 5; dx++) {
        final x = (ex + dx).toInt();
        final yy = expression == Expression.happy
            ? ey - 1 + dx.abs() * 0.6
            : ey + 1.5 - dx.abs() * 0.45;
        g[yy.toInt()][x] = lineInk;
        g[yy.toInt() + 1][x] = lineInk;
      }
      continue;
    }
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        if (sq((x + 0.5 - ex) / 4.3) + sq((y + 0.5 - ey) / 5.3) <= 1) {
          g[y][x] = _white;
        }
      }
    }
    final (pcx, pcy) = switch (expression) {
      Expression.lookUp => (ex + (left ? 1 : -1), ey - 1.8),
      Expression.sad || Expression.sick => (ex, ey + 1.6),
      _ => (ex + (left ? 1.2 : -1.2), ey + 0.8),
    };
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final dd = sq((x + 0.5 - pcx) / 2.8) + sq((y + 0.5 - pcy) / 3.4);
        if (dd <= 1 && g[y][x] == _white) g[y][x] = dd < 0.55 ? _pupil : _iris;
      }
    }
    final sx = (pcx - 1.5).toInt(), sy = (pcy - 2).toInt();
    for (final (x, y) in [(sx, sy), (sx + 1, sy), (sx, sy + 1)]) {
      g[y][x] = _white;
    }
    g[(pcy + 1.5).toInt()][(pcx + 1.2).toInt()] = _white;
    if (expression == Expression.sad) {
      for (var i = 0; i < 7; i++) {
        final x = (ex - 3.5 + i).toInt();
        final y = (ey - 7.8 + (left ? i * 0.4 : (6 - i) * 0.4)).toInt();
        g[y][x] = g[y - 1][x] = ink;
      }
    }
    if (expression == Expression.sick) {
      // Heavy lids: the top of each eye is covered by plumage, with an
      // outline at the lid's edge.
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          if (sq((x + 0.5 - ex) / 4.3) + sq((y + 0.5 - ey) / 5.3) <= 1) {
            if (y < ey - 1) g[y][x] = m;
            if (y == ey - 1) g[y][x] = ink;
          }
        }
      }
    }
  }

  // Beak.
  const beakWidths = [8, 7, 5, 3, 1];
  for (var i = 0; i < beakWidths.length; i++) {
    final bw = beakWidths[i];
    final y = 34 + i;
    for (
      var x = (cx * 2 - bw / 2).toInt();
      x < (cx * 2 + bw / 2 + 0.5).toInt();
      x++
    ) {
      g[y][x] = i == 0
          ? '#F7C36A'
          : (i >= 3 || x >= 32 ? '#D98530' : '#F2A33A');
    }
  }
  g[34][29] = '#FFE3A8';
  if (expression == Expression.sad) {
    for (final (x, y) in const [(31, 40), (32, 40), (31, 41), (32, 41)]) {
      g[y][x] = ink;
    }
  }
  if (expression == Expression.sick) {
    // A wobbly mouth.
    for (final (x, y) in const [(30, 41), (31, 40), (32, 40), (33, 41)]) {
      g[y][x] = ink;
    }
  }

  // Cheeks, pale green when sick.
  final cheek = expression == Expression.sick ? _sickCheek : p.cheek;
  for (final ccx in [cx * 2 - 15 * slim, cx * 2 + 15 * slim]) {
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        if (g[y][x] != null &&
            sq((x + 0.5 - ccx) / 3.3) + sq((y + 0.5 - 37) / 1.7) <= 1) {
          g[y][x] = cheek;
        }
      }
    }
    g[36][(ccx - 1).toInt()] = mix(cheek, _white, 0.6);
  }

  // Feet.
  for (final fx in const [24, 40]) {
    for (var x = fx - 3; x < fx + 4; x++) {
      g[58][x] = '#F2A33A';
    }
    for (final x in [fx - 3, fx, fx + 3]) {
      g[59][x] = '#D98530';
    }
    g[58][fx - 1] = '#F7C36A';
  }

  if (scruffy) {
    const strays = [
      (14, 12), (15, 11), (49, 13), (50, 12), (8, 30), (7, 31), //
      (56, 34), (57, 33), (30, 7), (36, 8), (37, 7),
    ];
    for (final (x, y) in strays) {
      g[y][x] ??= m;
    }
  }

  if (expression == Expression.sick) {
    // A sweat drop beside the head.
    const drop = [(53, 15), (52, 16), (53, 16), (52, 17), (53, 17), (54, 17)];
    for (final (x, y) in drop) {
      g[y][x] = _sweat;
    }
    g[16][52] = _white;
  }

  g = outline(g);
  if (glow) {
    g = [
      for (final row in g) [for (final c in row) c == ink ? '#F7C948' : c],
    ];
    g = outline(g, '#FFF0A0');
  }

  // Ground shadow.
  for (var y = 60; y < 64; y++) {
    for (var x = 0; x < w; x++) {
      if (g[y][x] == null &&
          sq((x + 0.5 - 32) / 17) + sq((y + 0.5 - 61) / 1.8) <= 1) {
        g[y][x] = '#2B214026';
      }
    }
  }
  return g;
}

bool _rotEllipse(
  double u,
  double v,
  double cx,
  double cy,
  double rx,
  double ry,
  double deg,
) {
  final a = deg * (math.pi / 180);
  final du = u - cx, dv = v - cy;
  final x = du * math.cos(a) + dv * math.sin(a);
  final y = -du * math.sin(a) + dv * math.cos(a);
  return sq(x / rx) + sq(y / ry) <= 1;
}
