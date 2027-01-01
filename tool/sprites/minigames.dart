/// The art of the three minigames: a background for each, the leaves over
/// Catch, the keys and notes of Memory Song, and the rope, flag, drum and ring
/// of Tug of War. What falls in Catch, and its basket, are in `items.dart`.
library;

import 'dart:math' as math;

import 'package:starling/art/pixels.dart';

import 'items.dart';
import 'scene.dart';

/// Every minigame picture by name.
final minigameArt = <String, Grid Function()>{
  'catch_orchard': _orchard,
  'catch_leaves': _leaves,
  'song_stage': _stage,
  for (final key in _keys.entries) ...{
    'song_${key.key}': () => _key(key.value, lit: false),
    'song_${key.key}_lit': () => _key(key.value, lit: true),
  },
  'song_note': () => _note('#FFFFFF'),
  'song_note_done': () => _note('#7FD98A'),
  'tug_field': _field,
  'tug_rope': _rope,
  'tug_knot': _knot,
  'tug_flag': _flag,
  'tug_drum': () => _drum(26, '#3F86AB', '#2A6583'),
  'tug_drum_beat': () => _drum(28, '#FFE680', '#F7C948'),
  'tug_drum_hit': () => _drum(28, '#8FDB94', '#5FB36A'),
  'tug_rings': _rings,
};

// Catch

const _cloud = '#FFFFFF', _cloudShade = '#DDF1FB';
const _grass = '#5FB36A', _grassLight = '#86CC7E', _grassDark = '#4C9A5B';

/// The first row of the ground, where the game stands the basket.
const _orchardGround = 66;

// The game stretches the edges of a background over the rest of the screen, so
// the last row is plain and nothing stands against a side.

/// An orchard on a clear day, seen from under a tree.
Grid _orchard() {
  final g = blank(sceneWidth, sceneHeight);
  fill(g, 0, 0, sceneWidth, 26, '#A9DCF7');
  fill(g, 0, 26, sceneWidth, 16, '#BFE6FA');
  fill(g, 0, 42, sceneWidth, 24, '#D6F0FB');

  _drawCloud(g, 4, 15, 11);
  _drawCloud(g, 29, 22, 13);
  _drawCloud(g, 9, 34, 9);

  _hills(g, '#B5DFD2', (x) => 50 + 2.5 * math.sin(x / 6.5));
  _hills(g, '#98D2B2', (x) => 56 + 2 * math.sin(x / 5 + 2.4));
  for (final (x, y) in const [(4, 57), (12, 59), (33, 58), (40, 56)]) {
    _tree(g, x, y);
  }

  fill(g, 0, _orchardGround, sceneWidth, 14, _grass);
  for (var x = 0; x < sceneWidth; x++) {
    plot(g, x, _orchardGround, _grassLight);
    if (x % 5 == 1 || x % 7 == 3) plot(g, x, _orchardGround - 1, _grassLight);
  }
  for (final (x, y) in const [
    (3, 69), (11, 68), (19, 70), (27, 68), (35, 69), (42, 68), //
    (22, 74), (20, 77), (24, 78),
  ]) {
    plot(g, x, y, _grassDark);
    plot(g, x + 1, y - 1, _grassDark);
  }
  for (final (x, y, colour) in const [
    (7, 68, '#FFFFFF'), (16, 68, '#F7C948'), (31, 68, '#FFFFFF'), //
    (39, 68, '#F28A7E'), (22, 71, '#FFFFFF'), (23, 76, '#F7C948'),
  ]) {
    plot(g, x, y, colour);
  }
  _drawLeaves(g);
  return enlarge(g);
}

void _drawCloud(Grid g, int x, int y, int width) {
  fill(g, x + 3, y, width - 7, 1, _cloud);
  fill(g, x + 1, y + 1, width - 3, 1, _cloud);
  fill(g, x, y + 2, width, 1, _cloud);
  fill(g, x + 1, y + 3, width - 2, 1, _cloudShade);
}

/// Hills from the height [top] gives for each column down to the bottom.
void _hills(Grid g, String colour, double Function(int x) top) {
  for (var x = 0; x < sceneWidth; x++) {
    final y = top(x).round();
    fill(g, x, y, 1, sceneHeight - y, colour);
  }
}

