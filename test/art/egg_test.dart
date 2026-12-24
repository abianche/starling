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

  test('the egg keeps its exact pixels', () {
    expect(
      [
        for (final palette in [PaletteGene.plum, PaletteGene.snow])
          fingerprint(egg(palette)),
      ],
      ['74d56d3c', '51d9880c'],
    );
  });
}
