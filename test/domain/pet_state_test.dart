import 'package:flutter_test/flutter_test.dart';
import 'package:starling/domain/genome.dart';
import 'package:starling/domain/pet_state.dart';

PetState _petWithAll(int value) => PetState(
  genome: Genome.fromSeed(1),
  seed: 1,
  name: 'Pip',
  fullness: value,
  energy: value,
  mood: value,
  hygiene: value,
  agility: value,
  smarts: value,
  strength: value,
  bond: value,
  stage: LifeStage.juvenile,
  egg: null,
  hatchedAt: DateTime.utc(2026, 12, 1),
  rest: Rest.awake,
  sick: false,
);

final _laid = DateTime.utc(2026, 12, 19, 7);

List<int> _values(PetState pet) => [
  pet.fullness,
  pet.energy,
  pet.mood,
  pet.hygiene,
  pet.agility,
  pet.smarts,
  pet.strength,
  pet.bond,
];

void main() {
  group('clamping', () {
    test('values above 100 are clamped to 100', () {
      expect(_values(_petWithAll(250)), everyElement(100));
    });

    test('values below 0 are clamped to 0', () {
      expect(_values(_petWithAll(-7)), everyElement(0));
    });

    test('values inside the range are kept', () {
      expect(_values(_petWithAll(42)), everyElement(42));
      expect(_values(_petWithAll(0)), everyElement(0));
      expect(_values(_petWithAll(100)), everyElement(100));
    });

    test('copyWith clamps the new values', () {
      final pet = _petWithAll(50).copyWith(
        fullness: 140,
        energy: -1,
        mood: 101,
        hygiene: -30,
        agility: 999,
        smarts: -999,
        strength: 100,
        bond: 0,
      );

      expect(_values(pet), [100, 0, 100, 0, 100, 0, 100, 0]);
    });
  });

  group('new egg', () {
    final egg = PetState.newEgg(_laid, seed: 1);

    test('has needs at 100', () {
      expect([
        egg.fullness,
        egg.energy,
        egg.mood,
        egg.hygiene,
      ], everyElement(100));
    });

    test('has growth stats at 0', () {
      expect([egg.agility, egg.smarts, egg.strength, egg.bond], [0, 0, 0, 0]);
    });

    test('has its seed and the genome it gives', () {
      expect(egg.seed, 1);
      expect(egg.genome, Genome.fromSeed(1));
      expect(
        PetState.newEgg(_laid, seed: 2).genome,
        isNot(egg.genome),
      );
      expect(PetState.newEgg(_laid, seed: 2), isNot(egg));
    });

    test('is an unnamed, unhatched egg, awake and well', () {
      expect(egg.name, isNull);
      expect(egg.stage, LifeStage.egg);
      expect(egg.egg, EggProgress(laidAt: _laid));
      expect(egg.hatchedAt, isNull);
      expect(egg.needsName, isFalse);
      expect(egg.asleep, isFalse);
      expect(egg.sick, isFalse);
    });
  });

  group('copyWith', () {
    test('replaces only the given fields', () {
      final hatched = DateTime.utc(2026, 12, 19, 8);
      final pet = PetState.newEgg(_laid, seed: 1).copyWith(
        name: 'Pip',
        stage: LifeStage.hatchling,
        hatchedAt: hatched,
        sick: true,
      );

      expect(
        pet,
        PetState(
          genome: Genome.fromSeed(1),
          seed: 1,
          name: 'Pip',
          fullness: 100,
          energy: 100,
          mood: 100,
          hygiene: 100,
          agility: 0,
          smarts: 0,
          strength: 0,
          bond: 0,
          stage: LifeStage.hatchling,
          egg: null,
          hatchedAt: hatched,
          rest: Rest.awake,
          sick: true,
          coins: 30,
        ),
      );
    });

    test('leaves the original unchanged', () {
      final egg = PetState.newEgg(_laid, seed: 1);
      egg.copyWith(fullness: 10, rest: Rest.night);

      expect(egg, PetState.newEgg(_laid, seed: 1));
    });

    test('keeps decay progress unless replaced, and compares it', () {
      const progress = DecayProgress(fullness: 3, mood: 7);
      final pet = PetState.newEgg(_laid, seed: 1).copyWith(decay: progress);

      expect(pet.decay, progress);
      expect(pet.copyWith(mood: 50).decay, progress);
      expect(pet, isNot(PetState.newEgg(_laid, seed: 1)));
    });
  });

  test('life stages are in growth order', () {
    expect(LifeStage.values, [
      LifeStage.egg,
      LifeStage.hatchling,
      LifeStage.fledgling,
      LifeStage.juvenile,
      LifeStage.adult,
      LifeStage.elder,
    ]);
  });
}
