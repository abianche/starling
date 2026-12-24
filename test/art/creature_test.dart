import 'package:flutter_test/flutter_test.dart';
import 'package:starling/art/creature.dart';
import 'package:starling/art/pixels.dart';
import 'package:starling/domain/genome.dart';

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

  test('closed eyes stand out from the plumage around them', () {
    for (final palette in PaletteGene.values) {
      for (final eyes in EyesGene.values) {
        for (final markings in MarkingsGene.values) {
          final genome = plainGenome.copyWith(
            palette: palette,
            eyes: eyes,
            markings: markings,
          );
          for (final colour in eyeSurface(genome)) {
            expect(
              contrast(eyeLine(genome), colour),
              greaterThanOrEqualTo(3),
              reason: '$genome',
            );
          }
        }
      }
    }
  });

  test('the same creature keeps its exact pixels', () {
    expect(
      [
        for (final form in CreatureForm.values)
          _drawn(Genome.fromSeed(form.index), form),
      ],
      [
        '2b1b9219',
        'b9b53abf',
        'c11bc25c',
        '688a5740',
        '286a4133',
        'dff6a638',
        'a61213d0',
        '466d67ac',
        'ad769ddb',
      ],
    );
  });
}
