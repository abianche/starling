import 'package:flutter_test/flutter_test.dart';
import 'package:starling/domain/catch_up.dart';
import 'package:starling/domain/pet_state.dart';
import 'package:starling/domain/simulator.dart';

final _hatch = DateTime.utc(2026, 12, 1, 10);
const _minute = Duration(minutes: 1);

typedef _Stats = ({int agility, int smarts, int strength, int bond});

DateTime _day(int days) => _hatch.add(Duration(days: days));

PetState _pet(
  LifeStage stage,
  _Stats stats, {
  Line? line,
  int careQuality = 100,
}) => PetState.newEgg(_hatch, seed: 1).copyWith(
  name: 'Pip',
  stage: stage,
  hatchedAt: _hatch,
  agility: stats.agility,
  smarts: stats.smarts,
  strength: stats.strength,
  bond: stats.bond,
  line: line,
  // The minute that reaches day 11 is well kept and makes it 10,000.
  careQuality: CareQualityProgress(
    minutes: 9999,
    wellMinutes: careQuality * 100 - 1,
  ),
);

/// The pet after the minute that reaches day 4.
PetState _juvenile(_Stats stats) => Simulator.advance(
  _pet(LifeStage.fledgling, stats),
  _day(4).subtract(_minute),
  _day(4),
);

/// The pet after the minute that reaches day 11.
PetState _adult(Line line, int careQuality, _Stats stats) => Simulator.advance(
  _pet(LifeStage.juvenile, stats, line: line, careQuality: careQuality),
  _day(11).subtract(_minute),
  _day(11),
);

void main() {
  const plain = (agility: 10, smarts: 10, strength: 10, bond: 10);

  group('on day 4 the line is', () {
    for (final (name, stats, line) in [
      (
        'Swift for Agility',
        (agility: 31, smarts: 30, strength: 30, bond: 30),
        Line.swift,
      ),
      (
        'Clever for Smarts',
        (agility: 30, smarts: 31, strength: 30, bond: 30),
        Line.clever,
      ),
      (
        'Sturdy for Strength',
        (agility: 30, smarts: 30, strength: 31, bond: 30),
        Line.sturdy,
      ),
      (
        'Gentle for Bond',
        (agility: 30, smarts: 30, strength: 30, bond: 31),
        Line.gentle,
      ),
      (
        'Gentle when all tie',
        (agility: 0, smarts: 0, strength: 0, bond: 0),
        Line.gentle,
      ),
      (
        'Gentle when Bond ties with Smarts',
        (agility: 0, smarts: 30, strength: 0, bond: 30),
        Line.gentle,
      ),
      (
        'Gentle when Bond ties with Agility',
        (agility: 30, smarts: 0, strength: 0, bond: 30),
        Line.gentle,
      ),
      (
        'Gentle when Bond ties with Strength',
        (agility: 0, smarts: 0, strength: 30, bond: 30),
        Line.gentle,
      ),
      (
        'Clever when Smarts ties with Agility',
        (agility: 30, smarts: 30, strength: 0, bond: 0),
        Line.clever,
      ),
      (
        'Clever when Smarts ties with Strength',
        (agility: 0, smarts: 30, strength: 30, bond: 0),
        Line.clever,
      ),
      (
        'Swift when Agility ties with Strength',
        (agility: 30, smarts: 0, strength: 30, bond: 0),
        Line.swift,
      ),
    ]) {
      test(name, () {
        final pet = _juvenile(stats);

        expect(pet.stage, LifeStage.juvenile);
        expect(pet.line, line);
        expect(pet.form, isNull);
      });
    }
  });

  group('on day 11', () {
    for (final (line, careQuality, form) in [
      (Line.swift, 60, AdultForm.darter),
      (Line.swift, 59, AdultForm.scrapwing),
      (Line.clever, 60, AdultForm.sage),
      (Line.clever, 59, AdultForm.muddle),
      (Line.sturdy, 60, AdultForm.bulwark),
      (Line.sturdy, 59, AdultForm.brute),
      (Line.gentle, 60, AdultForm.lumen),
      (Line.gentle, 59, AdultForm.mope),
    ]) {
      test('a ${line.name} Juvenile at $careQuality% becomes a '
          '${form.name}', () {
        final pet = _adult(line, careQuality, plain);

        expect(pet.stage, LifeStage.adult);
        expect(pet.juvenileCareQuality, careQuality);
        expect(pet.form, form);
        expect(pet.line, line);
      });
    }

    const enough = (agility: 40, smarts: 40, strength: 40, bond: 90);

    for (final line in Line.values) {
      test('a ${line.name} Juvenile with Bond 90 and the rest at 40 becomes '
          'an Aurora at 60%', () {
        final pet = _adult(line, 60, enough);

        expect(pet.form, AdultForm.aurora);
        expect(pet.line, line);
      });
    }

    test('59% care quality is not enough for an Aurora', () {
      expect(_adult(Line.gentle, 59, enough).form, AdultForm.mope);
    });

    for (final (name, stats) in [
      ('Bond 89', (agility: 40, smarts: 40, strength: 40, bond: 89)),
      ('Agility 39', (agility: 39, smarts: 40, strength: 40, bond: 90)),
      ('Smarts 39', (agility: 40, smarts: 39, strength: 40, bond: 90)),
      ('Strength 39', (agility: 40, smarts: 40, strength: 39, bond: 90)),
    ]) {
      test('$name is not enough for an Aurora', () {
        expect(_adult(Line.gentle, 100, stats).form, AdultForm.lumen);
      });
    }
  });

  test('later growth changes neither line nor form', () {
    final juvenile = Simulator.advance(
      _juvenile(plain).copyWith(agility: 80),
      _day(4),
      _day(5),
    );
    expect(juvenile.line, Line.gentle);

    final adult = Simulator.advance(
      _adult(Line.gentle, 100, plain).copyWith(
        agility: 100,
        smarts: 100,
        strength: 100,
        bond: 100,
      ),
      _day(11),
      _day(12),
    );
    expect(adult.line, Line.gentle);
    expect(adult.form, AdultForm.lumen);
  });

  test('an absence across both days picks the line and the form', () {
    final pet = CatchUp.run(
      _pet(
        LifeStage.fledgling,
        (agility: 0, smarts: 20, strength: 0, bond: 5),
      ),
      _day(3),
      _day(14),
    ).after;

    expect(pet.line, Line.clever);
    expect(pet.form, AdultForm.sage);
  });
}
