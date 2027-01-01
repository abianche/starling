import 'package:flutter_test/flutter_test.dart';
import 'package:starling/art/creature.dart';
import 'package:starling/art/pixels.dart';
import 'package:starling/domain/genome.dart';
import 'package:starling/domain/pet_state.dart';

import 'fingerprint.dart';
import 'genomes.dart';

const _looks = [
  Expression.idle,
  Expression.happy,
  Expression.sad,
  Expression.asleep,
  Expression.sick,
];

String _drawn(
  Genome genome, [
  CreatureForm form = CreatureForm.sage,
  Expression expression = Expression.idle,
]) => fingerprint(creature(genome: genome, form: form, expression: expression));

/// Whether any colour but the outline touches the sprite's edge, which means
/// part of the creature was cut off.
bool _cutOff(Grid grid) {
  bool cut(String? colour) => colour != null && colour != ink;
  return grid.first.any(cut) ||
      grid.last.any(cut) ||
      grid.any((row) => cut(row.first) || cut(row.last));
}

/// The typical contrast between the closed eyes' [line] in [grid] and the
/// pixels right above and below it.
double _eyeContrast(Grid grid, String line) {
  final contrasts = <double>[];
  // Around the left eye, clear of the beak and cheeks.
  for (var x = 20; x <= 27; x++) {
    for (var y = 26; y <= 33; y++) {
      if (grid[y][x] != line) continue;
      for (final around in [grid[y - 1][x], grid[y + 1][x]]) {
        if (around != line) contrasts.add(contrast(line, around!));
      }
    }
  }
  expect(contrasts, isNotEmpty);
  contrasts.sort();
  return contrasts[contrasts.length ~/ 2];
}

/// The row across the middle of [form]'s eyes.
int _eyeRow(CreatureForm form) => switch (form) {
  CreatureForm.hatchling => 41,
  CreatureForm.fledgling => 36,
  CreatureForm.swift ||
  CreatureForm.clever ||
  CreatureForm.sturdy ||
  CreatureForm.gentle => 32,
  _ => 29,
};

