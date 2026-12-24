import 'package:flutter_test/flutter_test.dart';
import 'package:starling/domain/care.dart';
import 'package:starling/domain/catch_up.dart';
import 'package:starling/domain/genome.dart';
import 'package:starling/domain/pet_state.dart';
import 'package:starling/domain/simulator.dart';
import 'package:starling/domain/sleep.dart';

PetState _pet({
  int fullness = 100,
  int energy = 50,
  int hygiene = 100,
  bool sick = false,
  int coins = 30,
}) => PetState(
  genome: Genome.fromSeed(1),
  seed: 1,
  name: 'Pip',
  fullness: fullness,
  energy: energy,
  mood: 100,
  hygiene: hygiene,
  agility: 10,
  smarts: 20,
  strength: 30,
  bond: 40,
  stage: LifeStage.juvenile,
  egg: null,
  hatchedAt: DateTime.utc(2026, 12, 13),
  rest: Rest.awake,
  sick: sick,
  coins: coins,
);

DateTime _at(int hour, [int minute = 0, int day = 19]) =>
    DateTime.utc(2026, 12, day, hour, minute);

PetState _done(CareResult result) => switch (result) {
  CareDone(:final pet) => pet,
  CareRejected(:final reason) => fail('rejected: $reason'),
};

/// A sick pet given medicine at 10:00.
PetState _medicated({int energy = 50}) => _done(
  Care.apply(_pet(energy: energy, sick: true), CareAction.medicine, _at(10)),
);

