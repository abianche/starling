/// Writes every sprite in the catalog to `assets/` as a PNG.
///
/// Run from the repository root: `dart run tool/sprites/export.dart`.
library;

import 'dart:io';

import 'catalog.dart';
import 'png.dart';

void main() {
  // Start from an empty folder so a sprite dropped from the catalog disappears.
  final dir = Directory(itemsDir);
  if (dir.existsSync()) dir.deleteSync(recursive: true);
  dir.createSync(recursive: true);
  final sprites = catalog();
  for (final MapEntry(key: path, value: draw) in sprites.entries) {
    File(path).writeAsBytesSync(encodePng(draw()));
  }
  stdout.writeln('Wrote ${sprites.length} sprites.');
}
