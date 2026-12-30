/// The app icon: a Fledgling's head looking out of a plain background, in every
/// size Android and iOS need. Development builds have a "DEV" band across it.
library;

import 'dart:math' as math;

import 'package:starling/art/creature.dart';
import 'package:starling/art/pixels.dart';
import 'package:starling/domain/genome.dart';

/// Also in `android/app/src/main/res/values/colors.xml`, for the adaptive icon.
const iconBackground = '#F7C948';

/// The creature on the icon, also in the store art.
const iconGenome = Genome(
  body: BodyGene.round,
  eyes: EyesGene.large,
  wings: WingsGene.folded,
  tail: TailGene.short,
  markings: MarkingsGene.speckles,
  palette: PaletteGene.plum,
);

/// The icon as the player sees it, in dots.
const _visible = 40;

/// An adaptive icon's layers are half as large again: the launcher crops them
/// to its own shape, and shows the rest only while it moves the icon.
const _layer = 60;

/// The creature's pixel in the middle of the icon.
const _centreX = 32, _centreY = 33;

const _bandColour = '#B83A32', _bandText = '#FFFFFF';

/// How far the band's text starts below the middle: low enough to clear the
/// eyes, high enough to stay inside a round icon.
const _bandTop = 10;

const _dev = [
  '####..#####.#...#', //
  '#...#.#.....#...#',
  '#...#.#.....#...#',
  '#...#.####..#...#',
  '#...#.#.....#...#',
  '#...#.#......#.#.',
  '####..#####...#..',
];

/// Every icon file, keyed by its path.
Map<String, Grid Function()> appIcons() => {
  for (final development in const [false, true]) ...{
    for (final MapEntry(key: density, value: scale) in _densities.entries) ...{
      '${_androidRes(development)}/mipmap-$density/ic_launcher.png': () =>
          resize(icon(development: development), (48 * scale).round()),
      '${_androidRes(development)}/mipmap-$density/ic_launcher_foreground.png':
          () => resize(_foreground(_layer, development), (108 * scale).round()),
    },
    for (final (points, scale) in _iosSizes)
      '${_iosIconSet(development)}/'
          'Icon-App-${_number(points)}x${_number(points)}@${scale}x.png': () =>
          resize(icon(development: development), (points * scale).round()),
  },
};

/// Android's screen densities, in pixels per dp.
const _densities = {
  'mdpi': 1.0,
  'hdpi': 1.5,
  'xhdpi': 2.0,
  'xxhdpi': 3.0,
  'xxxhdpi': 4.0,
};

/// The sizes in the icon sets' `Contents.json`, in points and scale.
const _iosSizes = [
  (20.0, 1), (20.0, 2), (20.0, 3), //
  (29.0, 1), (29.0, 2), (29.0, 3),
  (40.0, 1), (40.0, 2), (40.0, 3),
  (60.0, 2), (60.0, 3),
  (76.0, 1), (76.0, 2),
  (83.5, 2),
  (1024.0, 1),
];

String _androidRes(bool development) =>
    'android/app/src/${development ? 'development' : 'main'}/res';

String _iosIconSet(bool development) =>
    'ios/Runner/Assets.xcassets/'
    'AppIcon${development ? '-development' : ''}.appiconset';

String _number(double v) => v == v.roundToDouble() ? '${v.toInt()}' : '$v';

/// The whole icon, opaque: the App Store refuses one with transparency.
Grid icon({bool development = false}) => [
  for (final row in _foreground(_visible, development))
    [for (final c in row) c ?? iconBackground],
];

/// The creature on a clear square of [size] dots, around the same middle at
/// any size.
Grid _foreground(int size, bool development) {
  final pet = creature(genome: iconGenome, form: CreatureForm.fledgling);
  final g = blank(size, size);
  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      final px = x - size ~/ 2 + _centreX, py = y - size ~/ 2 + _centreY;
      if (py < 0 || py >= pet.length || px < 0 || px >= pet[0].length) continue;
      final c = pet[py][px];
      // The see-through ground shadow has no ground here.
      if (c?.length == 7) g[y][x] = c;
    }
  }
  if (development) _drawBand(g);
  return g;
}

void _drawBand(Grid g) {
  final size = g.length;
  final top = size ~/ 2 + _bandTop, left = (size - _dev[0].length) ~/ 2;
  for (var y = top - 2; y < top + _dev.length + 2; y++) {
    final edge = y == top - 2 || y == top + _dev.length + 1;
    for (var x = 0; x < size; x++) {
      g[y][x] = edge ? ink : _bandColour;
    }
  }
  for (final (dy, row) in _dev.indexed) {
    for (var dx = 0; dx < row.length; dx++) {
      if (row[dx] == '#') g[top + dy][left + dx] = _bandText;
    }
  }
}

/// Scales the square [g], of solid and clear pixels, to [size] pixels a side.
///
/// Each new pixel is the average of the area it covers, so dots stay even at
/// sizes that aren't a multiple of the grid.
Grid resize(Grid g, int size) {
  final step = g.length / size;
  // How much of each old pixel every new row or column covers.
  final spans = [
    for (var i = 0; i < size; i++)
      [
        for (var at = (i * step).floor(); at < (i + 1) * step; at++)
          if (at < g.length)
            (at, math.min(at + 1, (i + 1) * step) - math.max(at, i * step)),
      ],
  ];
  final colours = <String, List<int>>{};
  String hex(double v) =>
      v.round().toRadixString(16).padLeft(2, '0').toUpperCase();
  return [
    for (final rows in spans)
      [
        for (final columns in spans)
          () {
            var solid = 0.0, red = 0.0, green = 0.0, blue = 0.0;
            for (final (y, height) in rows) {
              for (final (x, width) in columns) {
                final c = g[y][x];
                if (c == null) continue;
                final [r, gr, b] = colours[c] ??= [
                  for (final i in const [1, 3, 5])
                    int.parse(c.substring(i, i + 2), radix: 16),
                ];
                final area = height * width;
                solid += area;
                red += r * area;
                green += gr * area;
                blue += b * area;
              }
            }
            final alpha = hex(solid / (step * step) * 255);
            if (alpha == '00') return null;
            final colour =
                '#${hex(red / solid)}${hex(green / solid)}${hex(blue / solid)}';
            return alpha == 'FF' ? colour : '$colour$alpha';
          }(),
      ],
  ];
}