/// A fruit tree, [x] the middle of its trunk and [y] the top of its leaves.
void _tree(Grid g, int x, int y) {
  fill(g, x, y + 5, 1, _orchardGround - y - 5, '#A97649');
  for (final (row, half) in const [(0, 1), (1, 2), (2, 3), (3, 3), (4, 2)]) {
    fill(g, x - half, y + row, half * 2 + 1, 1, '#6DBB7C');
  }
  fill(g, x - 1, y + 1, 2, 1, '#8FD08F');
  fill(g, x - 2, y + 2, 1, 1, '#8FD08F');
  fill(g, x, y + 4, 3, 1, '#57A569');
  plot(g, x + 1, y + 2, '#E8877C');
  plot(g, x - 1, y + 3, '#E8877C');
}

/// The leaves of the orchard's picture again, for the game to draw over what
/// falls, so it comes out from behind them.
Grid _leaves() {
  final g = blank(sceneWidth, 8);
  _drawLeaves(g);
  return enlarge(g);
}

/// The branches the fruit falls from, across the top. The first row and the
/// sides are plain, since the game stretches them outwards.
void _drawLeaves(Grid g) {
  const light = '#7CC48A', base = '#4FA361', dark = '#39834D';
  // How far down the leaves reach, column by column.
  const edge = [5, 6, 7, 7, 6, 5, 4, 5, 6, 6, 5, 6, 7, 8, 7, 6, 5, 6, 6, 5];
  for (var x = 0; x < sceneWidth; x++) {
    final bottom = edge[x % edge.length];
    fill(g, x, 0, 1, bottom, base);
    plot(g, x, bottom - 1, dark);
    if (x % 4 != 1) plot(g, x, bottom - 2, dark);
  }
  for (var i = 0; i < 12; i++) {
    final x = 1 + i * 11 % (sceneWidth - 4), y = 1 + i % 3;
    fill(g, x, y, 3, 1, light);
    plot(g, x + 1, y + 1, light);
    plot(g, 1 + (x + 5) % (sceneWidth - 2), y, dark);
  }
}

// Memory Song

/// The first row of the stage's floor, and the one below its front edge.
const _stageFloor = 34, _stageFront = 44;

/// A theatre with a spotlight on the creature. The keys go on the plain part
/// below the stage.
Grid _stage() {
  const wall = '#A48FD6', wallStripe = '#9A84CE', wallLit = '#CDBDF0';
  const boards = '#CF9A6B', seam = '#B98457', boardsLit = '#F0CDA0';
  const pit = '#6A55A6', pitDark = '#5F4B99';
  const middle = sceneWidth ~/ 2;
  final g = blank(sceneWidth, sceneHeight);

  fill(g, 0, 0, sceneWidth, _stageFloor, wall);
  for (var x = 1; x < sceneWidth; x += 6) {
    fill(g, x, 0, 3, _stageFloor, wallStripe);
  }
  for (final (x, y) in const [(10, 14), (34, 12), (12, 26), (33, 24)]) {
    plot(g, x, y, '#F4E9A6');
  }
  // The light widens as it comes down.
  for (var y = 0; y < _stageFloor; y++) {
    final half = 3 + y * 8 ~/ _stageFloor;
    fill(g, middle - half, y, half * 2 + 1, 1, wallLit);
  }

  fill(g, 0, _stageFloor, sceneWidth, _stageFront - _stageFloor, boards);
  for (var y = _stageFloor + 2; y < _stageFront; y += 3) {
    fill(g, 0, y, sceneWidth, 1, seam);
  }
  for (var y = _stageFloor; y < _stageFront; y++) {
    for (var x = 0; x < sceneWidth; x++) {
      if (ellipseIn(x, y, middle + 0.5, 38.5, 12.5, 3.6)) {
        g[y][x] = boardsLit;
      }
    }
  }
  fill(g, 0, _stageFloor, 11, 1, '#8E6A50');
  fill(g, sceneWidth - 11, _stageFloor, 11, 1, '#8E6A50');

  fill(g, 0, _stageFront, sceneWidth, sceneHeight - _stageFront, pit);
  fill(g, 0, _stageFront, sceneWidth, 1, '#8E5A3C');
  fill(g, 0, _stageFront + 1, sceneWidth, 1, pitDark);

  _curtains(g);
  return enlarge(g);
}

