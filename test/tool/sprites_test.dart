import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:starling/art/pixels.dart';

import '../../tool/sprites/catalog.dart';
import '../../tool/sprites/png.dart';
import '../../tool/sprites/store_art.dart';

void main() {
  test('the committed PNGs are exactly what the script exports', () {
    final sprites = catalog();
    final committed = {
      for (final f in [
        ...Directory(itemsDir).listSync(),
        ...Directory(minigamesDir).listSync(),
        ...Directory(roomDir).listSync(),
        ...Directory('android/app/src').listSync(recursive: true),
        ...Directory('ios/Runner').listSync(recursive: true),
        ...Directory(appStoreArtDir).listSync(),
        // Not recursive: the screenshots go in folders of their own.
        for (final language in ['en-US', 'it-IT'])
          ...Directory(playImagesDir(language)).listSync(),
      ])
        if (f.path.endsWith('.png')) f.path,
    };
    expect(committed, sprites.keys.toSet());
    for (final MapEntry(key: path, value: draw) in sprites.entries) {
      expect(
        decodePng(File(path).readAsBytesSync()).rgba,
        rgbaBytes(draw()),
        reason: '$path is stale: run dart run tool/sprites/export.dart',
      );
    }
  });

  test('a PNG round-trips through the encoder and decoder', () {
    final grid = [
      ['#FF0000', null, '#2B214026'],
      ['#2B214026', '#FFFFFF', null],
    ];
    final png = decodePng(encodePng(grid));
    expect((png.width, png.height, png.alpha), (3, 2, true));
    expect(png.rgba, rgbaBytes(grid));
  });

  test('a PNG without clear pixels has no alpha channel', () {
    final grid = [
      ['#FF0000', '#2B2140'],
    ];
    final png = decodePng(encodePng(grid));
    expect(png.alpha, isFalse);
    expect(png.rgba, rgbaBytes(grid));
  });
}
