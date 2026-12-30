/// The stores' artwork: the Google Play icon and feature graphic, and the App
/// Store's header and search results art. The name is its only text, so one
/// picture serves every language.
library;

import 'dart:math' as math;

import 'package:starling/art/creature.dart';
import 'package:starling/art/pixels.dart';

import 'app_icon.dart';

const _sky = '#BFE6FA', _cloud = '#FFFFFF';
const _farHills = '#9BD3C4', _nearHills = '#7CC48A', _grass = '#5FB36A';

/// Between the creature and the name.
const _gap = 14;

/// How far the creature's feet are below the middle of the picture.
const _ground = 28;

/// The game's font, Pixelify Sans, drawn by hand at the creature's scale. The
/// letters stand on row [_baseline].
const _baseline = 15;
const _letters = [
  [
    '..#######..', '..#######..', '###.....###', '###.....###', //
    '###........', '###........', '..#######..', '..#######..',
    '........###', '........###', '###.....###', '###.....###',
    '###.....###', '..#######..', '..#######..',
  ],
  [
    '..###......', '..###......', '..###......', '..###......', //
    '##########.', '##########.', '..###......', '..###......',
    '..###......', '..###......', '..###......', '..###...###',
    '..###...###', '....#####..', '....#####..',
  ],
  [
    '', '', '', '', //
    '..#######....', '..#######....', '###.....###..', '###.....###..',
    '###.....###..', '###.....###..', '###.....###..', '###.....###..',
    '###.....###..', '..#######.###', '..#######.###',
  ],
  [
    '', '', '', '', //
    '..#######..', '..#######..', '###.....###', '###.....###',
    '###.....###', '###........', '###........', '###........',
    '###........', '###........', '###........',
  ],
  [
    '###', '###', '###', '###', '###', '###', '###', '###', //
    '###', '###', '###', '###', '###', '###', '###',
  ],
  [
    '###', '###', '###', '', '###', '###', '###', '###', //
    '###', '###', '###', '###', '###', '###', '###',
  ],
  [
    '', '', '', '', //
    '#########..', '#########..', '###.....###', '###.....###',
    '###.....###', '###.....###', '###.....###', '###.....###',
    '###.....###', '###.....###', '###.....###',
  ],
  [
    '', '', '', '', //
    '..#######..', '..#######..', '###.....###', '###.....###',
    '###.....###', '###.....###', '###.....###', '..#########',
    '..#########', '........###', '###.....###', '###.....###',
    '###.....###', '..#######..', '..#######..',
  ],
];
const _letterGap = 3;

/// Clouds by their middle and width, from the middle of the picture. The App
/// Store's art is wide enough to show the outer ones.
const _clouds = [
  (-84, -36, 22), (8, -42, 16), (86, -34, 24), //
  (-150, -62, 30), (-36, -82, 26), (62, -96, 32), (158, -70, 26),
  (-206, -28, 24), (212, -30, 22), (-110, -112, 24), (120, -118, 20),
];

/// Every store picture, keyed by its path.
Map<String, Grid Function()> storeArt() => {
  for (final language in const ['en-US', 'it-IT']) ...{
    '${playImagesDir(language)}/icon.png': () => resize(icon(), 512),
    '${playImagesDir(language)}/featureGraphic.png': () =>
        _banner(1024, 500, 5),
  },
  // The App Store crops these differently per device and orientation, so what
  // matters is small and in the middle.
  '$appStoreArtDir/app-store-header.png': () => _banner(5244, 2950, 11),
  '$appStoreArtDir/app-store-search.png': () => _banner(3840, 2560, 9),
};

const appStoreArtDir = 'docs/store';

String playImagesDir(String language) =>
    'android/fastlane/metadata/android/$language/images';

/// The creature and the game's name on the hills, [width]×[height] pixels with
/// [dot] pixels to a dot. Dots at the edges can be cut.
Grid _banner(int width, int height, int dot) {
  final columns = 2 * (width / dot / 2).ceil();
  final rows = 2 * (height / dot / 2).ceil();
  final scene = _scene(columns, rows);
  final left = (columns * dot - width) ~/ 2, top = (rows * dot - height) ~/ 2;
  final scaled = [
    for (final row in scene)
      [for (var x = 0; x < width; x++) row[(x + left) ~/ dot]],
  ];
  return [for (var y = 0; y < height; y++) scaled[(y + top) ~/ dot]];
}

Grid _scene(int columns, int rows) {
  final middleX = columns ~/ 2, middleY = rows ~/ 2;
  final g = [
    for (var y = 0; y < rows; y++) List<String?>.filled(columns, _sky),
  ];

  void set(int x, int y, String colour) {
    if (x >= 0 && x < columns && y >= 0 && y < rows) g[y][x] = colour;
  }

  for (final (x, y, width) in _clouds) {
    for (final (row, inset) in const [(0, 6), (1, 3), (2, 0)]) {
      for (var dx = inset; dx < width - inset; dx++) {
        for (final dy in const [0, 1]) {
          set(
            middleX + x - width ~/ 2 + dx,
            middleY + y + row * 2 + dy,
            _cloud,
          );
        }
      }
    }
  }

  for (var x = 0; x < columns; x++) {
    final at = x - middleX;
    final far = _ground - 13 + 6 * math.sin(at / 31) + 3 * math.sin(at / 13);
    final near = _ground - 6 + 4 * math.sin(at / 43 + 2);
    for (var y = 0; y < rows; y++) {
      final from = y - middleY;
      if (from >= _ground - 1) {
        g[y][x] = _grass;
      } else if (from >= near) {
        g[y][x] = _nearHills;
      } else if (from >= far) {
        g[y][x] = _farHills;
      }
    }
  }

  final pet = creature(
    genome: iconGenome,
    form: CreatureForm.fledgling,
    expression: Expression.happy,
  );
  bool solid(String? c) => c?.length == 7;
  final feet = pet.lastIndexWhere((row) => row.any(solid));
  final petLeft = pet
      .map((row) => row.indexWhere(solid))
      .where((x) => x >= 0)
      .reduce(math.min);
  final petRight = pet.map((row) => row.lastIndexWhere(solid)).reduce(math.max);
  final petWidth = petRight - petLeft + 1;
  final nameWidth =
      _letters.fold(0, (sum, letter) => sum + letter.last.length) +
      _letterGap * (_letters.length - 1);
  final left = middleX - (petWidth + _gap + nameWidth) ~/ 2;
  for (final (y, row) in pet.indexed) {
    for (final (x, c) in row.indexed) {
      if (c == null) continue;
      // Only the ground shadow is see-through.
      final colour = c.length == 7
          ? c
          : mix(
              _grass,
              c.substring(0, 7),
              int.parse(c.substring(7), radix: 16) / 255,
            );
      set(left + x - petLeft, middleY + _ground + y - feet, colour);
    }
  }

  var x = left + petWidth + _gap;
  for (final letter in _letters) {
    for (final (dy, row) in letter.indexed) {
      for (var dx = 0; dx < row.length; dx++) {
        if (row[dx] == '#') set(x + dx, middleY - _baseline + 2 + dy, ink);
      }
    }
    x += letter.last.length + _letterGap;
  }
  return g;
}
