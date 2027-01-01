import 'package:flutter_test/flutter_test.dart';
import 'package:starling/domain/catch_up.dart';
import 'package:starling/domain/generations.dart';
import 'package:starling/domain/look_ahead.dart';
import 'package:starling/domain/pet_state.dart';
import 'package:starling/domain/simulator.dart';

import 'raised_pet.dart';

final _hatch = DateTime.utc(2026, 12, 1, 10);

DateTime _day(int days, [Duration more = Duration.zero]) =>
    _hatch.add(Duration(days: days) + more);

final _elder = raisedPet.copyWith(
  stage: LifeStage.elder,
  seenStage: LifeStage.elder,
  hatchedAt: _hatch,
  line: Line.swift,
  form: AdultForm.darter,
  juvenileCareQuality: 80,
  agility: 50,
  smarts: 20,
  strength: 30,
  bond: 40,
  coins: 75,
);

void main() {
  const minute = Duration(minutes: 1);

  group('retiring', () {
    test('happens on day 28, not a minute before', () {
      final last = Simulator.advance(_elder, _day(27), _day(28, -minute));
      expect(last.retired, isFalse);

      final pet = Simulator.advance(last, _day(28, -minute), _day(28));
      expect(pet.retired, isTrue);
      expect(pet.stage, LifeStage.elder);
    });

    test('leaves even a neglected pet happy, awake and well', () {
      final pet = Generations.retireIfDue(
        _elder.copyWith(
          fullness: 0,
          energy: 5,
          mood: 0,
          hygiene: 3,
          sick: true,
          rest: Rest.night,
        ),
        _day(28),
      );

      expect(
        [pet.fullness, pet.energy, pet.mood, pet.hygiene],
        [
          for (final _ in Need.values) statMax,
        ],
      );
      expect(pet.sick, isFalse);
      expect(pet.rest, Rest.awake);
    });

    test('stops time for the pet, so it has no reminder either', () {
      final pet = Generations.retireIfDue(_elder, _day(28));

      expect(Simulator.advance(pet, _day(28), _day(40)), same(pet));
      expect(LookAhead.nextNeed(pet, _day(28)), isNull);
    });

    test('happens once, however many weeks the player was away', () {
      final adult = _elder.copyWith(stage: LifeStage.fledgling);
      final pet = CatchUp.run(adult, _day(3), _day(100)).after;

      expect(pet.stage, LifeStage.elder);
      expect(pet.retired, isTrue);
      expect(pet.name, 'Pip');
      expect(pet.isEgg, isFalse);
    });
  });

  group('the egg', () {
    PetState egg(PetState parent) =>
        Generations.nextEgg(parent.copyWith(retired: true), _day(30));

    test('is laid now with the look, name and coins of its parent', () {
      final next = egg(_elder);

      expect(
        next,
        PetState.egg(
          laidAt: _day(30),
          genome: _elder.genome,
          seed: _elder.seed,
          name: 'Pip',
          agility: 10,
          coins: 75,
        ),
      );
      expect(next.egg, EggProgress(laidAt: _day(30)));
      expect(next.retired, isFalse);
      expect(next.seenStage, LifeStage.hatchling);

      final hatched = Simulator.advance(next, _day(30), _day(31));
      expect(hatched.hatchedAt, _day(30, eggHatchTime));
      expect(hatched.needsName, isFalse);
      expect(hatched.genome, _elder.genome);
    });

    test('starts with no fewer coins than a new game', () {
      expect(egg(_elder.copyWith(coins: 4)).coins, startingCoins);
    });

    for (final (name, stats, start) in [
      ('Agility', (50, 20, 30, 40), (10, 0, 0, 0)),
      ('Smarts', (20, 50, 30, 40), (0, 10, 0, 0)),
      ('Strength', (20, 30, 50, 40), (0, 0, 10, 0)),
      ('Bond', (20, 30, 40, 50), (0, 0, 0, 10)),
      ('Bond, which wins every tie', (50, 50, 50, 50), (0, 0, 0, 10)),
      ('Smarts in a tie without Bond', (50, 50, 50, 0), (0, 10, 0, 0)),
      ('Agility in a tie with Strength', (50, 0, 50, 0), (10, 0, 0, 0)),
    ]) {
      test('gets 10 in $name', () {
        final (agility, smarts, strength, bond) = stats;
        final next = egg(
          _elder.copyWith(
            agility: agility,
            smarts: smarts,
            strength: strength,
            bond: bond,
          ),
        );

        expect((next.agility, next.smarts, next.strength, next.bond), start);
      });
    }

    test('comes only from a retired pet', () {
      expect(() => Generations.nextEgg(_elder, _day(30)), throwsStateError);
    });
  });
}
