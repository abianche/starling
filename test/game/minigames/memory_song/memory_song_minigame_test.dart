import 'dart:math' as math;
import 'dart:ui' show Color, Offset, Size;

import 'package:flame_riverpod/flame_riverpod.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter/widgets.dart' show GlobalKey;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:starling/domain/pet_state.dart';
import 'package:starling/game/minigames/memory_song/memory_song_minigame.dart';
import 'package:starling/game/minigames/memory_song/memory_song_run.dart';
import 'package:starling/game/minigames/memory_song/song_key_component.dart';
import 'package:starling/game/minigames/minigames.dart';
import 'package:starling/game/starling_game.dart';
import 'package:starling/state/clock.dart';
import 'package:starling/state/minigame_session.dart';

import '../../../data/fake_save_repository.dart';
import '../../../domain/raised_pet.dart';
import '../../../state/fake_clock.dart';
import '../frame.dart';

void main() {
  late ProviderContainer container;

  final tester = FlameTester<StarlingGame>(
    StarlingGame.new,
    createGameWidget: (game) => RiverpodAwareGameWidget(
      key: GlobalKey<RiverpodAwareGameWidgetState<StarlingGame>>(),
      game: game,
    ),
    pumpWidget: (gameWidget, tester) async {
      // Exactly the game's grid at 2 logical pixels per game pixel.
      tester.view
        ..physicalSize = const Size(720, 1280)
        ..devicePixelRatio = 2;
      addTearDown(tester.view.reset);

      final now = DateTime(2026, 12, 20, 12);
      container = ProviderContainer.test(
        overrides: [
          clockProvider.overrideWithValue(FakeClock(now).clock),
          ...saveOverrides(loaded: loadedPet(raisedPet, now)),
          minigamesProvider.overrideWithValue({
            Minigame.memorySong: () =>
                MemorySongMinigame(random: math.Random(2)),
          }),
        ],
      );
      await tester.pumpWidget(
        UncontrolledProviderScope(container: container, child: gameWidget),
      );
    },
  );

  MinigameSessionNotifier session() =>
      container.read(minigameSessionProvider.notifier);

  /// Waits for the game to load, then opens Memory Song from the menu.
  Future<MemorySongRun> start(StarlingGame game, WidgetTester tester) async {
    await tester.runAsync(game.ready);
    await tester.pump();
    // In real time from the start, which its images need to load.
    await tester.runAsync(() async {
      session()
        ..openMenu()
        ..start(Minigame.memorySong);
      await tester.pump();
      await game.ready();
      // Registers the game's listener.
      await tester.pump();
    });
    return game.descendants().whereType<MemorySongMinigame>().single.run;
  }

  void waitForTurn(StarlingGame game, MemorySongRun run) {
    while (run.phase != SongPhase.repeating) {
      game.update(1 / 60);
    }
  }

  /// Taps the middle of [key] on the screen.
  Future<void> tap(
    StarlingGame game,
    WidgetTester tester,
    SongKey key,
  ) async {
    final component = game
        .descendants()
        .whereType<SongKeyComponent>()
        .singleWhere(
          (component) => component.songKey == key,
        );
    final centre = component.absoluteCenter;
    await tester.tapAt(Offset(centre.x, centre.y) * 2);
    // Past Flame's tap recogniser countdown.
    await tester.pump(const Duration(milliseconds: 50));
  }

  tester.testGameWidget(
    'tapping the keys that were sung adds a note',
    verify: (game, tester) async {
      final run = await start(game, tester);
      for (var round = 1; round <= 3; round++) {
        waitForTurn(game, run);
        expect(run.sequence, hasLength(round));
        for (final key in run.sequence) {
          await tap(game, tester, key);
        }
        expect(run.rounds, round);
      }
    },
  );

  tester.testGameWidget(
    'a wrong key ends the game and reports its score',
    verify: (game, tester) async {
      final run = await start(game, tester);
      waitForTurn(game, run);
      await tap(game, tester, run.sequence.single);
      waitForTurn(game, run);
      await tap(
        game,
        tester,
        SongKey.values.firstWhere((key) => key != run.sequence.first),
      );
      expect(container.read(minigameSessionProvider), isA<MinigamePlaying>());

      game.update(1.3);
      final results = container.read(minigameSessionProvider);
      expect(results, isA<MinigameResults>());
      expect((results! as MinigameResults).score, 1 / 8);

      await tester.pump();
      expect(game.descendants().whereType<MemorySongMinigame>(), isEmpty);
    },
  );

  tester.testGameWidget(
    'the keys stay above a system bar and can be tapped there',
    verify: (game, tester) async {
      final run = await start(game, tester);
      // In physical pixels: 24 game pixels.
      tester.view.padding = const FakeViewPadding(bottom: 96);
      await tester.pump();
      waitForTurn(game, run);

      final keys = game.descendants().whereType<SongKeyComponent>();
      for (final key in keys) {
        expect(
          key.absolutePosition.y + key.height,
          lessThanOrEqualTo(320 - 24),
        );
      }
      await tap(game, tester, run.sequence.single);
      expect(run.rounds, 1);

      tester.view.padding = FakeViewPadding.zero;
      await tester.pump();
      game.update(1 / 60);
      expect(keys.first.y, 184);
    },
  );

  tester.testGameWidget(
    'the round is sung again after a pause',
    verify: (game, tester) async {
      final run = await start(game, tester);
      waitForTurn(game, run);

      session().pause();
      await tester.pump();
      expect(run.phase, SongPhase.repeating);
      session().resume();
      await tester.pump();
      expect(run.phase, SongPhase.singing);
      expect(run.sequence, hasLength(1));
    },
  );

  tester.testGameWidget(
    'only the key that sounds is drawn lit',
    verify: (game, tester) async {
      final run = await start(game, tester);
      final keys = game.descendants().whereType<SongKeyComponent>().toList();

      Future<Set<SongKey>> litKeys() async {
        final at = await drawFrame(tester, game);
        return {
          for (final key in keys)
            // A lit key has a white edge.
            if (at(key.x.toInt() + 2, key.y.toInt() + 20) ==
                const Color(0xFFFFFFFF))
              key.songKey,
        };
      }

      expect(run.lit, isNull);
      expect(await litKeys(), isEmpty);
      while (run.lit == null) {
        game.update(0.05);
      }
      expect(await litKeys(), {run.sequence.first});

      waitForTurn(game, run);
      expect(await litKeys(), isEmpty);

      // A wrong key shows the right one instead.
      final right = run.sequence.first;
      run.press(SongKey.values.firstWhere((key) => key != right));
      expect(await litKeys(), {right});
    },
  );
}
