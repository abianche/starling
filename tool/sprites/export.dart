/// Writes every sprite in the catalog to `assets/` as a PNG.
///
/// Run from the repository root: `dart run tool/sprites/export.dart`.
library;

import 'dart:io';

import 'catalog.dart';
import 'png.dart';

void main() {
  // Start from empty folders so a sprite dropped from the catalog disappears.
  for (final dir in [creaturesDir, itemsDir]) {
    final d = Directory(dir);
    if (d.existsSync()) d.deleteSync(recursive: true);
    d.createSync(recursive: true);
  }
  final sprites = catalog();
  for (final MapEntry(key: path, value: draw) in sprites.entries) {
    File(path).writeAsBytesSync(encodePng(draw()));
  }
  stdout.writeln('Wrote ${sprites.length} sprites.');
}
