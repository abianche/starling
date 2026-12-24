import 'package:flutter_test/flutter_test.dart';
import 'package:starling/domain/catch_up.dart';
import 'package:starling/domain/genome.dart';
import 'package:starling/domain/pet_state.dart';
import 'package:starling/domain/simulator.dart';

PetState _pet({
  int energy = statMax,
  Rest rest = Rest.awake,
  bool sick = false,
}) => PetState(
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
  sick: sick,
);

DateTime _at(int hour, [int minute = 0, int day = 19, int second = 0]) =>
    DateTime(2026, 12, day, hour, minute, second);

void main() {
  group('gap', () {
    test('a 72-hour gap simulates exactly the last 48 hours', () {
      final start = _pet();
      final now = _at(12, 0, 22);
      final lastSeen = now.subtract(const Duration(hours: 72));

      final summary = CatchUp.run(start, lastSeen, now);

      expect(summary.away, const Duration(hours: 72));
      expect(summary.simulated, const Duration(hours: 48));
      expect(
        summary.after,
        Simulator.advance(start, now.subtract(catchUpCap), now),
      );
      expect(summary.after, isNot(Simulator.advance(start, lastSeen, now)));
    });

    test('a gap under the cap is simulated in full', () {
      final start = _pet();
      final lastSeen = _at(9, 14, 19, 37);
      final now = _at(13, 2, 19, 5);

      final summary = CatchUp.run(start, lastSeen, now);

      expect(summary.away, now.difference(lastSeen));
      expect(summary.simulated, summary.away);
      expect(summary.after, Simulator.advance(start, lastSeen, now));
    });

    test('a negative gap changes nothing', () {
      final start = _pet(energy: 50, rest: Rest.napping);

      final summary = CatchUp.run(start, _at(12), _at(9));

      expect(summary.after, same(start));
      expect(summary.away, Duration.zero);
      expect(summary.simulated, Duration.zero);
      expect(summary.slept, isFalse);
      expect(summary.gotSick, isFalse);
    });

    test('no time away changes nothing', () {
      final start = _pet();

      expect(CatchUp.run(start, _at(12), _at(12)).after, same(start));
    });
  });

  group('summary', () {
    test('reports the needs before and after', () {
      final start = _pet();

      final summary = CatchUp.run(start, _at(9), _at(13));

      expect(summary.before, same(start));
      expect(summary.after.fullness, lessThan(start.fullness));
      expect(summary.after.hygiene, lessThan(start.hygiene));
    });

    test('an overnight gap reports that it slept', () {
      final summary = CatchUp.run(_pet(), _at(20), _at(9, 0, 20));

      expect(summary.slept, isTrue);
      expect(summary.after.rest, Rest.awake);
    });

    test('an afternoon gap reports that it did not sleep', () {
      expect(CatchUp.run(_pet(), _at(13), _at(18)).slept, isFalse);
    });

    test('a nap during the gap counts as sleep', () {
      final summary = CatchUp.run(
        _pet(energy: 90, rest: Rest.napping),
        _at(13),
        _at(18),
      );

      expect(summary.slept, isTrue);
      expect(summary.after.rest, Rest.awake);
    });

    test('a pet already sick did not get sick while away', () {
      final summary = CatchUp.run(_pet(sick: true), _at(13), _at(18));

      expect(summary.gotSick, isFalse);
    });
  });
}