void main() {
  group('getting sick', () {
    test('Fullness at 0 for 2h59 is not sick; for 3h it is', () {
      final start = _pet(fullness: 0);

      expect(Simulator.advance(start, _at(8), _at(10, 59)).sick, isFalse);
      expect(Simulator.advance(start, _at(8), _at(11)).sick, isTrue);
    });

    test('Hygiene at 10 for 6 hours makes it sick', () {
      final start = _pet(hygiene: 10);

      expect(Simulator.advance(start, _at(8), _at(13, 59)).sick, isFalse);
      expect(Simulator.advance(start, _at(8), _at(14)).sick, isTrue);
    });

    test('a need back above 0 starts its count over', () {
      var pet = Simulator.advance(_pet(fullness: 0), _at(8), _at(10));
      pet = _done(Care.apply(pet, CareAction.snack, _at(10)));
      // The snack keeps Fullness above 0 for well over an hour.
      pet = Simulator.advance(pet, _at(10), _at(10, 1));
      pet = Simulator.advance(pet.copyWith(fullness: 0), _at(10, 1), _at(13));

      expect(pet.sick, isFalse);
      expect(Simulator.advance(pet, _at(13), _at(13, 1)).sick, isTrue);
    });

    test('each need counts on its own', () {
      // Fullness at 0 for 2 hours, then Energy at 0 for 2 hours.
      var pet = Simulator.advance(_pet(fullness: 0), _at(8), _at(10));
      pet = Simulator.advance(
        pet.copyWith(fullness: 100, energy: 0),
        _at(10),
        _at(12),
      );

      expect(pet.sick, isFalse);
    });

    test('sleep counts towards getting sick', () {
      final pet = Simulator.advance(_pet(fullness: 0), _at(21), _at(0, 0, 20));

      expect(pet.rest, Rest.night);
      expect(pet.sick, isTrue);
    });

    test('short advances add up like one long one', () {
      var split = _pet(fullness: 0);
      var from = _at(8);
      for (var minutes = 7; minutes <= 200; minutes += 7) {
        final to = _at(8).add(Duration(minutes: minutes));
        split = Simulator.advance(split, from, to);
        from = to;
      }

      expect(split, Simulator.advance(_pet(fullness: 0), _at(8), from));
    });

    test('a catch-up makes it sick at the right minute', () {
      final start = _pet(fullness: 0);

      expect(CatchUp.run(start, _at(8), _at(10, 59)).gotSick, isFalse);
      final summary = CatchUp.run(start, _at(8), _at(11));
      expect(summary.gotSick, isTrue);
      expect(summary.after, Simulator.advance(start, _at(8), _at(11)));
    });
  });

  group('while sick', () {
    test('growth stats stay as they are', () {
      final sick = _pet(sick: true);
      var pet = Simulator.advance(sick, _at(8), _at(9));
      for (var i = 0; i < 3; i++) {
        pet = _done(Care.apply(pet, CareAction.cuddle, _at(9)));
      }

      expect(pet.agility, sick.agility);
      expect(pet.smarts, sick.smarts);
      expect(pet.strength, sick.strength);
      expect(pet.bond, sick.bond);
    });

    test('answering a low need quickly gives no Bond', () {
      final low = Simulator.advance(
        _pet(fullness: 30, sick: true),
        _at(8),
        _at(8, 12),
      );
      expect(low.bondProgress.lowSince, contains(Need.fullness));

      final fed = _done(Care.apply(low, CareAction.meal, _at(8, 12)));

      expect(fed.bond, low.bond);
      expect(fed.bondProgress.lowSince, isNot(contains(Need.fullness)));
    });

    test('cuddles while sick leave the daily cap untouched', () {
      final pet = _done(
        Care.apply(_pet(sick: true), CareAction.cuddle, _at(9)),
      );

      expect(pet.bondProgress, const BondProgress());
    });

    test('staying neglected keeps it sick, never worse', () {
      final pet = Simulator.advance(
        _pet(fullness: 0, hygiene: 0, sick: true),
        _at(8),
        _at(8, 0, 21),
      );

      expect(pet.sick, isTrue);
      expect(pet.name, 'Pip');
    });
  });

  group('medicine', () {
    test('with 30 coins it costs 15', () {
      expect(_medicated().coins, 15);
    });

    test('with 10 coins it is free', () {
      final pet = _done(
        Care.apply(_pet(sick: true, coins: 10), CareAction.medicine, _at(10)),
      );

      expect(pet.coins, 10);
      expect(pet.sickness.medicine, isTrue);
    });

    test('a well pet refuses it and keeps its coins', () {
      expect(
        Care.apply(_pet(), CareAction.medicine, _at(10)),
        isA<CareRejected>().having(
          (r) => r.reason,
          'reason',
          CareRejection.notSick,
        ),
      );
    });

    test('a second dose is refused', () {
      expect(
        Care.apply(_medicated(), CareAction.medicine, _at(10, 5)),
        isA<CareRejected>().having(
          (r) => r.reason,
          'reason',
          CareRejection.medicineGiven,
        ),
      );
    });

    test('a sleeping pet can take it', () {
      final asleep = _pet(sick: true).copyWith(rest: Rest.night);

      expect(
        _done(Care.apply(asleep, CareAction.medicine, _at(23))).coins,
        15,
      );
    });
  });

  group('cure', () {
    test('still sick after medicine with no sleep', () {
      final pet = Simulator.advance(_medicated(), _at(10), _at(18));

      expect(pet.sick, isTrue);
    });

    test('60 minutes of nap after medicine cure it', () {
      final napping = Sleep.startNap(_medicated(), _at(10));

      expect(Simulator.advance(napping, _at(10), _at(10, 59)).sick, isTrue);
      final cured = Simulator.advance(napping, _at(10), _at(11));
      expect(cured.sick, isFalse);
      expect(cured.sickness, const SicknessProgress());
    });

    test('sleep before medicine does not count', () {
      final napping = Sleep.startNap(_pet(sick: true), _at(10));

      expect(Simulator.advance(napping, _at(10), _at(11)).sick, isTrue);
    });

    test('the first hour of the night after medicine cures it', () {
      final pet = Simulator.advance(_medicated(), _at(10), _at(22, 59));

      expect(pet.rest, Rest.night);
      expect(pet.sick, isTrue);
      expect(Simulator.advance(pet, _at(22, 59), _at(23)).sick, isFalse);
    });

    test('sleep after medicine adds up across naps', () {
      var pet = Sleep.startNap(_medicated(), _at(10));
      pet = Simulator.advance(pet, _at(10), _at(10, 30));
      pet = Simulator.advance(Sleep.wake(pet), _at(10, 30), _at(12));
      expect(pet.sick, isTrue);

      pet = Sleep.startNap(pet, _at(12));
      expect(Simulator.advance(pet, _at(12), _at(12, 29)).sick, isTrue);
      expect(Simulator.advance(pet, _at(12), _at(12, 30)).sick, isFalse);
    });

    test('once cured, neglect counts from zero again', () {
      final cured = Simulator.advance(
        Sleep.startNap(_medicated(), _at(10)),
        _at(10),
        _at(11),
      ).copyWith(fullness: 0);

      expect(Simulator.advance(cured, _at(11), _at(13, 59)).sick, isFalse);
      expect(Simulator.advance(cured, _at(11), _at(14)).sick, isTrue);
    });
  });
}
