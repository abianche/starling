import 'package:flutter_test/flutter_test.dart';
import 'package:starling/domain/care.dart';
import 'package:starling/domain/genome.dart';
import 'package:starling/domain/pet_state.dart';
import 'package:starling/domain/simulator.dart';
import 'package:starling/domain/sleep.dart';

PetState _pet({
  int fullness = 80,
  int energy = 80,
  int mood = 80,
  int hygiene = 80,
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
  bond: 10,
  stage: LifeStage.juvenile,
  egg: null,
  hatchedAt: DateTime(2026, 12, 13),
  rest: Rest.awake,
  sick: false,
);

DateTime _at(int hour, [int minute = 0, int day = 19]) =>
    DateTime(2026, 12, day, hour, minute);

PetState _care(PetState pet, CareAction action, DateTime now) =>
    switch (Care.apply(pet, action, now)) {
      CareDone(:final pet) => pet,
      CareRejected(:final reason) => fail('rejected: $reason'),
    };

/// A pet whose Fullness dropped from 30 to 29 at 10:12.
PetState _hungryAt1012() {
  final pet = Simulator.advance(_pet(fullness: 30), _at(10), _at(10, 12));
  expect(pet.fullness, 29);
  return pet;
}

void main() {
  group('cuddles', () {
    test('six cuddles in one day give +5 Bond', () {
      var pet = _pet();
      for (var i = 0; i < 6; i++) {
        pet = _care(pet, CareAction.cuddle, _at(9 + i));
      }

      expect(pet.bond, 15);
    });

    test('the next day cuddles count again', () {
      var pet = _pet();
      for (var i = 0; i < 6; i++) {
        pet = _care(pet, CareAction.cuddle, _at(18 + i));
      }
      expect(_care(pet, CareAction.cuddle, _at(23, 59)).bond, 15);

      expect(_care(pet, CareAction.cuddle, _at(0, 0, 20)).bond, 16);
    });

    test('a local day that goes back keeps the count', () {
      var pet = _pet();
      for (var i = 0; i < 5; i++) {
        pet = _care(pet, CareAction.cuddle, _at(0, i, 20));
      }

      pet = _care(pet, CareAction.cuddle, _at(20));
      expect(pet.bond, 15);
      expect(_care(pet, CareAction.cuddle, _at(9, 0, 20)).bond, 15);
      expect(_care(pet, CareAction.cuddle, _at(0, 0, 21)).bond, 16);
    });

    test('a capped cuddle still raises Mood', () {
      var pet = _pet(mood: 10);
      for (var i = 0; i < 6; i++) {
        pet = _care(pet, CareAction.cuddle, _at(9 + i));
      }

      expect(pet.mood, 40);
    });
  });

  group('answering a low need', () {
    test('feeding 20 minutes after Fullness dropped below 30 gives +2', () {
      final pet = _care(_hungryAt1012(), CareAction.meal, _at(10, 32));

      expect(pet.bond, 12);
    });

    test('feeding 40 minutes after gives nothing', () {
      final pet = _care(_hungryAt1012(), CareAction.meal, _at(10, 52));

      expect(pet.bond, 10);
    });

    test('feeding exactly 30 minutes after still gives +2', () {
      final pet = _care(_hungryAt1012(), CareAction.meal, _at(10, 42));

      expect(pet.bond, 12);
    });

    test('one drop pays once, even if the need stays low', () {
      final low = _pet(fullness: 10).copyWith(
        bondProgress: BondProgress(lowSince: {Need.fullness: _at(10)}),
      );

      final once = _care(low, CareAction.snack, _at(10, 5));
      expect(once.fullness, 25);
      final twice = _care(once, CareAction.snack, _at(10, 10));

      expect(once.bond, 12);
      expect(twice.bond, 12);
    });

    test('a snack answering low Fullness and Mood gives +2 each', () {
      final pet = Simulator.advance(
        _pet(fullness: 30, mood: 30),
        _at(10),
        _at(10, 12),
      );
      expect(pet.fullness, 29);
      expect(pet.mood, 29);

      expect(_care(pet, CareAction.snack, _at(10, 20)).bond, 14);
    });

    test('a cuddle answering low Mood gives +2 and +1', () {
      final pet = Simulator.advance(_pet(mood: 30), _at(10), _at(10, 10));
      expect(pet.mood, 29);

      expect(_care(pet, CareAction.cuddle, _at(10, 15)).bond, 13);
    });

    test('a meal that drops Hygiene below 30 starts its window', () {
      final fed = _care(_pet(hygiene: 32), CareAction.meal, _at(10));
      expect(fed.hygiene, 27);

      expect(_care(fed, CareAction.bath, _at(10, 25)).bond, 12);
      expect(_care(fed, CareAction.bath, _at(10, 35)).bond, 10);
    });

    test('a need already low with no recorded drop gives nothing', () {
      expect(_care(_pet(fullness: 10), CareAction.meal, _at(10)).bond, 10);
    });

    test('a refused action gives no Bond', () {
      final asleep = _hungryAt1012().copyWith(rest: Rest.napping);

      expect(
        Care.apply(asleep, CareAction.meal, _at(10, 20)),
        isA<CareRejected>(),
      );
    });
  });

  group('energy', () {
    PetState tiredAt1015() {
      final pet = Simulator.advance(_pet(energy: 30), _at(10), _at(10, 15));
      expect(pet.energy, 29);
      return pet;
    }

    test('a nap 20 minutes after Energy dropped below 30 gives +2', () {
      expect(Sleep.startNap(tiredAt1015(), _at(10, 35)).bond, 12);
    });

    test('a nap 40 minutes after gives nothing', () {
      expect(Sleep.startNap(tiredAt1015(), _at(10, 55)).bond, 10);
    });

    test('Energy rising back in sleep gives nothing and ends the window', () {
      final napping = tiredAt1015().copyWith(rest: Rest.napping);
      final rested = Simulator.advance(napping, _at(11), _at(11, 3));

      expect(rested.energy, 30);
      expect(rested.bond, 10);
      expect(rested.bondProgress.lowSince, isEmpty);
    });
  });

  group('tracking', () {
    test('the simulator marks the minute a need drops below 30', () {
      expect(_hungryAt1012().bondProgress.lowSince, {
        Need.fullness: _at(10, 12),
      });
    });

    test('split advances mark the same minute as one long one', () {
      final split = Simulator.advance(
        Simulator.advance(_pet(fullness: 30), _at(10), _at(10, 5)),
        _at(10, 5),
        _at(10, 20),
      );

      expect(
        split,
        Simulator.advance(_pet(fullness: 30), _at(10), _at(10, 20)),
      );
      expect(split.bondProgress.lowSince[Need.fullness], _at(10, 12));
    });

    test('a need raised back to 30 is unmarked', () {
      final fed = _care(_hungryAt1012(), CareAction.meal, _at(11));

      expect(fed.bondProgress.lowSince, isEmpty);
    });
  });
}
