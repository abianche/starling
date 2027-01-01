import 'dart:math' as math;
import 'dart:ui' show Color, Offset, Size;

import 'package:flame_riverpod/flame_riverpod.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter/widgets.dart' show GlobalKey;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:starling/domain/pet_state.dart';
import 'package:starling/game/minigames/minigames.dart';
import 'package:starling/game/minigames/tug_of_war/tug_of_war_minigame.dart';
import 'package:starling/game/minigames/tug_of_war/tug_of_war_run.dart';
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
            Minigame.tugOfWar: () => TugOfWarMinigame(random: math.Random(2)),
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

  /// Waits for the game to load, then opens Tug of War from the menu.
  Future<TugOfWarRun> start(StarlingGame game, WidgetTester tester) async {
    await tester.runAsync(game.ready);
    await tester.pump();
    // In real time from the start, which its images need to load.
    await tester.runAsync(() async {
      session()
        ..openMenu()
        ..start(Minigame.tugOfWar);
      await tester.pump();
      await game.ready();
      // Registers the game's listener.
      await tester.pump();
    });
    return game.descendants().whereType<TugOfWarMinigame>().single.run;
  }

  /// Taps [at], in game pixels, then waits past Flame's tap recogniser
  /// countdown.
  Future<void> tap(WidgetTester tester, Offset at) async {
    await tester.tapAt(at * 2);
    await tester.pump(const Duration(milliseconds: 50));
  }

  tester.testGameWidget(
    'a tap anywhere on the beat pulls the rope',
    verify: (game, tester) async {
      final run = await start(game, tester);
      final beats = TugOfWarRun.beats;
      for (final (beat, at) in const [
        (0, Offset(90, 236)),
        (1, Offset(5, 100)),
        (2, Offset(175, 315)),
      ]) {
        game.update(beats[beat] - run.time);
        await tap(tester, at);
        expect(run.rope, closeTo((beat + 1) / beats.length, 1e-9));
      }
    },
  );

  tester.testGameWidget(
    'reports the score at the end and goes back to the room',
    verify: (game, tester) async {
      final run = await start(game, tester);
      game.update(TugOfWarRun.beats.first - run.time);
      await tap(tester, const Offset(90, 236));

      game.update(TugOfWarRun.length);
      final results = container.read(minigameSessionProvider);
      expect(results, isA<MinigameResults>());
      expect(
        (results! as MinigameResults).score,
        closeTo(1 / TugOfWarRun.beats.length, 1e-9),
      );

      await tester.pump();
      expect(game.descendants().whereType<TugOfWarMinigame>(), isEmpty);
    },
  );

  tester.testGameWidget(
    "a run leaves no rival in the game's image cache",
    verify: (game, tester) async {
      Set<String> creatures() => {
        for (final key in game.images.keys)
          if (key.startsWith('creature/')) key,
      };
      await tester.runAsync(game.ready);
      final before = creatures();
      expect(before, isNotEmpty);

      for (var i = 0; i < 2; i++) {
        await start(game, tester);
        expect(creatures(), before);
        session().close();
        await tester.pump();
      }
      expect(tester.takeException(), isNull);
    },
  );

  tester.testGameWidget(
    'waits a second after a pause',
    verify: (game, tester) async {
      final run = await start(game, tester);
      session().pause();
      await tester.pump();
      session().resume();
      await tester.pump();

      final time = run.time;
      game.update(0.9);
      expect(run.time, time);
      game.update(0.5);
      expect(run.time, greaterThan(time));
    },
  );

  tester.testGameWidget(
    'draws the drum at rest, on the beat and hit, with the ring closing in',
    verify: (game, tester) async {
      final run = await start(game, tester);
      const rest = Color(0xFF2A6583);
      const onBeat = Color(0xFFF7C948);
      const hit = Color(0xFF5FB36A);
      const ring = Color(0xFFFFFFFF);

      /// The drum's skin, and how far from its edge the ring is.
      Future<(Color, int)> drum() async {
        final at = await drawFrame(tester, game);
        // The ring is white just inside its outer edge, 28 to 64 pixels out.
        final ringAt = [
          for (var size = 0; size <= 36; size++)
            if (at(90 + 28 + size - 2, 236) == ring) size,
        ];
        // Beside the middle, which a hit covers with a sparkle.
        return (at(98, 236), ringAt.last);
      }

      final beat = TugOfWarRun.beats.first;
      game.update(beat - 0.75 - run.time);
      final (early, far) = await drum();
      game.update(beat - 0.25 - run.time);
      final (later, near) = await drum();
      expect((early, later), (rest, rest));
      expect(near, lessThan(far));

      game.update(beat - run.time);
      expect(await drum(), (onBeat, 0));
      run.tap();
      expect(await drum(), (hit, 0));
    },
  );
}
