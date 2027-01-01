import 'package:flutter_test/flutter_test.dart';
import 'package:starling/domain/care_quality.dart';
import 'package:starling/domain/catch_up.dart';
import 'package:starling/domain/growth.dart';
import 'package:starling/domain/pet_state.dart';
import 'package:starling/domain/simulator.dart';

final _hatch = DateTime.utc(2026, 12, 1, 10);

DateTime _day(int days, [Duration more = Duration.zero]) =>
    _hatch.add(Duration(days: days) + more);

PetState _pet(
  LifeStage stage, {
  int fullness = statMax,
  Rest rest = Rest.awake,
  CareQualityProgress careQuality = const CareQualityProgress(),
}) => PetState.newEgg(_hatch, seed: 1).copyWith(
  name: 'Pip',
  stage: stage,
  hatchedAt: _hatch,
  line: stage.index >= LifeStage.juvenile.index ? Line.gentle : null,
  fullness: fullness,
  rest: rest,
  careQuality: careQuality,
);

void main() {
  const minute = Duration(minutes: 1);

  group('hatching', () {
    test('makes a Hatchling with a new care quality count', () {
      final egg = PetState.newEgg(_hatch, seed: 1).copyWith(
        careQuality: const CareQualityProgress(minutes: 10),
      );

      final pet = Growth.hatch(egg, _hatch);

      expect(pet.stage, LifeStage.hatchling);
      expect(pet.hatchedAt, _hatch);
      expect(pet.careQuality, const CareQualityProgress());
    });

    test('happens once', () {
      expect(
        () => Growth.hatch(_pet(LifeStage.hatchling), _day(1)),
        throwsStateError,
      );
    });
  });

  group('stages to come', () {
    test('are the ones the pet is too young for, with when they are due', () {
      expect(
        Growth.stagesToCome(
          _pet(LifeStage.fledgling),
          _day(2, const Duration(hours: 3)),
        ),
        [
          (stage: LifeStage.juvenile, due: _day(4)),
          (stage: LifeStage.adult, due: _day(11)),
          (stage: LifeStage.elder, due: _day(25)),
        ],
      );
    });

    test('leave out a stage from the moment it is due', () {
      List<LifeStage> stagesAt(DateTime now) => [
        for (final (:stage, due: _) in Growth.stagesToCome(
          _pet(LifeStage.fledgling),
          now,
        ))
          stage,
      ];

      expect(stagesAt(_day(4, const Duration(seconds: -1))), [
        LifeStage.juvenile,
        LifeStage.adult,
        LifeStage.elder,
      ]);
      expect(stagesAt(_day(4)), [LifeStage.adult, LifeStage.elder]);
    });

    test('are none for an Elder or an egg', () {
      expect(Growth.stagesToCome(_pet(LifeStage.elder), _day(25)), isEmpty);
      expect(
        Growth.stagesToCome(PetState.newEgg(_hatch, seed: 1), _hatch),
        isEmpty,
      );
    });
  });

  group('growing up', () {
    for (final (days, before, after) in [
      (1, LifeStage.hatchling, LifeStage.fledgling),
      (4, LifeStage.fledgling, LifeStage.juvenile),
      (11, LifeStage.juvenile, LifeStage.adult),
      (25, LifeStage.adult, LifeStage.elder),
    ]) {
      test('day $days turns a ${before.name} into a ${after.name}', () {
        final start = _day(days, const Duration(minutes: -5));
        final last = Simulator.advance(
          _pet(before),
          start,
          _day(days, -minute),
        );
        expect(last.stage, before);
        expect(last.careQuality.minutes, 4);

        final grown = Simulator.advance(last, _day(days, -minute), _day(days));
        expect(grown.stage, after);
        expect(grown.careQuality, const CareQualityProgress());
      });
    }

    test('4 days after hatching it is a Juvenile', () {
      final pet = Simulator.advance(
        Growth.hatch(PetState.newEgg(_hatch, seed: 1), _hatch),
        _hatch,
        _day(4),
      );

      expect(pet.stage, LifeStage.juvenile);
    });

    test('Elder is the last stage', () {
      final pet = Simulator.advance(
        _pet(LifeStage.elder),
        _day(27),
        _day(27, const Duration(hours: 1)),
      );

      expect(pet.stage, LifeStage.elder);
      expect(pet.careQuality.minutes, 60);
    });

    test('never goes back a stage', () {
      final pet = _pet(LifeStage.juvenile);

      expect(Growth.track(pet, _day(2)), same(pet));
    });
  });

  group('the Juvenile care quality', () {
    test('is kept after it becomes an Adult', () {
      final juvenile = _pet(
        LifeStage.juvenile,
        careQuality: const CareQualityProgress(minutes: 99, wellMinutes: 59),
      );
      expect(juvenile.juvenileCareQuality, isNull);

      final adult = Simulator.advance(juvenile, _day(11, -minute), _day(11));
      expect(adult.juvenileCareQuality, 60);

      final later = Simulator.advance(
        adult.copyWith(fullness: 0),
        _day(11),
        _day(12),
      );
      expect(CareQuality.percent(later), 0);
      expect(later.juvenileCareQuality, 60);
    });

    test('is not taken from an earlier stage', () {
      final pet = Simulator.advance(
        _pet(LifeStage.fledgling, fullness: 0),
        _day(4, -minute),
        _day(4),
      );

      expect(pet.stage, LifeStage.juvenile);
      expect(pet.juvenileCareQuality, isNull);
    });
  });

  group('catch-up', () {
    test('of 48 hours from day 3 becomes a Juvenile on day 4', () {
      final pet = CatchUp.run(
        _pet(LifeStage.fledgling),
        _day(3),
        _day(5),
      ).after;

      expect(pet.stage, LifeStage.juvenile);
      // Only the minutes since day 4 count for the new stage.
      expect(pet.careQuality.minutes, const Duration(days: 1).inMinutes);
    });

    test('past the cap still ages in real time', () {
      final pet = CatchUp.run(
        _pet(LifeStage.fledgling),
        _day(3),
        _day(8),
      ).after;

      expect(pet.stage, LifeStage.juvenile);
    });

    test('that skips the whole Juvenile stage keeps 100% for it', () {
      final pet = CatchUp.run(
        _pet(LifeStage.fledgling, fullness: 0),
        _day(3),
        _day(14),
      ).after;

      expect(pet.stage, LifeStage.adult);
      expect(pet.juvenileCareQuality, 100);
    });

    test('of weeks, past the cap, makes an Elder that keeps its form', () {
      final adult = _pet(
        LifeStage.adult,
      ).copyWith(form: AdultForm.mope, juvenileCareQuality: 40);

      final before = CatchUp.run(adult, _day(12), _day(25, -minute)).after;
      final pet = CatchUp.run(adult, _day(12), _day(25)).after;

      expect(before.stage, LifeStage.adult);
      expect(pet.stage, LifeStage.elder);
      expect(pet.form, AdultForm.mope);
      expect(pet.line, adult.line);
      expect(pet.genome, adult.genome);
      expect(pet.juvenileCareQuality, 40);
    });

    test('stays split-proof across a stage change', () {
      final start = _pet(LifeStage.hatchling);
      final from = _day(1, const Duration(minutes: -7));
      final to = _day(1, const Duration(minutes: 7));

      expect(
        Simulator.advance(Simulator.advance(start, from, _day(1)), _day(1), to),
        Simulator.advance(start, from, to),
      );
    });
  });

  group('a Hatchling', () {
    PetState hour(PetState pet) => Simulator.advance(
      pet,
      _hatch,
      _hatch.add(const Duration(hours: 1)),
    );

    test('has every need drop twice as fast', () {
      final pet = hour(_pet(LifeStage.hatchling));

      expect(
        [pet.fullness, pet.energy, pet.mood, pet.hygiene],
        [90, 92, 88, 94],
      );
    });

    test('has Mood drop four times as fast while another need is low', () {
      expect(hour(_pet(LifeStage.hatchling, fullness: 20)).mood, 76);
    });

    test('has needs drop at half the awake rate asleep', () {
      final pet = Simulator.advance(
        _pet(LifeStage.hatchling).copyWith(energy: 50, rest: Rest.napping),
        _hatch,
        _hatch.add(const Duration(minutes: 48)),
      );

      // 48 minutes at half rate: 24 awake minutes' worth. Energy rises by 1
      // every 3 minutes, as in every stage.
      expect(pet.fullness, 98);
      expect(pet.energy, 66);
    });
  });

  test('a new stage is unseen until marked, and hatching never is', () {
    final egg = PetState.newEgg(DateTime.utc(2026, 12, 1), seed: 1);
    expect(egg.grewUnseen, isFalse);
    final hatchling = Growth.hatch(egg, DateTime.utc(2026, 12, 1, 0, 10));
    expect(hatchling.grewUnseen, isFalse);

    final adult = Growth.track(hatchling, DateTime.utc(2026, 12, 20));
    expect(adult.stage, LifeStage.adult);
    expect(adult.seenStage, LifeStage.hatchling);
    expect(adult.grewUnseen, isTrue);
    expect(adult.copyWith(seenStage: LifeStage.adult).grewUnseen, isFalse);
  });
}
