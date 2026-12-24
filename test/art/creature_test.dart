import 'package:flutter_test/flutter_test.dart';
import 'package:starling/art/creature.dart';
import 'package:starling/art/pixels.dart';

import 'fingerprint.dart';

const _looks = [
  Expression.idle,
  Expression.happy,
  Expression.sad,
  Expression.asleep,
  Expression.sick,
];

void main() {
  test('every form keeps its exact pixels in every look', () {
    // Taken from sprites that matched the PNGs the game used to ship.
    const fingerprints = {
      CreatureForm.darter: [
        'c7dfc6fd',
        '34d4f384',
        '2cacf107',
        'dc5ae6ff',
        '7bfe0ff7',
      ],
      CreatureForm.sage: [
        'f85d14a4',
        '724c5a40',
        'a7333716',
        '4fcc399a',
        '0d71d3fa',
      ],
      CreatureForm.bulwark: [
        '4573093e',
        '89e71b7b',
        '58e5eac6',
        '5d73b62b',
        '0733c40a',
      ],
      CreatureForm.lumen: [
        '42e5b636',
        'b31fdc05',
        'f08b9630',
        'e24aac20',
        '7a841014',
      ],
      CreatureForm.aurora: [
        '950f31e6',
        '9de71136',
        '591af38c',
        'fb7705f0',
        'df0e058c',
      ],
      CreatureForm.scrapwing: [
        '406f583a',
        '96f0c662',
        '763d5d5c',
        '1535c71c',
        '562dade4',
      ],
    };
    expect(fingerprints.keys, CreatureForm.values);
    for (final MapEntry(key: form, value: expected) in fingerprints.entries) {
      expect(
        [for (final look in _looks) fingerprint(form.draw(look))],
        expected,
        reason: form.name,
      );
    }
  });

  test('every sprite is 64×64', () {
    for (final form in CreatureForm.values) {
      final grid = form.draw(Expression.idle);
      expect(grid, hasLength(64));
      expect(grid, everyElement(hasLength(64)));
    }
  });

  test('a palette recolours the plumage but keeps the shape', () {
    final a = creature(palette: 'sage'), b = creature(palette: 'bulwark');
    List<bool> mask(Grid g) => [
      for (final row in g)
        for (final c in row) c != null,
    ];
    expect(mask(b), mask(a));
    expect(b, isNot(a));
  });
}