void main() {
  test('each variant of each gene changes the drawing, in every look', () {
    final variants = <String, List<Genome>>{
      'body': [
        for (final v in BodyGene.values) plainGenome.copyWith(body: v),
      ],
      'wings': [
        for (final v in WingsGene.values) plainGenome.copyWith(wings: v),
      ],
      'tail': [
        for (final v in TailGene.values) plainGenome.copyWith(tail: v),
      ],
      'markings': [
        for (final v in MarkingsGene.values) plainGenome.copyWith(markings: v),
      ],
      'palette': [
        for (final v in PaletteGene.values) plainGenome.copyWith(palette: v),
      ],
    };
    for (final MapEntry(key: gene, value: genomes) in variants.entries) {
      for (final form in CreatureForm.values) {
        for (final look in _looks) {
          expect(
            {for (final genome in genomes) _drawn(genome, form, look)},
            hasLength(genomes.length),
            reason: '$gene on ${form.name}, ${look.name}',
          );
        }
      }
    }
    // Closed eyes hide the iris, so eyes only have to differ when open.
    for (final look in [Expression.idle, Expression.sad, Expression.sick]) {
      expect(
        {
          for (final v in EyesGene.values)
            _drawn(plainGenome.copyWith(eyes: v), CreatureForm.sage, look),
        },
        hasLength(EyesGene.values.length),
        reason: 'eyes, ${look.name}',
      );
    }
  });

  test('every form is a different sprite on any genome', () {
    for (var seed = 0; seed < 200; seed++) {
      final genome = Genome.fromSeed(seed);
      expect(
        {for (final form in CreatureForm.values) _drawn(genome, form)},
        hasLength(CreatureForm.values.length),
        reason: 'seed $seed',
      );
    }
  });

  test('every look is a different sprite', () {
    for (var seed = 0; seed < 200; seed++) {
      expect(
        {
          for (final look in _looks)
            _drawn(Genome.fromSeed(seed), CreatureForm.sage, look),
        },
        hasLength(_looks.length),
        reason: 'seed $seed',
      );
    }
  });

  test('nothing is cut off at the sprite\'s edge', () {
    for (var seed = 0; seed < 1000; seed++) {
      final genome = Genome.fromSeed(seed);
      final form = CreatureForm.values[seed % CreatureForm.values.length];
      final look = _looks[seed % _looks.length];
      final grid = creature(genome: genome, form: form, expression: look);
      expect((grid.length, grid[0].length), (64, 64));
      expect(_cutOff(grid), isFalse, reason: 'seed $seed, ${form.name}');
    }
    // The shapes that reach furthest, on every form.
    for (final body in BodyGene.values) {
      for (final wings in WingsGene.values) {
        for (final tail in TailGene.values) {
          for (final form in CreatureForm.values) {
            final genome = plainGenome.copyWith(
              body: body,
              wings: wings,
              tail: tail,
            );
            expect(
              _cutOff(creature(genome: genome, form: form)),
              isFalse,
              reason: '$genome, ${form.name}',
            );
          }
        }
      }
    }
  });

  test('closed eyes stand out from what is drawn around them', () {
    for (final palette in PaletteGene.values) {
      for (final eyes in EyesGene.values) {
        for (final markings in MarkingsGene.values) {
          final genome = plainGenome.copyWith(
            palette: palette,
            eyes: eyes,
            markings: markings,
          );
          for (final look in [Expression.happy, Expression.asleep]) {
            expect(
              _eyeContrast(
                creature(
                  genome: genome,
                  form: CreatureForm.sage,
                  expression: look,
                ),
                eyeLine(genome),
              ),
              greaterThanOrEqualTo(3),
              reason: '$genome, ${look.name}',
            );
          }
        }
      }
    }
  });

  test('sad brows stand out from what they cover', () {
    for (final palette in PaletteGene.values) {
      for (final eyes in EyesGene.values) {
        for (final markings in MarkingsGene.values) {
          for (final form in CreatureForm.values) {
            final genome = plainGenome.copyWith(
              palette: palette,
              eyes: eyes,
              markings: markings,
            );
            Grid draw(Expression look) =>
                creature(genome: genome, form: form, expression: look);
            final idle = draw(Expression.idle);
            final asleep = draw(Expression.asleep);
            final sad = draw(Expression.sad);
            // Outside the open eyes, which are where closing them changes
            // something, only the brows set a sad creature apart up here.
            var clear = 0;
            for (var y = 12; y < _eyeRow(form); y++) {
              for (var x = 0; x < 64; x++) {
                final (under, over) = (idle[y][x], sad[y][x]);
                if (under == over || under != asleep[y][x]) continue;
                // A dark brow at the edge of the head joins the outline.
                if (under == null || over == null) continue;
                if (contrast(under, over) >= 3) clear++;
              }
            }
            // Of 28 brow pixels, or 20 on a Hatchling's smaller face: markings a
            // brow crosses can hide some, more easily on a young face.
            expect(
              clear,
              greaterThanOrEqualTo(_eyeRow(form) > 29 ? 10 : 12),
              reason: '$genome, ${form.name}',
            );
          }
        }
      }
    }
  });

  test('open eyes stand out from what is drawn around them', () {
    const white = '#FFFFFF';
    const inside = {white, '#121019', '#3A2D5C', '#E08A1E', '#1FA39A'};
    for (final palette in PaletteGene.values) {
      for (final eyes in EyesGene.values) {
        for (final markings in MarkingsGene.values) {
          final genome = plainGenome.copyWith(
            palette: palette,
            eyes: eyes,
            markings: markings,
          );
          final grid = creature(genome: genome, form: CreatureForm.sage);
          // From the middle of the left eye outwards, on the rows across it.
          const middle = 24;
          final edges = <double>[];
          for (var y = 27; y <= 31; y++) {
            var x = middle;
            while (inside.contains(grid[y][x])) {
              x--;
            }
            // Further out, the eye would have run into something white.
            expect(middle - x, lessThanOrEqualTo(6), reason: '$genome');
            edges.add(contrast(white, grid[y][x]!));
          }
          edges.sort();
          expect(
            edges[edges.length ~/ 2],
            greaterThanOrEqualTo(3),
            reason: '$genome',
          );
        }
      }
    }
  });

  test('the same creature keeps its exact pixels in every look', () {
    // A different genome for each form, by its position here.
    const fingerprints = {
      CreatureForm.darter: [
        '2b1b9219',
        'f54b8511',
        '98e00efb',
        '1a7de342',
        '0e3ddc5b',
      ],
      CreatureForm.sage: [
        'b9b53abf',
        'a0945e7d',
        '17618b8d',
        '603b99d5',
        '66ef9171',
      ],
      CreatureForm.bulwark: [
        'c11bc25c',
        '338282a6',
        'df3649bc',
        'fa69e98e',
        'e0774796',
      ],
      CreatureForm.lumen: [
        '688a5740',
        'c6f9b0ba',
        '33aba4b5',
        '4c27817e',
        'bffce3c0',
      ],
      CreatureForm.aurora: [
        'dda798a9',
        '63a790f8',
        '25d543b3',
        'f6b67c8f',
        '21ebc1ef',
      ],
      CreatureForm.scrapwing: [
        'dff6a638',
        '9b1e5fc8',
        '5d49dcda',
        '30917fca',
        'efb62cbf',
      ],
      CreatureForm.muddle: [
        'a61213d0',
        'cb3a8f5e',
        '307c1066',
        'baa23e4e',
        '19a0bde2',
      ],
      CreatureForm.brute: [
        '466d67ac',
        'f48a61c6',
        'ed2a643a',
        '2572535e',
        'd66f0820',
      ],
      CreatureForm.mope: [
        'ad769ddb',
        '496ad01b',
        '6b9aa677',
        '718e4133',
        '8fb9a04b',
      ],
      CreatureForm.hatchling: [
        'f9e4d3ac',
        '2a5918f0',
        '0b5d66ec',
        '829fde05',
        '5d554672',
      ],
      CreatureForm.fledgling: [
        '9e84bbb1',
        '2e63ac06',
        '2f24f65d',
        '43aacb55',
        '519e5acd',
      ],
      CreatureForm.swift: [
        '5d2a2b5d',
        'f3c3b749',
        'a07c989f',
        '2a42b981',
        '970081dd',
      ],
      CreatureForm.clever: [
        'ac73c47f',
        '728cf71c',
        '0a1d8a24',
        '98ec0ef7',
        '294990c8',
      ],
      CreatureForm.sturdy: [
        'b556b31b',
        '4cd14d11',
        '4d6938fb',
        'ce86c341',
        '60b03753',
      ],
      CreatureForm.gentle: [
        '52111c5e',
        'e997bff3',
        'b1625edd',
        '0eee9574',
        '66fe82c8',
      ],
    };
    expect(
      {
        for (final (seed, form) in fingerprints.keys.indexed)
          form: [
            for (final look in _looks)
              _drawn(Genome.fromSeed(seed), form, look),
          ],
      },
      fingerprints,
    );
    expect(fingerprints.keys.toSet(), CreatureForm.values.toSet());
  });

  test('an Elder is drawn as its own form grown old, in every look', () {
    final forms = CreatureForm.values.where((form) => form.isAdult);
    expect(forms, hasLength(AdultForm.values.length));
    for (var seed = 0; seed < 20; seed++) {
      final genome = Genome.fromSeed(seed);
      for (final look in _looks) {
        final drawn = {
          for (final form in forms) ...[
            _drawn(genome, form, look),
            fingerprint(
              creature(
                genome: genome,
                form: form,
                expression: look,
                elder: true,
              ),
            ),
          ],
        };
        expect(
          drawn,
          hasLength(2 * forms.length),
          reason: 'seed $seed, ${look.name}',
        );
      }
    }
  });

  test('an Elder keeps its exact pixels', () {
    expect(
      fingerprint(
        creature(
          genome: Genome.fromSeed(1),
          form: CreatureForm.sage,
          elder: true,
        ),
      ),
      '256de9a5',
    );
  });

  test("an Elder's closed eyes stand out from its faded plumage", () {
    for (final palette in PaletteGene.values) {
      for (final markings in MarkingsGene.values) {
        final genome = plainGenome.copyWith(
          palette: palette,
          markings: markings,
        );
        final line = eyeLine(genome, elder: true);
        for (final colour in eyeSurface(genome, elder: true)) {
          expect(
            contrast(line, colour),
            greaterThanOrEqualTo(3),
            reason: '${palette.name}, ${markings.name}',
          );
        }
      }
    }
  });
}
