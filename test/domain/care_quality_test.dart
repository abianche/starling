import 'package:flutter_test/flutter_test.dart';
import 'package:starling/domain/care_quality.dart';
import 'package:starling/domain/genome.dart';
import 'package:starling/domain/pet_state.dart';
import 'package:starling/domain/simulator.dart';

PetState _pet({
  int fullness = 100,
  int energy = 100,
  int mood = 100,
  int hygiene = 100,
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

DateTime _at(int hour, [int minute = 0, int day = 19]) =>
    DateTime.utc(2026, 12, day, hour, minute);

void main() {
  test('10 hours well kept and 10 with Fullness at 0 give 50%', () {
    var pet = Simulator.advance(_pet(), _at(8), _at(18));
    expect(CareQuality.percent(pet), 100);

    pet = Simulator.advance(pet.copyWith(fullness: 0), _at(18), _at(4, 0, 20));

    expect(
      pet.careQuality,
      const CareQualityProgress(
        minutes: 1200,
        wellMinutes: 600,
      ),
    );
    expect(CareQuality.percent(pet), 50);
  });

  test('sleeping minutes count like any other', () {
    final night = Simulator.advance(_pet(), _at(22), _at(6, 0, 20));
    expect(night.rest, Rest.night);
    expect(night.careQuality.minutes, 480);
    expect(CareQuality.percent(night), 100);

    final neglected = Simulator.advance(
      _pet(hygiene: 10),
      _at(22),
      _at(6, 0, 20),
    );
    expect(neglected.careQuality.minutes, 480);
    expect(CareQuality.percent(neglected), 0);
  });

  test('a need at exactly 25 is not above it', () {
    final pet = Simulator.advance(_pet(mood: 25), _at(8), _at(8, 1));
    expect(pet.careQuality, const CareQualityProgress(minutes: 1));
  });

  test('a minute counts the needs it started with', () {
    // Fullness drops from 26 to 25 at the end of the 12th minute.
    final pet = Simulator.advance(_pet(fullness: 26), _at(8), _at(8, 13));
    expect(pet.fullness, 25);
    expect(
      pet.careQuality,
      const CareQualityProgress(minutes: 13, wellMinutes: 12),
    );
  });

  test('short advances add up like one long one', () {
    var split = _pet(energy: 30);
    var from = _at(8);
    for (var minutes = 7; minutes <= 600; minutes += 7) {
      final to = _at(8).add(Duration(minutes: minutes, seconds: 20));
      split = Simulator.advance(split, from, to);
      from = to;
    }
    final once = Simulator.advance(_pet(energy: 30), _at(8), from);

    expect(split.careQuality, once.careQuality);
    expect(once.careQuality.wellMinutes, lessThan(once.careQuality.minutes));
  });

  test('rounds down so a threshold is never reached early', () {
    final pet = _pet().copyWith(
      careQuality: const CareQualityProgress(minutes: 1000, wellMinutes: 599),
    );
    expect(CareQuality.percent(pet), 59);
  });

  test('a stage with no minutes yet is at 100%', () {
    expect(CareQuality.percent(_pet()), 100);
  });

  test('resetting starts a new count and returns the old one', () {
    final hungry = Simulator.advance(_pet(fullness: 0), _at(8), _at(9));
    final half = Simulator.advance(
      hungry.copyWith(fullness: 100),
      _at(9),
      _at(10),
    );
    expect(CareQuality.percent(half), 50);

    final (:pet, :quality) = CareQuality.reset(half);

    expect(quality, 50);
    expect(pet.careQuality, const CareQualityProgress());
    expect(pet.copyWith(careQuality: half.careQuality), half);

    final next = Simulator.advance(pet, _at(10), _at(11));
    expect(
      next.careQuality,
      const CareQualityProgress(
        minutes: 60,
        wellMinutes: 60,
      ),
    );
  });
}
