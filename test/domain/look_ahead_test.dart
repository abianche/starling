import 'package:flutter_test/flutter_test.dart';
import 'package:starling/domain/generations.dart';
import 'package:starling/domain/look_ahead.dart';
import 'package:starling/domain/pet_state.dart';
import 'package:starling/domain/simulator.dart';

import 'raised_pet.dart';

void main() {
  final well = raisedPet;
  final noon = DateTime(2026, 12, 20, 12);

  test('finds the minute a need drops below 20', () {
    // 21 to 19 takes two drops of 12 minutes.
    final pet = well.copyWith(fullness: 21);

    final next = LookAhead.nextNeed(pet, noon)!;

    expect(
      next,
      UpcomingNeed(
        need: Need.fullness,
        at: noon.add(const Duration(minutes: 24)),
      ),
    );
    final before = next.at.subtract(const Duration(minutes: 1));
    expect(Simulator.advance(pet, noon, before).fullness, 20);
    expect(Simulator.advance(pet, noon, next.at).fullness, 19);
  });

  test('counts the seconds and the decay already made', () {
    final pet = well.copyWith(
      hygiene: 20,
      decay: const DecayProgress(hygiene: 19 * 4),
    );

    expect(
      LookAhead.nextNeed(pet, noon.add(const Duration(seconds: 40))),
      UpcomingNeed(
        need: Need.hygiene,
        at: noon.add(const Duration(minutes: 1)),
      ),
    );
  });

  test('picks the need that drops first', () {
    // Energy: 15 minutes; Fullness: 12.
    final pet = well.copyWith(energy: 20, fullness: 20);

    expect(LookAhead.nextNeed(pet, noon)?.need, Need.fullness);
  });

  test('skips a need already below 20', () {
    final pet = well.copyWith(fullness: 10, hygiene: 20);

    expect(LookAhead.nextNeed(pet, noon)?.need, Need.hygiene);
  });

  test('with nothing left to drop below 20 there is none', () {
    // Energy fills up again every night.
    final pet = well.copyWith(fullness: 0, mood: 0, hygiene: 0);

    expect(LookAhead.nextNeed(pet, noon), isNull);
  });

  test("an Elder's reminder waits for 08:00, when it wakes up", () {
    final pet = well.copyWith(
      stage: LifeStage.elder,
      fullness: 20,
      rest: Rest.night,
    );

    // Awake at 07:30 in any other stage.
    expect(
      LookAhead.nextNeed(pet, DateTime(2026, 12, 21, 6, 42)),
      UpcomingNeed(need: Need.fullness, at: DateTime(2026, 12, 21, 8)),
    );
  });

  test('an Elder that retires before it wakes up gets no reminder', () {
    UpcomingNeed? next({required DateTime retires}) => LookAhead.nextNeed(
      well.copyWith(
        stage: LifeStage.elder,
        line: Line.gentle,
        form: AdultForm.lumen,
        fullness: 20,
        rest: Rest.night,
        hatchedAt: retires.subtract(retireAge),
      ),
      DateTime(2026, 12, 21, 1, 12),
    );
    final wakeUp = DateTime(2026, 12, 21, 8);

    expect(next(retires: DateTime(2026, 12, 21, 7, 30)), isNull);
    expect(next(retires: wakeUp), isNull);
    expect(
      next(retires: wakeUp.add(const Duration(minutes: 1))),
      UpcomingNeed(need: Need.fullness, at: wakeUp),
    );
  });

  test('a need crossing 20 at 02:00 waits for 07:00', () {
    // Asleep, a Fullness drop takes 48 minutes.
    final night = DateTime(2026, 12, 21, 1, 12);
    final pet = well.copyWith(fullness: 20, rest: Rest.night);
    final two = DateTime(2026, 12, 21, 2);
    expect(Simulator.advance(pet, night, two).fullness, 19);
    expect(
      Simulator.advance(
        pet,
        night,
        two.subtract(const Duration(minutes: 1)),
      ).fullness,
      20,
    );

    expect(
      LookAhead.nextNeed(pet, night),
      UpcomingNeed(need: Need.fullness, at: DateTime(2026, 12, 21, 7)),
    );
  });

  test('Energy crossing 20 at bedtime is skipped for the next need', () {
    final before = DateTime(2026, 12, 20, 21, 59);
    final pet = well.copyWith(
      energy: 20,
      fullness: 20,
      decay: const DecayProgress(energy: 14 * 4),
    );
    expect(
      Simulator.advance(pet, before, DateTime(2026, 12, 20, 22)).energy,
      19,
    );

    expect(
      LookAhead.nextNeed(pet, before),
      UpcomingNeed(need: Need.fullness, at: DateTime(2026, 12, 21, 7)),
    );
  });

  test('a need crossing 20 before midnight waits for the next morning', () {
    final evening = DateTime(2026, 12, 20, 22, 30);
    final pet = well.copyWith(fullness: 20, rest: Rest.night);

    expect(
      LookAhead.nextNeed(pet, evening)?.at,
      DateTime(2026, 12, 21, 7),
    );
  });
}
