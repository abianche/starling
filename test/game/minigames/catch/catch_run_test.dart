import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:starling/game/minigames/catch/catch_run.dart';

const _frame = 1 / 60;
const _fullTilt = math.pi / 9;

/// The tilt that takes the basket to [x].
double _tiltTo(double x) => (x - 90) / 74 * _fullTilt;

void main() {
  /// Plays [run] to the end, leaning towards what [aim] picks for each next
  /// drop, no faster than a relaxed hand.
  void play(CatchRun run, double Function(Drop next) aim) {
    var tilt = 0.0;
    while (!run.over) {
      final next = run.drops
          .where((drop) => drop.landsAt > run.time)
          .firstOrNull;
      if (next != null) {
        const most = 100 * math.pi / 180 * _frame;
        tilt += (_tiltTo(aim(next)) - tilt).clamp(-most, most);
      }
      run.update(_frame, tilt);
    }
  }

  double awayFrom(Drop drop) => drop.x < 90 ? 164 : 16;

  test('is over after 45 seconds, with everything landed', () {
    final run = CatchRun(math.Random(1));
    run.update(44.9, 0);
    expect(run.over, isFalse);
    expect(run.drops.last.landsAt, lessThan(CatchRun.length));
    run.update(0.2, 0);
    expect(run.over, isTrue);
    expect(run.time, CatchRun.length);
  });

  test('drops both fruit and rocks, faster and more often as it goes on', () {
    for (var seed = 0; seed < 20; seed++) {
      final drops = CatchRun(math.Random(seed)).drops;
      expect({for (final drop in drops) drop.kind}, DropKind.values.toSet());
      for (var i = 1; i < drops.length; i++) {
        expect(drops[i].speed, greaterThan(drops[i - 1].speed));
      }
      expect(drops.last.speed, greaterThan(drops.first.speed * 2));
      double gap(int i) => drops[i + 1].landsAt - drops[i].landsAt;
      expect(gap(drops.length - 2), lessThan(gap(0)));
    }
  });

  test('every drop starts out of sight and inside the sides', () {
    for (var seed = 0; seed < 20; seed++) {
      final run = CatchRun(math.Random(seed));
      expect(run.falling, isEmpty);
      for (final drop in run.drops) {
        expect(drop.x, inInclusiveRange(8, 172));
      }
    }
  });

  test('a perfect score can always be reached', () {
    for (var seed = 0; seed < 50; seed++) {
      final run = CatchRun(math.Random(seed));
      play(
        run,
        (next) => next.kind == DropKind.rock ? awayFrom(next) : next.x,
      );
      expect(run.score, 1, reason: 'seed $seed');
    }
  });

  test('a perfect score can be reached with the buttons alone', () {
    for (var seed = 0; seed < 50; seed++) {
      final run = CatchRun(math.Random(seed));
      while (!run.over) {
        final next = run.drops
            .where((drop) => drop.landsAt > run.time)
            .firstOrNull;
        var steer = 0;
        if (next != null) {
          final off = next.x - run.basketX;
          steer = next.kind == DropKind.rock
              // Just far enough to let it pass.
              ? (off.abs() > 18 ? 0 : (next.x < 90 ? 1 : -1))
              : (off.abs() < 3 ? 0 : off.sign.toInt());
        }
        run.update(_frame, 0, steer: steer);
      }
      expect(run.score, 1, reason: 'seed $seed');
    }
  });

  group('the buttons', () {
    const degree = math.pi / 180;

    test('leave the basket where it is when released', () {
      final run = CatchRun(math.Random(1))..update(0.25, 0, steer: 1);
      final x = run.basketX;
      expect(x, greaterThan(120));
      // The hand is never quite still.
      run
        ..update(1, 5 * degree)
        ..update(1, -5 * degree);
      expect(run.basketX, x);
    });

    test('give way to a clear lean, and to every lean after it', () {
      final run = CatchRun(math.Random(1))
        ..update(0.25, 0, steer: 1)
        ..update(2, -15 * degree);
      expect(run.basketX, lessThan(50));
      run.update(2, 0);
      expect(run.basketX, closeTo(90, 0.1));
    });

    test('win over the tilt while held', () {
      final run = CatchRun(math.Random(1))
        ..update(2, 20 * degree)
        ..update(0.25, 20 * degree, steer: -1);
      expect(run.basketX, closeTo(124, 1));
    });

    test('keep the basket inside the sides', () {
      final run = CatchRun(math.Random(1))..update(5, 0, steer: 1);
      expect(run.basketX, 164);
      run.update(5, 0, steer: -1);
      expect(run.basketX, 16);
    });

    test('keep their place when the tilt is measured anew', () {
      final run = CatchRun(math.Random(1))
        ..update(0.25, 30 * degree, steer: 1)
        ..tiltRestarted();
      final x = run.basketX;
      run.update(1, 0);
      expect(run.basketX, x);
    });
  });

  test('a rock takes away what a fruit gives', () {
    final run = CatchRun(math.Random(1));
    play(run, (next) => next.x);
    final rocks = run.drops.where((drop) => drop.kind == DropKind.rock).length;
    final fruit = run.drops.length - rocks;
    expect(run.score, closeTo((fruit - rocks) / fruit, 1e-9));
  });

  test('hitting only rocks scores 0, not less', () {
    final run = CatchRun(math.Random(1));
    play(
      run,
      (next) => next.kind == DropKind.rock ? next.x : awayFrom(next),
    );
    expect(run.sinceHit, isNotNull);
    expect(run.score, 0);
  });

  test('a missed drop falls on to the ground', () {
    final run = CatchRun(math.Random(1));
    final first = run.drops.first;
    final tilt = _tiltTo(awayFrom(first));
    run.update(first.landsAt - 0.01, tilt);
    run.update(0.02, tilt);
    expect(run.falling, contains(first));
    run.update(0.5, tilt);
    expect(run.falling, isNot(contains(first)));
  });

  test('the basket stays inside the sides', () {
    final run = CatchRun(math.Random(1));
    run.update(5, math.pi / 2);
    expect(run.basketX, closeTo(164, 1e-3));
    run.update(5, -math.pi / 2);
    expect(run.basketX, closeTo(16, 1e-3));
  });
}
