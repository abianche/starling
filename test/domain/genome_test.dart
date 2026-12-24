import 'package:flutter_test/flutter_test.dart';
import 'package:starling/domain/genome.dart';
import 'package:starling/domain/seeded_random.dart';

void main() {
  test('a seed gives the same genome for ever', () {
    // Never update these: a change here turns existing seeds into other pets.
    const genomes = {
      0: Genome(
        body: BodyGene.tall,
        eyes: EyesGene.wide,
        wings: WingsGene.raised,
        tail: TailGene.puff,
        markings: MarkingsGene.diamond,
        palette: PaletteGene.blossom,
      ),
      1: Genome(
        body: BodyGene.barrel,
        eyes: EyesGene.ringed,
        wings: WingsGene.tipped,
        tail: TailGene.fan,
        markings: MarkingsGene.dapples,
        palette: PaletteGene.lime,
      ),
      20261224: Genome(
        body: BodyGene.barrel,
        eyes: EyesGene.round,
        wings: WingsGene.tipped,
        tail: TailGene.short,
        markings: MarkingsGene.mask,
        palette: PaletteGene.sand,
      ),
      4294967295: Genome(
        body: BodyGene.plump,
        eyes: EyesGene.wide,
        wings: WingsGene.raised,
        tail: TailGene.fan,
        markings: MarkingsGene.speckles,
        palette: PaletteGene.frost,
      ),
    };
    for (final MapEntry(key: seed, value: genome) in genomes.entries) {
      expect(Genome.fromSeed(seed), genome, reason: 'seed $seed');
    }
  });

  test('each gene is picked from its own stream alone', () {
    for (var seed = 0; seed < 1000; seed++) {
      T pick<T>(int stream, List<T> variants) =>
          variants[SeededRandom(seed, stream: stream).nextInt(variants.length)];
      final genome = Genome.fromSeed(seed);
      expect(genome.body, pick(0, BodyGene.values));
      expect(genome.eyes, pick(1, EyesGene.values));
      expect(genome.wings, pick(2, WingsGene.values));
      expect(genome.tail, pick(3, TailGene.values));
      expect(genome.markings, pick(4, MarkingsGene.values));
      expect(genome.palette, pick(5, PaletteGene.values));
    }
  });

  test('10,000 seeds show every variant of every gene', () {
    final genomes = [for (var s = 0; s < 10000; s++) Genome.fromSeed(s)];
    expect({for (final g in genomes) g.body}, BodyGene.values.toSet());
    expect({for (final g in genomes) g.eyes}, EyesGene.values.toSet());
    expect({for (final g in genomes) g.wings}, WingsGene.values.toSet());
    expect({for (final g in genomes) g.tail}, TailGene.values.toSet());
    expect({for (final g in genomes) g.markings}, MarkingsGene.values.toSet());
    expect({for (final g in genomes) g.palette}, PaletteGene.values.toSet());
  });

  test('a seed out of range is rejected', () {
    expect(() => Genome.fromSeed(-1), throwsRangeError);
    expect(() => Genome.fromSeed(4294967296), throwsRangeError);
  });

  test('genomes are compared by value', () {
    final genome = Genome.fromSeed(5);
    expect(genome, Genome.fromSeed(5));
    expect(genome.hashCode, Genome.fromSeed(5).hashCode);
    expect(genome, isNot(Genome.fromSeed(6)));
  });
}
