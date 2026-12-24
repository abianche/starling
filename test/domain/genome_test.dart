import 'package:flutter_test/flutter_test.dart';
import 'package:starling/domain/genome.dart';
import 'package:starling/domain/seeded_random.dart';

void main() {
  test('a seed gives the same genome every time', () {
    // After the first public release, updating these gives existing seeds other
    // pets.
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

  test('the variants and their order don't change by accident', () {
    // A seed picks variants by position. After the first public release,
    // updating these gives existing seeds other pets.
    List<String> names(List<Enum> variants) => [
      for (final v in variants) v.name,
    ];
    expect(names(BodyGene.values), [
      'round',
      'pear',
      'barrel',
      'tall',
      'plump',
      'heart',
    ]);
    expect(names(EyesGene.values), [
      'round',
      'large',
      'beady',
      'tall',
      'wide',
      'amber',
      'sea',
      'ringed',
    ]);
    expect(names(WingsGene.values), [
      'folded',
      'long',
      'pointed',
      'barred',
      'tipped',
      'raised',
    ]);
    expect(names(TailGene.values), [
      'short',
      'fan',
      'forked',
      'long',
      'curled',
      'puff',
    ]);
    expect(names(MarkingsGene.values), [
      'speckles',
      'dapples',
      'stripes',
      'mask',
      'cap',
      'bib',
      'collar',
      'diamond',
    ]);
    expect(names(PaletteGene.values), [
      'plum',
      'lagoon',
      'moss',
      'chestnut',
      'frost',
      'blossom',
      'slate',
      'midnight',
      'ember',
      'sunflower',
      'cherry',
      'mint',
      'lavender',
      'peach',
      'cocoa',
      'sand',
      'coral',
      'teal',
      'olive',
      'berry',
      'sky',
      'snow',
      'charcoal',
      'lime',
    ]);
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

  test('genomes are compared by value, on every gene', () {
    Genome genome({
      BodyGene body = BodyGene.round,
      EyesGene eyes = EyesGene.round,
      WingsGene wings = WingsGene.folded,
      TailGene tail = TailGene.short,
      MarkingsGene markings = MarkingsGene.speckles,
      PaletteGene palette = PaletteGene.plum,
    }) => Genome(
      body: body,
      eyes: eyes,
      wings: wings,
      tail: tail,
      markings: markings,
      palette: palette,
    );

    expect(genome(), genome());
    expect(genome().hashCode, genome().hashCode);
    for (final other in [
      genome(body: BodyGene.pear),
      genome(eyes: EyesGene.large),
      genome(wings: WingsGene.long),
      genome(tail: TailGene.fan),
      genome(markings: MarkingsGene.dapples),
      genome(palette: PaletteGene.lagoon),
    ]) {
      expect(other, isNot(genome()));
    }
  });
}
