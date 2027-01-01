/// Helpers for the backgrounds, which are drawn at 4 pixels per dot.
library;

import 'package:starling/art/pixels.dart';

/// Pixels to a dot, and a background's size in dots: 180×320 pixels.
const sceneDot = 4, sceneWidth = 45, sceneHeight = 80;

/// Fills a rectangle of [g], leaving out what falls outside it.
void fill(Grid g, int x, int y, int width, int height, String colour) {
  for (var row = y; row < y + height; row++) {
    for (var column = x; column < x + width; column++) {
      plot(g, column, row, colour);
    }
  }
}

/// Colours one dot of [g], or none if it falls outside.
void plot(Grid g, int x, int y, String colour) {
  if (y >= 0 && y < g.length && x >= 0 && x < g[y].length) g[y][x] = colour;
}

/// [dots] with every dot made [sceneDot] pixels wide and high.
Grid enlarge(Grid dots) => [
  for (final row in dots)
    for (var i = 0; i < sceneDot; i++)
      [
        for (final colour in row)
          for (var j = 0; j < sceneDot; j++) colour,
      ],
];
