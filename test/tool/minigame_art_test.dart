import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:starling/art/pixels.dart';
import 'package:starling/game/minigames/memory_song/memory_song_run.dart';
import 'package:starling/game/minigames/minigame_colors.dart';

import '../../tool/sprites/minigames.dart';
import '../../tool/sprites/scene.dart';

void main() {
  Grid picture(String name) => minigameArt[name]!();

  for (final (name, bottom) in const [
    ('catch_orchard', orchardGrass),
    ('song_stage', stageFront),
    ('tug_field', fieldSand),
  ]) {
    test('$name fills the game at 4 pixels per dot', () {
      final g = picture(name);
      expect((g[0].length, g.length), (180, 320));
      for (var y = 0; y < g.length; y++) {
        for (var x = 0; x < g[y].length; x++) {
          expect(g[y][x], isNotNull, reason: '($x, $y)');
          expect(
            g[y][x],
            g[y - y % sceneDot][x - x % sceneDot],
            reason: '($x, $y)',
          );
        }
      }
    });

    test('the last row of $name is the colour of the navigation bar', () {
      final colour = bottom.toARGB32() & 0xFFFFFF;
      final hex = colour.toRadixString(16).padLeft(6, '0').toUpperCase();
      expect(picture(name).last, everyElement('#$hex'));
    });
  }

  test('every key differs from the others, and from itself lit', () {
    final keys = [
      for (final key in SongKey.values) ...[
        picture('song_${key.name}'),
        picture('song_${key.name}_lit'),
      ],
    ];
    expect(keys.map((g) => '$g').toSet(), hasLength(keys.length));
    for (final g in keys) {
      expect((g[0].length, g.length), (76, 58));
    }
  });

  test('the keys still differ without their colours', () {
    // The outline of a key and its shape.
    final shapes = {
      for (final key in SongKey.values)
        [
          for (final row in picture('song_${key.name}'))
            row.map((c) => c == ink ? '#' : '.').join(),
        ].join('\n'),
    };
    expect(shapes, hasLength(SongKey.values.length));
  });

  test('the sheet holds the 37 rings the game closes in with', () {
    const size = 128;
    final g = picture('tug_rings');
    expect((g[0].length, g.length), (7 * size, 6 * size));
    for (var i = 0; i <= 36; i++) {
      final left = i % 7 * size, top = i ~/ 7 * size;
      final drawn = [
        for (var x = 0; x < size; x++)
          if (g[top + size ~/ 2][left + x] != null) x,
      ];
      // From the drum's edge on the beat, a pixel wider each.
      expect(drawn.reduce(math.max) - size ~/ 2 + 1, 28 + i, reason: 'ring $i');
    }
  });
}
