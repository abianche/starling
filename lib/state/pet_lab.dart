import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../art/creature.dart';
import '../domain/genome.dart';
import '../domain/seeded_random.dart';
import 'egg_seed.dart';

/// The pet lab, kept only while it's open. It never touches the player's pet.
final petLabProvider = NotifierProvider.autoDispose<PetLab, PetLabState>(
  PetLab.new,
);

/// One gene of a [Genome], to go through its variants by position.
enum Gene {
  body(BodyGene.values),
  eyes(EyesGene.values),
  wings(WingsGene.values),
  tail(TailGene.values),
  markings(MarkingsGene.values),
  palette(PaletteGene.values);

  const Gene(this.variants);

  final List<Enum> variants;

  /// The position of [genome]'s variant in [variants].
  int positionIn(Genome genome) => switch (this) {
    body => genome.body,
    eyes => genome.eyes,
    wings => genome.wings,
    tail => genome.tail,
    markings => genome.markings,
    palette => genome.palette,
  }.index;

  /// [genome] with the variant at [position] of this gene.
  Genome put(Genome genome, int position) => switch (this) {
    body => genome.copyWith(body: BodyGene.values[position]),
    eyes => genome.copyWith(eyes: EyesGene.values[position]),
    wings => genome.copyWith(wings: WingsGene.values[position]),
    tail => genome.copyWith(tail: TailGene.values[position]),
    markings => genome.copyWith(markings: MarkingsGene.values[position]),
    palette => genome.copyWith(palette: PaletteGene.values[position]),
  };
}

/// What the pet lab shows.
@immutable
class PetLabState {
  PetLabState._({
    required List<int> seeds,
    required this.position,
    required this.genome,
    required this.form,
    required this.expression,
    required this.oldAge,
  }) : seeds = List.unmodifiable(seeds);

  /// The seeds seen since the lab was opened, in order.
  final List<int> seeds;

  /// Where [seed] is in [seeds].
  final int position;

  /// The genome shown: the one [seed] gives, unless genes were changed by hand.
  final Genome genome;

  /// The form shown, or null for the egg.
  final CreatureForm? form;

  /// The creature's look. The egg has none, but keeps it for the next form.
  final Expression expression;

  /// Whether adult forms are shown grown old. Others keep it for the next form.
  final bool oldAge;

  /// Whether the pet shown is an Elder.
  bool get elder => oldAge && (form?.isAdult ?? false);

  int get seed => seeds[position];

  bool get matchesSeed => genome == Genome.fromSeed(seed);

  bool get canGoBack => position > 0;

  bool get canGoForward => position < seeds.length - 1;

  PetLabState _with({
    Genome? genome,
    required CreatureForm? form,
    Expression? expression,
    bool? oldAge,
  }) => PetLabState._(
    seeds: seeds,
    position: position,
    genome: genome ?? this.genome,
    form: form,
    expression: expression ?? this.expression,
    oldAge: oldAge ?? this.oldAge,
  );

  /// Shows the pet of the seed at [position] of [seeds].
  PetLabState _at(List<int> seeds, int position) => PetLabState._(
    seeds: seeds,
    position: position,
    genome: Genome.fromSeed(seeds[position]),
    form: form,
    expression: expression,
    oldAge: oldAge,
  );
}

/// Makes pets from seeds and changes their genes, to look at only.
class PetLab extends Notifier<PetLabState> {
  @override
  PetLabState build() {
    final seed = ref.read(eggSeedProvider)();
    return PetLabState._(
      seeds: [seed],
      position: 0,
      genome: Genome.fromSeed(seed),
      form: CreatureForm.sage,
      expression: Expression.idle,
      oldAge: false,
    );
  }

  /// Shows the pet of the seed written in [text]. Returns false, changing
  /// nothing, when it isn't a whole number from 0 to [SeededRandom.maxSeed].
  bool enter(String text) {
    final digits = text.trim();
    // `int.tryParse` alone also takes signs and hexadecimal.
    final seed = RegExp(r'^[0-9]+$').hasMatch(digits)
        ? int.tryParse(digits)
        : null;
    if (seed == null || seed > SeededRandom.maxSeed) return false;
    _show(seed);
    return true;
  }

  void random() => _show(ref.read(eggSeedProvider)());

  /// Goes to [seed], dropping the seeds ahead. The current seed again only
  /// undoes the changes to its genes.
  void _show(int seed) {
    if (seed == state.seed) {
      state = state._at(state.seeds, state.position);
      return;
    }
    final seeds = [...state.seeds.take(state.position + 1), seed];
    state = state._at(seeds, seeds.length - 1);
  }

  void back() {
    if (state.canGoBack) state = state._at(state.seeds, state.position - 1);
  }

  void forward() {
    if (state.canGoForward) state = state._at(state.seeds, state.position + 1);
  }

  /// Moves [gene] by [step] variants, going round at the ends.
  void changeGene(Gene gene, int step) {
    final position =
        (gene.positionIn(state.genome) + step) % gene.variants.length;
    state = state._with(
      genome: gene.put(state.genome, position),
      form: state.form,
    );
  }

  /// Shows the pet as [form], or the egg for null.
  void showForm(CreatureForm? form) => state = state._with(form: form);

  /// Shows adult forms as Elders, or as Adults again.
  void toggleOldAge() =>
      state = state._with(form: state.form, oldAge: !state.oldAge);

  void showExpression(Expression expression) =>
      state = state._with(form: state.form, expression: expression);
}
