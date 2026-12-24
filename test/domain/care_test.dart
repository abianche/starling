import 'package:flutter_test/flutter_test.dart';
import 'package:starling/domain/care.dart';
import 'package:starling/domain/genome.dart';
import 'package:starling/domain/pet_state.dart';
import 'package:starling/domain/simulator.dart';

final _now = DateTime(2026, 12, 19, 10);

PetState _pet({
  int fullness = 50,
  int mood = 50,
  int hygiene = 50,
  Rest rest = Rest.awake,
}) => PetState(
  genome: Genome.fromSeed(1),
  seed: 1,
  name: 'Pip',
  fullness: fullness,
  energy: 50,
  mood: mood,
  hygiene: hygiene,
  agility: 10,
  smarts: 20,
  strength: 30,
  bond: 40,
  stage: LifeStage.juvenile,
  egg: null,
  hatchedAt: DateTime.utc(2026, 12, 13),
  rest: rest,
  sick: false,
);

PetState _done(CareResult result) => switch (result) {
  CareDone(:final pet) => pet,
  CareRejected(:final reason) => fail('rejected: $reason'),
};

void main() {
  group('each action changes exactly its stats', () {
    final start = _pet();

    test('meal: +40 Fullness, -5 Hygiene', () {
      expect(
        _done(Care.apply(start, CareAction.meal, _now)),
        start.copyWith(fullness: 90, hygiene: 45),
      );
    });

    test('snack: +15 Fullness, +3 Mood', () {
      expect(
        _done(Care.apply(start, CareAction.snack, _now)),
        start.copyWith(fullness: 65, mood: 53),
      );
    });

    test('bath: Hygiene to 100', () {
      expect(
        _done(Care.apply(start, CareAction.bath, _now)),
        start.copyWith(hygiene: 100),
      );
    });

    test('cuddle: +5 Mood, +1 Bond', () {
      expect(
        _done(Care.apply(start, CareAction.cuddle, _now)),
        start.copyWith(
          mood: 55,
          bond: 41,
          bondProgress: BondProgress(
            cuddleDay: DateTime.utc(2026, 12, 19),
            cuddleBond: 1,
          ),
        ),
      );
    });
  });

  group('clamping', () {
    test('a meal at Fullness 80 gives 100', () {
      expect(
        _done(Care.apply(_pet(fullness: 80), CareAction.meal, _now)).fullness,
        100,
      );
    });

    test('a snack at Mood 99 gives 100', () {
      expect(
        _done(Care.apply(_pet(mood: 99), CareAction.snack, _now)).mood,
        100,
      );
    });

    test('a cuddle at Mood 98 gives 100', () {
      expect(
        _done(Care.apply(_pet(mood: 98), CareAction.cuddle, _now)).mood,
        100,
      );
    });

    test('a meal at Hygiene 3 gives 0', () {
      expect(
        _done(Care.apply(_pet(hygiene: 3), CareAction.meal, _now)).hygiene,
        0,
      );
    });
  });

  group('sleep', () {
    test('feeding at 23:00 is rejected', () {
      final pet = Simulator.advance(
        _pet(),
        DateTime(2026, 12, 19, 21),
        DateTime(2026, 12, 19, 23),
      );
      expect(pet.rest, Rest.night);

      for (final action in [CareAction.meal, CareAction.snack]) {
        expect(
          Care.apply(pet, action, _now),
          isA<CareRejected>().having(
            (r) => r.reason,
            'reason',
            CareRejection.asleep,
          ),
        );
      }
    });

    test('bath and cuddle are rejected at night', () {
      final pet = _pet(rest: Rest.night);

      for (final action in [CareAction.bath, CareAction.cuddle]) {
        expect(Care.apply(pet, action, _now), isA<CareRejected>());
      }
    });

    test('a napping pet refuses every action but medicine', () {
      final pet = _pet(rest: Rest.napping);

      for (final action in CareAction.values.where(
        (action) => action != CareAction.medicine,
      )) {
        expect(
          Care.apply(pet, action, _now),
          isA<CareRejected>().having(
            (r) => r.reason,
            'reason',
            CareRejection.asleep,
          ),
        );
      }
    });
  });
}
