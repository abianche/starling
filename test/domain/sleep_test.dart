import 'package:flutter_test/flutter_test.dart';
import 'package:starling/domain/genome.dart';
import 'package:starling/domain/pet_state.dart';
import 'package:starling/domain/simulator.dart';
import 'package:starling/domain/sleep.dart';

PetState _pet({int energy = statMax, Rest rest = Rest.awake}) => PetState(
  genome: Genome.fromSeed(1),
  seed: 1,
  name: 'Pip',
  fullness: statMax,
  energy: energy,
  mood: statMax,
  hygiene: statMax,
  agility: 0,
  smarts: 0,
  strength: 0,
  bond: 0,
  stage: LifeStage.juvenile,
  egg: null,
  hatchedAt: DateTime.utc(2026, 12, 13),
  rest: rest,
  sick: false,
);

DateTime _at(int hour, [int minute = 0, int day = 19]) =>
    DateTime(2026, 12, day, hour, minute);

void main() {
  group('schedule', () {
    test('standard night is 22:00 to 07:00', () {
      const s = SleepSchedule.standard;

      expect(s.isNight(_at(21, 59)), isFalse);
      expect(s.isNight(_at(22)), isTrue);
      expect(s.isNight(_at(3)), isTrue);
      expect(s.isNight(_at(6, 59)), isTrue);
      expect(s.isNight(_at(7)), isFalse);
    });

    test('a night that does not cross midnight', () {
      const s = SleepSchedule(fallAsleep: 60, wakeUp: 120);

      expect(s.isNight(_at(0, 59)), isFalse);
      expect(s.isNight(_at(1)), isTrue);
      expect(s.isNight(_at(2)), isFalse);
    });
  });

  group('night', () {
    test('advancing from 21:00 to 08:00 sleeps from 22:00 to 07:00', () {
      final start = _pet();
      final checkpoints = {
        _at(21, 59): Rest.awake,
        _at(22): Rest.night,
        _at(6, 59, 20): Rest.night,
        _at(7, 0, 20): Rest.awake,
        _at(8, 0, 20): Rest.awake,
      };

      checkpoints.forEach((time, rest) {
        expect(
          Simulator.advance(start, _at(21), time).rest,
          rest,
          reason: '$time',
        );
      });
    });

    test('the switch happens at the right minute inside a long advance', () {
      final long = Simulator.advance(_pet(), _at(21), _at(8, 0, 20));
      var stepped = _pet();
      var time = _at(21);
      final transitions = <DateTime>[];
      while (time.isBefore(_at(8, 0, 20))) {
        final next = time.add(const Duration(minutes: 1));
        final after = Simulator.advance(stepped, time, next);
        if (after.rest != stepped.rest) transitions.add(next);
        stepped = after;
        time = next;
      }

      expect(transitions, [_at(22), _at(7, 0, 20)]);
      expect(long, stepped);
    });

    test('a full night drops each need by a quarter of the awake amount', () {
      final awake = Simulator.advance(_pet(), _at(10), _at(19));
      final night = Simulator.advance(
        _pet(rest: Rest.night),
        _at(22),
        _at(7, 0, 20),
      );

      expect(statMax - awake.fullness, 45);
      expect(statMax - night.fullness, 11);
      expect(statMax - awake.mood, 54);
      expect(statMax - night.mood, 13);
      expect(statMax - awake.hygiene, 27);
      expect(statMax - night.hygiene, 6);
    });

    test('Energy rises by 1 every 3 minutes while asleep', () {
      final pet = _pet(energy: 10, rest: Rest.night);

      expect(Simulator.advance(pet, _at(23), _at(23, 2)).energy, 10);
      expect(Simulator.advance(pet, _at(23), _at(23, 3)).energy, 11);
      expect(Simulator.advance(pet, _at(23), _at(23, 30)).energy, 20);
    });

    test('a pet awake at night falls asleep at the next minute', () {
      final pet = Simulator.advance(_pet(), _at(23), _at(23, 1));

      expect(pet.rest, Rest.night);
    });

    test('the player cannot wake it at night', () {
      final pet = _pet(rest: Rest.night);

      expect(Sleep.wake(pet), pet);
    });
  });

  group('an Elder', () {
    final elder = _pet().copyWith(stage: LifeStage.elder);

    test('sleeps from 21:00 to 08:00', () {
      for (final (time, rest) in [
        (_at(20, 59), Rest.awake),
        (_at(21), Rest.night),
        (_at(7, 59, 20), Rest.night),
        (_at(8, 0, 20), Rest.awake),
      ]) {
        expect(
          Simulator.advance(elder, _at(20), time).rest,
          rest,
          reason: '$time',
        );
      }
    });

    test('has a longer night that can start before or end after midnight', () {
      const late = SleepSchedule(fallAsleep: 30, wakeUp: 23 * 60 + 30);
      final hours = late.forStage(LifeStage.elder);

      expect(hours.fallAsleep, 23 * 60 + 30);
      expect(hours.wakeUp, 30);
      expect(late.forStage(LifeStage.adult), same(late));
    });
  });

  group('nap', () {
    test('starts while awake and below full Energy', () {
      final pet = Sleep.startNap(_pet(energy: 50), _at(12));

      expect(pet.rest, Rest.napping);
      expect(pet.asleep, isTrue);
    });

    test('cannot start at full Energy or while asleep', () {
      final full = _pet();
      final night = _pet(energy: 50, rest: Rest.night);

      expect(Sleep.startNap(full, _at(12)), full);
      expect(Sleep.startNap(night, _at(12)), night);
    });

    test('ends after 60 minutes', () {
      final pet = Sleep.startNap(_pet(energy: 10), _at(12));

      final at59 = Simulator.advance(pet, _at(12), _at(12, 59));
      final at60 = Simulator.advance(pet, _at(12), _at(13));

      expect(at59.rest, Rest.napping);
      expect(at60.rest, Rest.awake);
      expect(at60.energy, 30);
      expect(at60.napMinutes, 0);
    });

    test('ends earlier at Energy 100', () {
      final pet = Sleep.startNap(_pet(energy: 95), _at(12));

      final at14 = Simulator.advance(pet, _at(12), _at(12, 14));
      final at15 = Simulator.advance(pet, _at(12), _at(12, 15));

      expect(at14.rest, Rest.napping);
      expect(at15.rest, Rest.awake);
      expect(at15.energy, statMax);
    });

    test('needs drop at the sleeping rate during a nap', () {
      final pet = Sleep.startNap(_pet(energy: 10), _at(12));

      final after = Simulator.advance(pet, _at(12), _at(12, 48));

      expect(after.fullness, statMax - 1);
    });

    test('ends when the player wakes it', () {
      final napping = Simulator.advance(
        Sleep.startNap(_pet(energy: 10), _at(12)),
        _at(12),
        _at(12, 10),
      );

      final woken = Sleep.wake(napping);

      expect(woken.rest, Rest.awake);
      expect(woken.napMinutes, 0);
    });

    test('running into the night becomes night sleep', () {
      final pet = Sleep.startNap(_pet(energy: 10), _at(12));

      final after = Simulator.advance(pet, _at(21, 30), _at(23));

      expect(after.rest, Rest.night);
      expect(Sleep.wake(after), after);
    });
  });

  group('next bedtime and wake-up', () {
    const schedule = SleepSchedule.standard;

    test('are later today, or tomorrow once passed', () {
      final evening = DateTime(2026, 12, 31, 21, 59, 30, 5);
      expect(schedule.nextBedtime(evening), DateTime(2026, 12, 31, 22));
      expect(schedule.nextWakeUp(evening), DateTime(2027, 1, 1, 7));
      expect(
        schedule.nextWakeUp(DateTime(2026, 12, 31, 3)),
        DateTime(2026, 12, 31, 7),
      );
    });

    test('are a day later at the very time', () {
      expect(
        schedule.nextBedtime(DateTime(2026, 12, 20, 22)),
        DateTime(2026, 12, 21, 22),
      );
    });

    test('keep UTC', () {
      expect(
        schedule.nextWakeUp(DateTime.utc(2026, 12, 20, 12)),
        DateTime.utc(2026, 12, 21, 7),
      );
    });
  });
}
