import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/sprites/catalog.dart';
import '../../tool/sprites/creature.dart';
import '../../tool/sprites/png.dart';

void main() {
  final sprites = catalog();

  test('the committed PNGs are exactly what the script exports', () {
    final committed = {
      for (final dir in [creaturesDir, itemsDir])
        for (final f in Directory(dir).listSync()) f.path,
    };
    expect(committed, sprites.keys.toSet());
    for (final MapEntry(key: path, value: draw) in sprites.entries) {
      expect(
        decodePng(File(path).readAsBytesSync()),
        rgbaRows(draw()),
        reason: '$path is stale: run dart run tool/sprites/export.dart',
      );
    }
  });

  test('every form is exported at 64×64 with every shown expression', () {
    for (final form in forms.keys) {
      for (final expression in [
        Expression.idle,
        Expression.happy,
        Expression.sad,
        Expression.asleep,
        Expression.sick,
      ]) {
        final path = CreatureSprite(Stage.adult, form, expression).path;
        final grid = sprites[path]!();
        expect((grid.length, grid[0].length), (64, 64), reason: path);
      }
    }
  });

  test('a tint recolours the plumage but keeps the shape', () {
    const own = CreatureSprite(Stage.adult, 'sage', Expression.idle);
    const tinted = CreatureSprite(
      Stage.adult,
      'sage',
      Expression.idle,
      tint: 'bulwark',
    );
    final a = own.draw(), b = tinted.draw();
    List<bool> mask(List<List<String?>> g) => [
      for (final row in g)
        for (final c in row) c != null,
    ];
    expect(mask(b), mask(a));
    expect(b, isNot(a));
    expect(tinted.path, '$creaturesDir/adult_sage_bulwark_idle.png');
  });

  test('a PNG round-trips through the encoder and decoder', () {
    final grid = [
      ['#FF0000', null],
      ['#2B214026', '#FFFFFF'],
    ];
    expect(decodePng(encodePng(grid)), rgbaRows(grid));
    expect(rgbaRows(grid)[1][0], 0x2B214026);
  });
}
