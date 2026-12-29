import 'package:flutter_test/flutter_test.dart';
import 'package:starling/game/minigames/tug_of_war/tug_of_war_run.dart';

const _frame = 1 / 60;

void main() {
  final beats = TugOfWarRun.beats;
  final pull = 1 / beats.length;

  /// A run moved on to [time] with no taps.
  TugOfWarRun runAt(double time) => TugOfWarRun()..update(time);

  /// A whole run, frame by frame, with a tap at each of [taps].
  TugOfWarRun play(Iterable<double> taps) {
    final run = TugOfWarRun();
    final left = taps.toList();
    while (!run.over) {
      run.update(_frame);
      while (left.isNotEmpty && left.first <= run.time) {
        run.tap();
        left.removeAt(0);
      }
    }
    return run;
  }

  /// [play] with a tap [offset] seconds away from every beat.
  double scoreWith(double offset) =>
      play(beats.map((beat) => beat + offset)).score;

  test('the beats fit in the run and get faster', () {
    expect(beats.first, 2);
    expect(beats.last, lessThan(TugOfWarRun.length - 0.5));
    final gaps = [
      for (var beat = 1; beat < beats.length; beat++)
        beats[beat] - beats[beat - 1],
    ];
    for (var i = 1; i < gaps.length; i++) {
      expect(gaps[i], lessThan(gaps[i - 1]));
    }
    expect(gaps.first, lessThanOrEqualTo(1));
    expect(gaps.last, greaterThanOrEqualTo(0.6));
  });

  test('a tap inside the window is a hit, outside it is not', () {
    for (final (offset, hit) in [
      (-0.16, false),
      (-0.14, true),
      (0.0, true),
      (0.14, true),
      (0.16, false),
    ]) {
      final run = runAt(beats.first + offset)..tap();
      expect(run.sinceHit, hit ? 0 : isNull, reason: '$offset');
      run.update(0.4);
      expect(run.rope, closeTo(hit ? pull : -pull, 1e-9), reason: '$offset');
    }
  });

  test('a beat without a tap lets the rival pull once', () {
    final run = runAt(beats.first + 0.14);
    expect(run.rope, 0);
    run.update(0.02);
    expect(run.rope, -pull);
    run.update(0.3);
    expect(run.rope, -pull);
  });

  test('all hits give a score of 1, no taps a score of 0', () {
    expect(scoreWith(0), 1);
    expect(play(const []).score, 0);
  });

  test('taps always a little off the window give 0', () {
    expect(scoreWith(-0.2), 0);
    expect(scoreWith(0.2), 0);
  });

  test('the score follows the final place of the rope', () {
    final half = beats.length ~/ 2;
    final run = play(beats.take(half));
    expect(run.score, closeTo(half / beats.length, 1e-9));
    expect(run.score, (run.rope + 1) / 2);
  });

  test('tapping wildly gives next to nothing', () {
    for (final gap in [0.1, 0.15, 0.2, 0.25, 0.3]) {
      final score = play([for (var t = 0.0; t < 30; t += gap) t]).score;
      expect(score, lessThan(0.2), reason: 'every $gap s');
    }
  });

  test('a second tap in time changes nothing, one off the beat costs', () {
    final run = runAt(beats.first)
      ..tap()
      ..update(0.1)
      ..tap();
    expect(run.rope, pull);
    run
      ..update(0.2)
      ..tap();
    expect(run.rope, 0);
  });

  test('taps long before the first beat and after the last do nothing', () {
    final run = runAt(1)..tap();
    expect(run.rope, 0);
    expect(run.sinceMiss, isNull);

    final late = runAt(beats.last + 0.5);
    final rope = late.rope;
    late.tap();
    expect(late.rope, rope);
  });

  test('the approach reaches 1 on each beat and ends after the last', () {
    for (final beat in beats) {
      expect(runAt(beat - 0.001).approach, closeTo(1, 0.01));
    }
    expect(runAt(0).approach, 0);
    expect(runAt(beats.last + 0.1).approach, isNull);
  });

  test('stands still for a second after a pause, deaf to taps', () {
    final run = runAt(beats.first)..rest();
    run
      ..update(0.9)
      ..tap();
    expect((run.time, run.rope), (beats.first, 0));
    run.update(0.2);
    expect(run.time, closeTo(beats.first + 0.1, 1e-9));
    run.tap();
    expect(run.rope, pull);
  });

  test('ends at 30 seconds', () {
    final run = runAt(29.9);
    expect(run.over, isFalse);
    run.update(0.2);
    expect((run.over, run.time), (true, 30));
  });
}
