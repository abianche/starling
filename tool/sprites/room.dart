/// The pet's room, by day and by night: wall, floor, a window, a bed and a
/// food bowl.
library;

import 'package:starling/art/pixels.dart';

import 'scene.dart';

/// The same as in `lib/game/room/room_colors.dart`; a test checks it.
const _wall = '#B9D3C2', _floor = '#BE8A5E';

const _wallStripe = '#B0CCBA';
const _skirting = '#FFF3CC', _skirtingShade = '#8E6A50';
const _floorSeam = '#A97649';

/// The first row of the skirting board and of the floor. The pet stands a few
/// rows below, on the floor.
const _skirtingTop = 36, _floorTop = 38;

/// Every room picture by name.
final rooms = <String, Grid Function()>{
  'day': () => _room(night: false),
  'night': () => _room(night: true),
};

Grid _room({required bool night}) {
  final g = blank(sceneWidth, sceneHeight);
  _wallAndFloor(g);
  _window(g, night: night);
  _bed(g);
  _bowl(g);
  return enlarge(g);
}

/// The game stretches the edges over the rest of the screen, so the last row
/// is plain floor and no two boards meet on a side.
void _wallAndFloor(Grid g) {
  fill(g, 0, 0, sceneWidth, _skirtingTop, _wall);
  for (var x = 3; x < sceneWidth; x += 6) {
    fill(g, x, 0, 3, _skirtingTop, _wallStripe);
  }
  fill(g, 0, _skirtingTop, sceneWidth, 1, _skirting);
  fill(g, 0, _skirtingTop + 1, sceneWidth, 1, _skirtingShade);

  fill(g, 0, _floorTop, sceneWidth, sceneHeight - _floorTop, _floor);
  const board = 6;
  for (var y = _floorTop + board - 1; y < sceneHeight - 1; y += board) {
    fill(g, 0, y, sceneWidth, 1, _floorSeam);
    // Where two boards of the row meet.
    final joint = (y ~/ board).isEven ? 14 : 33;
    fill(g, joint, y - board + 1, 1, board - 1, _floorSeam);
  }
}

/// Left of the pet, in the part of the wall the overlays leave free.
void _window(Grid g, {required bool night}) {
  const x = 2, y = 24, size = 11;
  const frame = '#FFF3CC', frameShade = '#E0B47E', sill = '#94491F';
  fill(g, x, y, size, size, frame);
  fill(g, x + 1, y + 1, size - 2, size - 2, night ? '#232E63' : '#BFE6FA');
  void dots(String colour, List<(int, int)> at) {
    for (final (dx, dy) in at) {
      g[y + 1 + dy][x + 1 + dx] = colour;
    }
  }

  if (night) {
    dots('#F4E9A6', const [(6, 0), (7, 0), (5, 1), (6, 1)]);
    dots('#F4E9A6', const [(5, 2), (6, 2), (6, 3), (7, 3)]);
    dots('#FFFFFF', const [(1, 2), (2, 6), (7, 6)]);
    dots('#3A4A8F', const [(0, 8), (1, 8), (2, 8), (3, 8), (6, 8), (7, 8)]);
  } else {
    dots('#FFFFFF', const [(1, 2), (2, 2), (0, 3), (1, 3), (2, 3), (3, 3)]);
    dots('#FFFFFF', const [(6, 5), (7, 5), (5, 6), (6, 6), (7, 6), (8, 6)]);
    dots('#7CC48A', const [(0, 7), (1, 7), (2, 7), (7, 8), (8, 8)]);
    dots('#7CC48A', const [(0, 8), (1, 8), (2, 8), (3, 8), (5, 8), (6, 8)]);
  }
  // The bars between the panes.
  fill(g, x + size ~/ 2, y + 1, 1, size - 2, frame);
  fill(g, x + 1, y + size ~/ 2, size - 2, 1, frame);
  fill(g, x, y + size - 1, size, 1, frameShade);
  fill(g, x - 1, y + size, size + 2, 1, sill);
}

/// Right of the pet, its head against the wall.
void _bed(Grid g) {
  const x = 31, wood = '#94491F', woodShade = '#5E2E15';
  // Headboard and foot.
  fill(g, 42, 31, 2, 15, wood);
  fill(g, 43, 31, 1, 15, woodShade);
  fill(g, x, 37, 2, 9, wood);
  fill(g, x, 37, 1, 9, woodShade);
  // Mattress, on its frame.
  fill(g, 33, 38, 9, 2, '#F7F3FF');
  fill(g, 33, 40, 9, 3, '#D5DEE2');
  fill(g, 33, 43, 9, 1, wood);
  fill(g, 33, 44, 9, 1, woodShade);
  // Pillow.
  fill(g, 38, 36, 4, 2, '#FFFFFF');
  fill(g, 38, 38, 4, 1, '#D5DEE2');
  // Blanket.
  fill(g, 33, 37, 5, 2, '#E2574C');
  fill(g, 33, 39, 5, 4, '#B83A32');
  fill(g, 37, 37, 1, 6, '#F28A7E');
}

/// In front of the pet, to its left: wider at the bottom, so it can't tip over.
void _bowl(Grid g) {
  const blue = '#4FA3D9', shade = '#2F7DB3', light = '#BFE6FA';
  const food = '#94491F', foodLight = '#E0A93A';
  fill(g, 5, 43, 5, 1, food);
  fill(g, 6, 43, 1, 1, foodLight);
  fill(g, 4, 44, 7, 1, food);
  fill(g, 5, 44, 1, 1, foodLight);
  fill(g, 8, 44, 1, 1, foodLight);
  fill(g, 3, 45, 9, 1, light);
  fill(g, 3, 46, 9, 2, blue);
  fill(g, 2, 48, 11, 1, shade);
  fill(g, 2, 49, 11, 1, _floorSeam);
}
