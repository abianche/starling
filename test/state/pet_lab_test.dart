import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:starling/art/creature.dart';
import 'package:starling/domain/genome.dart';
import 'package:starling/state/egg_seed.dart';
import 'package:starling/state/pet_lab.dart';

void main() {
  late ProviderContainer container;
  late PetLab lab;

  /// Opens the lab; its random seeds are 10, 20, 30, …
  setUp(() {
    var seed = 0;
    container = ProviderContainer.test(
      overrides: [eggSeedProvider.overrideWithValue(() => seed += 10)],
    );
    container.listen(petLabProvider, (_, _) {});
    lab = container.read(petLabProvider.notifier);
  });

  PetLabState shown() => container.read(petLabProvider);

  void expectSeed(int seed) {
    expect(shown().seed, seed);
    expect(shown().genome, Genome.fromSeed(seed));
    expect(shown().matchesSeed, isTrue);
  }

  test('opens on a random seed with nowhere to go back or forward', () {
    expectSeed(10);
    expect(shown().canGoBack, isFalse);
    expect(shown().canGoForward, isFalse);
    lab
      ..back()
      ..forward();
    expectSeed(10);
  });

  test('entering a seed shows the genome it gives', () {
    for (final (text, seed) in [
      ('0', 0),
      (' 42 ', 42),
      ('4294967295', 4294967295),
    ]) {
      expect(lab.enter(text), isTrue, reason: text);
      expectSeed(seed);
    }
  });

  test('an invalid seed changes nothing', () {
    lab.changeGene(Gene.eyes, 1);
    final before = shown();
    for (final text in [
      '',
      'abc',
      '-1',
      '+1',
      '0x10',
      '1.5',
      '4294967296',
      '99999999999999999999',
    ]) {
      expect(lab.enter(text), isFalse, reason: text);
      expect(shown(), same(before), reason: text);
    }
  });

  test('back and forward go through the seeds seen', () {
    lab
      ..random()
      ..enter('5');
    expectSeed(5);
    lab.back();
    expectSeed(20);
    lab.back();
    expectSeed(10);
    lab
      ..forward()
      ..forward();
    expectSeed(5);
    expect(shown().canGoForward, isFalse);
  });

  test('a new seed after going back drops the seeds ahead', () {
    lab
      ..random()
      ..back()
      ..enter('5');
    expect(shown().seeds, [10, 5]);
    expect(shown().canGoForward, isFalse);
  });

  test('entering the current seed again only undoes gene changes', () {
    lab
      ..random()
      ..back()
      ..changeGene(Gene.tail, 1)
      ..enter('10');
    expectSeed(10);
    expect(shown().seeds, [10, 20]);
  });

  for (final gene in Gene.values) {
    test('changing the ${gene.name} gene leaves the others, and it goes '
        'round', () {
      final before = shown().genome;
      final seen = <int>{};
      for (var i = 0; i < gene.variants.length; i++) {
        expect(shown().matchesSeed, i == 0);
        seen.add(gene.positionIn(shown().genome));
        for (final other in Gene.values.where((other) => other != gene)) {
          expect(other.positionIn(shown().genome), other.positionIn(before));
        }
        lab.changeGene(gene, 1);
      }
      expect(seen, hasLength(gene.variants.length));
      expectSeed(10);

      for (var i = 0; i < gene.variants.length; i++) {
        lab.changeGene(gene, -1);
      }
      expectSeed(10);
    });
  }

  test('the form and look stay when the pet changes', () {
    lab
      ..showForm(CreatureForm.mope)
      ..showExpression(Expression.sick)
      ..random()
      ..changeGene(Gene.body, 1)
      ..back();
    expect(shown().form, CreatureForm.mope);
    expect(shown().expression, Expression.sick);

    lab.showForm(null);
    expect(shown().form, isNull);
    lab.changeGene(Gene.body, 1);
    expect(shown().form, isNull);
  });
}
