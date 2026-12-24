import 'seeded_random.dart';

// The variants of each gene. A seed picks them by position, so adding,
// removing or reordering any gives existing seeds other pets. That's fine until
// the first public release.

/// The outline of the body, on top of the adult form's own proportions.
enum BodyGene { round, pear, barrel, tall, plump, heart }

enum EyesGene { round, large, beady, tall, wide, amber, sea, ringed }

enum WingsGene { folded, long, pointed, barred, tipped, raised }

enum TailGene { short, fan, forked, long, curled, puff }

enum MarkingsGene {
  speckles,
  dapples,
  stripes,
  mask,
  cap,
  bib,
  collar,
  diamond,
}

/// The colours of the plumage, and of the egg.
enum PaletteGene {
  plum,
  lagoon,
  moss,
  chestnut,
  frost,
  blossom,
  slate,
  midnight,
  ember,
  sunflower,
  cherry,
  mint,
  lavender,
  peach,
  cocoa,
  sand,
  coral,
  teal,
  olive,
  berry,
  sky,
  snow,
  charcoal,
  lime,
}

/// What a pet looks like: one variant of each gene, fixed for life.
///
/// Genes are cosmetic. No need, stat or evolution rule reads them.
class Genome {
  const Genome({
    required this.body,
    required this.eyes,
    required this.wings,
    required this.tail,
    required this.markings,
    required this.palette,
  });

  /// The genome of [seed], a whole number from 0 to [SeededRandom.maxSeed].
  /// Every variant of a gene is equally likely.
  ///
  /// Each gene has its own random stream, so a change to how one is picked
  /// leaves the others as they are. A stream number is never reused.
  factory Genome.fromSeed(int seed) {
    T pick<T>(int stream, List<T> variants) =>
        variants[SeededRandom(seed, stream: stream).nextInt(variants.length)];
    return Genome(
      body: pick(0, BodyGene.values),
      eyes: pick(1, EyesGene.values),
      wings: pick(2, WingsGene.values),
      tail: pick(3, TailGene.values),
      markings: pick(4, MarkingsGene.values),
      palette: pick(5, PaletteGene.values),
    );
  }

  final BodyGene body;
  final EyesGene eyes;
  final WingsGene wings;
  final TailGene tail;
  final MarkingsGene markings;
  final PaletteGene palette;

  Genome copyWith({
    BodyGene? body,
    EyesGene? eyes,
    WingsGene? wings,
    TailGene? tail,
    MarkingsGene? markings,
    PaletteGene? palette,
  }) => Genome(
    body: body ?? this.body,
    eyes: eyes ?? this.eyes,
    wings: wings ?? this.wings,
    tail: tail ?? this.tail,
    markings: markings ?? this.markings,
    palette: palette ?? this.palette,
  );

  @override
  bool operator ==(Object other) =>
      other is Genome &&
      other.body == body &&
      other.eyes == eyes &&
      other.wings == wings &&
      other.tail == tail &&
      other.markings == markings &&
      other.palette == palette;

  @override
  int get hashCode => Object.hash(body, eyes, wings, tail, markings, palette);

  @override
  String toString() =>
      'Genome(${body.name}, ${eyes.name}, ${wings.name}, ${tail.name}, '
      '${markings.name}, ${palette.name})';
}