void _curtains(Grid g) {
  const red = '#CC4B43', light = '#E56F63', dark = '#9C332F';
  const gold = '#F7C948', goldShade = '#D9922B';
  // The folds, from a side inwards.
  const folds = [red, light, red, dark, red, light, dark];
  for (var y = 0; y < _stageFloor + 2; y++) {
    // Tied back two thirds down.
    final width = switch (y) {
      < 20 => 7,
      < 23 => 6,
      < 25 => 5,
      < 27 => 4,
      < 30 => 5,
      _ => 6,
    };
    for (var i = 0; i < width; i++) {
      final colour = y == 25 || y == 26
          ? (y == 25 ? gold : goldShade)
          : (i == width - 1 ? dark : folds[i]);
      plot(g, i, y, colour);
      plot(g, sceneWidth - 1 - i, y, colour);
    }
  }
  // The drapes along the top, each one lower in its middle.
  const drape = 9, depth = [6, 7, 8, 8, 9, 8, 8, 7, 6];
  for (var x = 0; x < sceneWidth; x++) {
    final bottom = depth[x % drape];
    fill(g, x, 0, 1, bottom, x > 0 && x % drape == 0 ? dark : red);
    if (x % drape case 2 || 3) fill(g, x, 0, 1, bottom - 2, light);
    plot(g, x, bottom - 1, gold);
  }
}

typedef _KeyStyle = ({
  String face,
  String shape,
  String lit,

  /// Half the width of the shape's row, counted from its top.
  double Function(int row) half,
});

/// Half the height of a key's shape.
const _shapeRadius = 13;

/// The rows from the middle of the shape to the middle of [row].
double _fromMiddle(int row) => (row + 0.5 - _shapeRadius).abs();

final _keys = <String, _KeyStyle>{
  'circle': (
    face: '#B5432B',
    shape: '#F08272',
    lit: '#FFAE9C',
    half: (row) => math.sqrt(sq(_shapeRadius * 1.0) - sq(_fromMiddle(row))),
  ),
  'triangle': (
    face: '#C98A1B',
    shape: '#FBD968',
    lit: '#FFE680',
    half: (row) => (row + 1) / 2,
  ),
  // Shorter than the others, so it doesn't look bigger.
  'square': (
    face: '#376D43',
    shape: '#7CC47F',
    lit: '#A5E8A0',
    half: (row) => _fromMiddle(row) < _shapeRadius - 2 ? _shapeRadius - 2 : 0,
  ),
  'diamond': (
    face: '#2A6583',
    shape: '#6DBBD4',
    lit: '#9ADBEE',
    half: (row) => _shapeRadius + 0.5 - _fromMiddle(row),
  ),
};

/// A raised key with its shape on it. Lit, it has a white edge and the shape
/// glows.
Grid _key(_KeyStyle style, {required bool lit}) {
  const width = 76, height = 58, lip = 5;
  final face = lit ? style.lit : style.face;
  final g = blank(width, height);

  // The key and its lip, a little darker, both with rounded corners.
  void block(int top, int bottom, int inset, String colour) {
    for (var y = top; y < bottom; y++) {
      final fromEdge = math.min(y - top, bottom - 1 - y);
      final cut = inset + const [3, 1, 1].elementAtOrElse(fromEdge, 0);
      fill(g, cut, y, width - cut * 2, 1, colour);
    }
  }

  block(1, height - 1, 1, mix(face, ink, lit ? 0.3 : 0.45));
  block(1, height - 1 - lip, 1, lit ? '#FFFFFF' : mix(face, '#FFFFFF', 0.35));
  block(lit ? 4 : 2, height - 1 - lip - (lit ? 3 : 0), lit ? 4 : 1, face);

  const cx = width ~/ 2, top = (height - lip) ~/ 2 - _shapeRadius;
  final shape = blank(width, height);
  for (var row = 0; row < _shapeRadius * 2; row++) {
    final half = style.half(row).round();
    fill(shape, cx - half, top + row, half * 2, 1, style.shape);
  }
  if (lit) {
    // Two steps of glow around the shape.
    var glow = shape;
    for (final (steps, t) in const [(3, 0.75), (3, 0.4)]) {
      for (var i = 0; i < steps; i++) {
        glow = outline(glow, i.isEven ? '#FFFFFE' : '#FFFFFD');
      }
      final colour = mix(face, '#FFFFFF', t);
      for (var y = 5; y < height - lip - 5; y++) {
        for (var x = 5; x < width - 5; x++) {
          if (glow[y][x] != null && g[y][x] == face) g[y][x] = colour;
        }
      }
    }
  }
  final outlined = outline(shape);
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final colour = outlined[y][x];
      if (colour == null) continue;
      // Light from the top left: a bright edge there and a dark one opposite.
      final inside = shape[y][x] != null;
      final bright =
          inside && (shape[y - 1][x] == null || shape[y][x - 1] == null);
      final shaded =
          inside && (shape[y + 1][x] == null || shape[y][x + 1] == null);
      g[y][x] = !inside
          ? colour
          : lit
          ? '#FFFFFF'
          : bright
          ? mix(style.shape, '#FFFFFF', 0.55)
          : shaded
          ? mix(style.shape, style.face, 0.45)
          : style.shape;
    }
  }
  return outline(g);
}

