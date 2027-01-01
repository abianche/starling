/// Writes every sprite, background, app icon and store picture in the catalog as
/// a PNG.
///
/// Run from the repository root: `dart run tool/sprites/export.dart`.
library;

import 'dart:io';

import 'catalog.dart';
import 'png.dart';

void main() {
  // Start from empty folders so a sprite dropped from the catalog disappears.
  for (final path in [itemsDir, minigamesDir, roomDir]) {
    final dir = Directory(path);
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  }
  final sprites = catalog();
  for (final MapEntry(key: path, value: draw) in sprites.entries) {
    File(path)
      ..createSync(recursive: true)
      ..writeAsBytesSync(encodePng(draw()));
  }
  stdout.writeln('Wrote ${sprites.length} PNGs.');
}
