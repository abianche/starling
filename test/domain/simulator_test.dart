import 'package:flutter_test/flutter_test.dart';
import 'package:starling/domain/genome.dart';
import 'package:starling/domain/pet_state.dart';
import 'package:starling/domain/simulator.dart';

final _start = DateTime.utc(2026, 12, 19, 10);

PetState _pet({
  int fullness = statMax,
  int energy = statMax,
  int mood = statMax,
  int hygiene = statMax,
}) => PetState(
  genome: Genome.fromSeed(1),
  seed: 1,
  name: 'Pip',
  fullness: fullness,
  energy: energy,
  mood: mood,
  hygiene: hygiene,
  agility: 0,
  smarts: 0,
  strength: 0,
  bond: 0,
  stage: LifeStage.juvenile,
  egg: null,
  hatchedAt: DateTime.utc(2026, 12, 13),
  rest: Rest.awake,
  sick: false,
);

PetState _advance(PetState pet, Duration from, Duration to) =>
    Simulator.advance(pet, _start.add(from), _start.add(to));

void main() {
  test('60 awake minutes from full lower each need at its own rate', () {
    final pet = _advance(_pet(), Duration.zero, const Duration(minutes: 60));

    expect(pet.fullness, 95);
    expect(pet.energy, 96);
    expect(pet.mood, 94);
    expect(pet.hygiene, 97);
  });

  test('a need drops only once its full interval has passed', () {
    final pet = _pet();

    expect(
      _advance(pet, Duration.zero, const Duration(minutes: 11)).fullness,
      100,
    );
    expect(
      _advance(pet, Duration.zero, const Duration(minutes: 12)).fullness,
      99,
    );
  });

  test('advancing 6 minutes twice equals advancing 12 minutes once', () {
    const six = Duration(minutes: 6);
    const twelve = Duration(minutes: 12);
    final split = _advance(_advance(_pet(), Duration.zero, six), six, twelve);

    expect(split, _advance(_pet(), Duration.zero, twelve));
    expect(split.fullness, 99);
  });

  test('many short advances equal one long advance', () {
    var split = _pet();
    for (var minute = 0; minute < 300; minute += 7) {
      split = _advance(
        split,
        Duration(minutes: minute),
        Duration(minutes: minute + 7),
      );
    }

    expect(
      split,
      _advance(_pet(), Duration.zero, const Duration(minutes: 301)),
    );
  });

  test('seconds carry over between advances', () {
    var pet = _pet();
    for (var seconds = 0; seconds < 12 * 60; seconds += 30) {
      pet = _advance(
        pet,
        Duration(seconds: seconds),
        Duration(seconds: seconds + 30),
      );
    }

    expect(pet.fullness, 99);
  });

  test('time running backwards changes nothing', () {
    final pet = _pet();

    expect(_advance(pet, const Duration(hours: 1), Duration.zero), pet);
  });

  group('mood', () {
    test('drops twice as fast with Fullness at 20', () {
      final pet = _advance(
        _pet(fullness: 20),
        Duration.zero,
        const Duration(minutes: 60),
      );

      expect(pet.mood, 88);
    });

    test('drops twice as fast with Energy or Hygiene below 25', () {
      const hour = Duration(minutes: 60);

      expect(_advance(_pet(energy: 24), Duration.zero, hour).mood, 88);
      expect(_advance(_pet(hygiene: 24), Duration.zero, hour).mood, 88);
    });

    test('drops at the normal rate while other needs stay at 25 or above', () {
      final pet = _advance(
        _pet(fullness: 30, energy: 30, hygiene: 30),
        Duration.zero,
        const Duration(minutes: 60),
      );

      expect(pet.mood, 94);
    });

    test('a low Mood alone does not speed itself up', () {
      final pet = _advance(
        _pet(mood: 10),
        Duration.zero,
        const Duration(minutes: 60),
      );

      expect(pet.mood, 4);
    });
  });

  test('needs never go below 0', () {
    final pet = _advance(
      _pet(fullness: 1, energy: 1, mood: 1, hygiene: 1),
      Duration.zero,
      const Duration(hours: 11),
    );

    expect([pet.fullness, pet.energy, pet.mood, pet.hygiene], everyElement(0));
  });

  test('growth stats, stage and name are untouched', () {
    final before = _pet();
    final after = _advance(before, Duration.zero, const Duration(hours: 5));

    expect(after.name, before.name);
    expect(after.stage, before.stage);
    expect(after.agility, before.agility);
    expect(after.bond, before.bond);
  });
}
