import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:starling/game/minigames/memory_song/memory_song_run.dart';

const _frame = 1 / 60;

void main() {
  MemorySongRun newRun([int seed = 1]) => MemorySongRun(math.Random(seed));

  void waitForTurn(MemorySongRun run) {
    while (run.phase != SongPhase.repeating && !run.over) {
      run.update(_frame);
    }
  }

  /// Waits for the player's turn, then repeats the whole round at once.
  void playRound(MemorySongRun run) {
    waitForTurn(run);
    run.sequence.forEach(run.press);
  }

  SongKey wrongKey(MemorySongRun run) =>
      SongKey.values.firstWhere((key) => key != run.sequence[run.repeated]);

  test('the sequence grows by one note each round, keeping the others', () {
    final run = newRun();
    var before = <SongKey>[];
    for (var round = 1; round <= 10; round++) {
      waitForTurn(run);
      expect(run.sequence, hasLength(round));
      expect(run.sequence.take(round - 1), before);
      before = run.sequence;
      playRound(run);
      expect(run.rounds, round);
    }
  });

  test('a seed always gives the same sequence, using every key', () {
    List<SongKey> song(int seed) {
      final run = newRun(seed);
      for (var round = 0; round < 10; round++) {
        playRound(run);
      }
      return run.sequence;
    }

    expect(song(3), song(3));
    expect(
      {for (var seed = 0; seed < 5; seed++) ...song(seed)},
      {
        ...SongKey.values,
      },
    );
  });

  test('lights the sequence one key at a time, dark between two notes', () {
    final run = newRun();
    for (var round = 0; round < 8; round++) {
      playRound(run);
    }
    while (run.phase != SongPhase.singing) {
      run.update(_frame);
    }
    final shown = <SongKey>[];
    SongKey? last;
    while (run.phase == SongPhase.singing) {
      final lit = run.lit;
      if (lit != null && lit != last) {
        expect(last, isNull, reason: 'dark before each note');
        shown.add(lit);
      }
      last = lit;
      run.update(_frame);
    }
    expect(shown, run.sequence);
  });

  test('a wrong key ends the run with the score of the rounds done', () {
    for (final (rounds, score) in [(0, 0.0), (1, 0.125), (4, 0.5), (8, 1.0)]) {
      final run = newRun();
      for (var round = 0; round < rounds; round++) {
        playRound(run);
      }
      waitForTurn(run);
      final right = run.sequence.first;
      run.press(wrongKey(run));

      expect(run.phase, SongPhase.mistaken);
      expect(run.lit, right, reason: 'shows the key it was');
      expect(run.over, isFalse, reason: 'long enough to see it');
      run
        ..press(right)
        ..update(1.3);
      expect(run.over, isTrue);
      expect(run.score, score);
    }
  });

  test('a mistake late in a round does not count that round', () {
    final run = newRun();
    playRound(run);
    waitForTurn(run);
    run
      ..press(run.sequence.first)
      ..press(wrongKey(run));
    expect(run.score, 1 / 8);
  });

  test('more than 8 rounds still score 1', () {
    final run = newRun();
    for (var round = 0; round < 9; round++) {
      playRound(run);
    }
    expect(run.over, isFalse);
    expect(run.score, 1);
  });

  test('ends at 60 seconds, keeping the rounds done', () {
    final run = newRun();
    playRound(run);
    waitForTurn(run);
    run.update(59.9 - run.time);
    expect(run.over, isFalse);
    run.update(0.2);
    expect(run.over, isTrue);
    expect(run.time, MemorySongRun.length);
    expect(run.score, 1 / 8);
  });

  test('a player who takes 0.8 seconds a key can reach the full score', () {
    final run = newRun();
    while (run.rounds < MemorySongRun.fullScoreRounds) {
      waitForTurn(run);
      for (final key in run.sequence) {
        run
          ..update(0.8)
          ..press(key);
      }
      expect(run.over, isFalse);
    }
    expect(run.score, 1);
  });

  test('keys do nothing while the creature sings or cheers', () {
    final run = newRun()..update(0.5);
    expect(run.phase, SongPhase.singing);
    SongKey.values.forEach(run.press);
    expect((run.phase, run.repeated), (SongPhase.singing, 0));

    playRound(run);
    expect(run.phase, SongPhase.cheering);
    SongKey.values.forEach(run.press);
    expect((run.phase, run.rounds), (SongPhase.cheering, 1));
  });

  test('singing again starts the same round over', () {
    final run = newRun();
    playRound(run);
    waitForTurn(run);
    final song = run.sequence;
    run
      ..press(song.first)
      ..singAgain();
    expect((run.phase, run.repeated), (SongPhase.singing, 0));
    expect(run.sequence, song);
    playRound(run);
    expect(run.rounds, 2);
  });

  test('singing again does not undo a mistake', () {
    final run = newRun();
    waitForTurn(run);
    run
      ..press(wrongKey(run))
      ..singAgain();
    expect(run.phase, SongPhase.mistaken);
  });
}
