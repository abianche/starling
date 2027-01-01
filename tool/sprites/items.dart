/// Item and icon sprites: food and rocks for Catch, the coin balance, care
/// icons, and the heart and "z" beside the pet.
library;

import 'dart:math' as math;

import 'package:starling/art/pixels.dart';

final items = <String, Grid Function()>{
  'apple': _apple,
  'pear': _pear,
  'pebble': _pebble,
  'coin': _coin,
  'drop': _drop,
  'ball': _ball,
  'moon': _moon,
  'bowl': _bowl,
  'sparkle': _sparkle,
  'basket': _basket,
  'heart': _heart,
  'z': _z,
};

Grid _shadedCircle(
  double cx,
  double cy,
  double r,
  String base,
  String light,
  String dark,
) {
  const size = 16;
  final g = blank(size, size);
  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      if (!ellipseIn(x, y, cx, cy, r, r)) continue;
      final dx = x + 0.5 - (cx - r * 0.35), dy = y + 0.5 - (cy - r * 0.35);
      final d = math.sqrt(dx * dx + dy * dy);
      g[y][x] = d < r * 0.45
          ? light
          : ((x + 0.5 - cx) + (y + 0.5 - cy) > r * 0.6 ? dark : base);
    }
  }
  return g;
}

Grid _apple() {
  final g = _shadedCircle(8, 9.5, 5.6, '#E2574C', '#F28A7E', '#B83A32');
  g[5][7] = g[5][8] = null;
  for (final y in const [2, 3, 4]) {
    g[y][8] = '#6B4E3D';
  }
  for (final (x, y) in const [(9, 2), (10, 2), (10, 3), (11, 3)]) {
    g[y][x] = '#5FB36A';
  }
  g[7][5] = '#FFFFFF';
  return outline(g);
}

Grid _pear() {
  final g = blank(16, 16);
  for (var y = 0; y < 16; y++) {
    for (var x = 0; x < 16; x++) {
      if (ellipseIn(x, y, 8, 11, 5, 4.2) || ellipseIn(x, y, 8, 6.5, 2.8, 3.2)) {
        g[y][x] = x < 8 ? '#F7C948' : '#E0A93A';
      }
    }
  }
  g[6][6] = g[9][5] = '#FFF3B0';
  g[2][8] = g[1][8] = '#6B4E3D';
  g[1][9] = '#5FB36A';
  return outline(g);
}

/// A chipped rock: its corners and its dark side tell it from the round fruit.
Grid _pebble() => fromRows(
  const [
    '................', //
    '.....lllll......',
    '...lllllllmm....',
    '..llwwlllmmmm...',
    '..lwwlllmmmmmm..',
    '.lllllllmmmkmmd.',
    '.llllllmmmkkmdd.',
    '.mmlllmmmmmkddd.',
    '.mmmmmmmmmmmddd.',
    '.dmmkmmmmmddddd.',
    '.dddkkmddddddd..',
    '..ddddddddddd...',
    '................',
  ],
  const {
    'w': '#DCDAE6',
    'l': '#AFACC0',
    'm': '#85829A',
    'd': '#625F74',
    'k': '#4A475C',
  },
);

Grid _coin() {
  final g = _shadedCircle(8, 8, 6.4, '#F7C948', '#FFF0A0', '#D9822B');
  for (var y = 5; y < 11; y++) {
    g[y][8] = '#D9822B';
  }
  return outline(g);
}

Grid _drop() {
  final g = blank(16, 16);
  for (var y = 0; y < 16; y++) {
    for (var x = 0; x < 16; x++) {
      if (ellipseIn(x, y, 8, 10, 5, 5)) g[y][x] = '#4FA3D9';
    }
  }
  for (var y = 2; y < 7; y++) {
    final half = (y - 1) * 0.9;
    for (var x = 0; x < 16; x++) {
      if ((x + 0.5 - 8).abs() <= half) g[y][x] = '#4FA3D9';
    }
  }
  for (final (x, y) in const [(5, 9), (5, 10), (6, 8)]) {
    g[y][x] = '#BFE6FA';
  }
  for (var y = 11; y < 15; y++) {
    for (var x = 9; x < 16; x++) {
      if (g[y][x] != null) g[y][x] = '#2F7DB3';
    }
  }
  return outline(g);
}

Grid _ball() {
  final g = _shadedCircle(8, 8, 6.4, '#E2574C', '#F28A7E', '#B83A32');
  for (var x = 0; x < 16; x++) {
    if (g[8][x] != null) g[8][x] = '#FFFFFF';
  }
  return outline(g);
}

Grid _moon() {
  final g = blank(16, 16);
  for (var y = 0; y < 16; y++) {
    for (var x = 0; x < 16; x++) {
      if (ellipseIn(x, y, 8, 8, 6.4, 6.4) && !ellipseIn(x, y, 11, 6, 5, 5)) {
        g[y][x] = x > 4 ? '#F7C948' : '#E0A93A';
      }
    }
  }
  return outline(g);
}

Grid _bowl() {
  final g = blank(24, 12);
  for (var y = 3; y < 12; y++) {
    for (var x = 0; x < 24; x++) {
      if (ellipseIn(x, y, 12, 3, 10.5, 7)) {
        g[y][x] = y < 8 ? '#4FA3D9' : '#2F7DB3';
      }
    }
  }
  for (var x = 4; x < 20; x++) {
    g[3][x] = x % 3 != 0 ? '#F2A33A' : '#D98530';
    g[2][x] = 6 <= x && x <= 17 ? '#F2A33A' : null;
  }
  for (var x = 5; x < 9; x++) {
    g[5][x] = '#BFE6FA';
  }
  return outline(g);
}

Grid _sparkle() {
  final g = blank(9, 9);
  for (var i = 2; i <= 6; i++) {
    g[4][i] = g[i][4] = '#F7C948';
  }
  for (final i in const [0, 1, 7, 8]) {
    g[4][i] = g[i][4] = '#FFF0A0';
  }
  g[4][4] = '#FFFFFF';
  return g;
}

/// An open wicker basket: a rim over a weave that narrows towards the bottom.
Grid _basket() {
  final g = blank(32, 18);
  for (var y = 1; y < 5; y++) {
    for (var x = 1; x < 31; x++) {
      g[y][x] = y < 3 ? '#E0A93A' : '#B87A12';
    }
  }
  for (var y = 5; y < 17; y++) {
    final inset = 2 + (y - 5) ~/ 3;
    for (var x = inset; x < 32 - inset; x++) {
      final over = (x ~/ 4 + y ~/ 3).isEven;
      g[y][x] = over ? '#D98530' : '#94491F';
    }
  }
  return outline(g);
}

/// The heart of a cuddle.
Grid _heart() => fromRows(
  const [
    '...........', //
    '..rr...rr..',
    '.rwwr.rrrr.',
    '.rwrrrrrrr.',
    '.rrrrrrrrd.',
    '..rrrrrrd..',
    '...rrrrd...',
    '....rrd....',
    '.....d.....',
    '...........',
  ],
  const {'r': '#E2574C', 'w': '#FFC9C2', 'd': '#B83A32'},
);

/// A sleeper's "z".
Grid _z() => fromRows(
  const [
    '.......', //
    '.wwwww.',
    '....w..',
    '...w...',
    '..w....',
    '.wwwww.',
    '.......',
  ],
  const {'w': '#FFFFFF'},
);

/// The outlined drawing of [rows], one letter of [colours] per pixel.
Grid fromRows(List<String> rows, Map<String, String> colours) => outline([
  for (final row in rows) [for (final c in row.split('')) colours[c]],
]);