extension on List<int> {
  int elementAtOrElse(int index, int other) =>
      index < length ? this[index] : other;
}

/// A quaver, one for each note of the round.
Grid _note(String colour) => fromRows(
  const [
    '.........', //
    '...nnnn..',
    '...nnnn..',
    '...n..n..',
    '...n..n..',
    '.nnn.nn..',
    '.nnn.nn..',
    '.........',
  ],
  {'n': colour},
);

// Tug of War

/// The first row of the ground, and the three marks the flag moves between.
const _fieldGround = 30;
const _fieldMarks = [17, 22, 27];

/// A playing field at sunset, with bunting and a fence. The flag's marks are on
/// the lighter strip where the creatures stand.
Grid _field() {
  const sand = '#D9A566', sandLight = '#E8BE86', sandDark = '#C48F52';
  final g = blank(sceneWidth, sceneHeight);
  fill(g, 0, 0, sceneWidth, 12, '#FFD9B0');
  fill(g, 0, 12, sceneWidth, 10, '#FFE3C2');
  fill(g, 0, 22, sceneWidth, 8, '#FFEED6');
  for (var y = 12; y < _fieldGround; y++) {
    for (var x = 0; x < sceneWidth; x++) {
      if (ellipseIn(x, y, 22.5, 24, 7, 7)) g[y][x] = '#FFF8E6';
    }
  }
  _hills(g, '#F2C79B', (x) => 24 + 2 * math.sin(x / 6 + 1.2));
  _hills(g, '#C9C98A', (x) => 27 + 1.2 * math.sin(x / 4.5));
  _bunting(g);

  // The fence.
  const wood = '#B0713F', woodLight = '#CC8D57';
  fill(g, 0, 26, sceneWidth, 1, woodLight);
  fill(g, 0, 28, sceneWidth, 1, wood);
  for (var x = 2; x < sceneWidth; x += 8) {
    fill(g, x, 25, 1, 5, wood);
  }

  fill(g, 0, _fieldGround, sceneWidth, sceneHeight - _fieldGround, sand);
  fill(g, 0, _fieldGround, sceneWidth, 1, '#8DB86B');
  fill(g, 0, 33, sceneWidth, 7, sandLight);
  fill(g, 0, 40, sceneWidth, 1, sandDark);
  for (final x in _fieldMarks) {
    fill(g, x, 36, 1, 3, '#FFF8E6');
  }
  for (final (x, y) in const [
    (3, 44), (40, 43), (33, 46), (9, 49), (42, 54), (2, 58), //
    (38, 72), (6, 71), (12, 76), (31, 77), (41, 66), (20, 43),
  ]) {
    fill(g, x, y, 2, 1, sandDark);
    plot(g, x, y - 1, sandLight);
  }
  for (final (x, y) in const [(5, 54), (40, 61), (4, 66), (39, 77), (25, 78)]) {
    plot(g, x, y, '#8DB86B');
    plot(g, x + 1, y - 1, '#8DB86B');
    plot(g, x + 2, y, '#8DB86B');
  }
  return enlarge(g);
}

/// Two strings of flags across the sky, below the time bar.
void _bunting(Grid g) {
  const colours = ['#E5533D', '#F7C948', '#4FA3D9', '#5FB36A'];
  const half = sceneWidth / 2;
  int string(int x) {
    final along = (x % half) / half * 2 - 1;
    return (8 + 3 * (1 - along * along)).round();
  }

  for (var x = 0; x < sceneWidth; x++) {
    plot(g, x, string(x), '#A97649');
  }
  // Each flag hangs level, from where the string is at its middle.
  for (var i = 0; i < sceneWidth ~/ 5; i++) {
    final middle = i * 5 + 2, top = string(middle) + 1;
    final colour = colours[i % colours.length];
    fill(g, middle - 1, top, 3, 2, colour);
    plot(g, middle, top + 2, colour);
  }
}

