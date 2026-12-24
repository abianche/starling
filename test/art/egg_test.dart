import 'package:flutter_test/flutter_test.dart';
import 'package:starling/art/egg.dart';
import 'package:starling/domain/genome.dart';

import 'fingerprint.dart';

void main() {
  test('the egg shows its palette', () {
    expect({
      for (final palette in PaletteGene.values) fingerprint(egg(palette)),
    }, hasLength(PaletteGene.values.length));
  });
}