/// A length of twisted rope, longer than the game ever shows.
Grid _rope() {
  const width = 120, height = 7;
  final g = blank(width, height);
  for (var y = 1; y < height - 1; y++) {
    for (var x = 0; x < width; x++) {
      g[y][x] = switch ((x + y) % 6) {
        0 => '#A8743E',
        1 || 2 => '#F3E3B8',
        _ => y > 3 ? '#C79A5B' : '#DDBB80',
      };
    }
  }
  return outline(g);
}

/// The knot each creature holds the rope by.
Grid _knot() => fromRows(
  const [
    '...........', //
    '...lllll...',
    '..lllmmmm..',
    '.llmmmdmmm.',
    '.lmmdmmmdm.',
    '.lmmmmdmmd.',
    '.mmdmmmmdd.',
    '..mmmmddd..',
    '...ddddd...',
    '...........',
  ],
  const {'l': '#F3E3B8', 'm': '#DDBB80', 'd': '#A8743E'},
);

/// The ribbon tied around the middle of the rope.
Grid _flag() => fromRows(
  const [
    '............', //
    '...rrrrrr...',
    '..rllrrrrd..',
    '..rlrrrrrd..',
    '..rrrrrrrd..',
    '..rrrrrrdd..',
    '...rrrrdd...',
    '...lrrrrd...',
    '..lrrrrrrd..',
    '..lrrrrrrd..',
    '..lrrddrrd..',
    '.lrrd..drrd.',
    '.lrd....drd.',
    '.rd......dd.',
    '............',
  ],
  const {'r': '#E5533D', 'l': '#FF9A86', 'd': '#A9322A'},
);

/// A drum seen from above, [radius] pixels to its edge, its skin shaded from
/// [light] to [base].
Grid _drum(int radius, String light, String base) {
  // Even, so it's centred on the edge between two pixels like the rings.
  const size = 60, middle = size / 2;
  final g = blank(size, size);
  void disc(double r, String colour, {double dx = 0, double dy = 0}) {
    for (var y = 0; y < size; y++) {
      for (var x = 0; x < size; x++) {
        if (ellipseIn(x, y, middle + dx, middle + dy, r, r)) g[y][x] = colour;
      }
    }
  }

  final r = radius.toDouble();
  disc(r, ink);
  disc(r - 1, '#8E4A22');
  disc(r - 2, '#C9814A', dx: -0.5, dy: -0.5);
  // Pegs around the rim.
  for (var i = 0; i < 12; i++) {
    final angle = (i + 0.5) * math.pi / 6;
    final x = (middle + (r - 3.5) * math.cos(angle)).floor();
    final y = (middle + (r - 3.5) * math.sin(angle)).floor();
    fill(g, x, y, 2, 2, '#FFE9B8');
  }
  disc(r - 6, ink);
  disc(r - 7, mix(base, ink, 0.25));
  disc(r - 7.5, base, dx: -0.5, dy: -0.5);
  disc(r - 11, light);
  disc(r - 13, base);
  return g;
}

/// The smallest and the largest ring, in pixels to their outer edge, and how
/// many are in a row of the sheet.
const _firstRing = 28, _lastRing = 64, _ringColumns = 7;

/// The ring that closes in on the drum, one picture per size from the smallest
/// up, in a sheet: the game can't resize pixel art.
Grid _rings() {
  const size = _lastRing * 2, rings = _lastRing - _firstRing + 1;
  final rows = (rings / _ringColumns).ceil();
  final g = blank(size * _ringColumns, size * rows);
  for (var i = 0; i < rings; i++) {
    final left = i % _ringColumns * size, top = i ~/ _ringColumns * size;
    final outer = _firstRing + i;
    for (var y = 0; y < size; y++) {
      for (var x = 0; x < size; x++) {
        bool within(int r) =>
            ellipseIn(x, y, size / 2, size / 2, r.toDouble(), r.toDouble());
        if (!within(outer) || within(outer - 5)) continue;
        g[top + y][left + x] = within(outer - 1) && !within(outer - 4)
            ? (within(outer - 3) ? '#FFE9B8' : '#FFFFFF')
            : ink;
      }
    }
  }
  return g;
}
