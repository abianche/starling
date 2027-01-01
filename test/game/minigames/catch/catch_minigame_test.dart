import 'dart:math' as math;
import 'dart:ui' show Canvas, Color, PictureRecorder, Size;

import 'package:flame_riverpod/flame_riverpod.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter/widgets.dart' show GlobalKey;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:starling/domain/pet_state.dart';
import 'package:starling/game/minigames/catch/catch_minigame.dart';
import 'package:starling/game/minigames/catch/catch_run.dart';
import 'package:starling/game/minigames/minigame_colors.dart';
import 'package:starling/game/minigames/minigames.dart';
import 'package:starling/game/starling_game.dart';
import 'package:starling/state/clock.dart';
import 'package:starling/state/minigame_session.dart';
import 'package:starling/state/motion.dart';
import 'package:starling/state/steering.dart';

import '../../../data/fake_save_repository.dart';
import '../../../domain/raised_pet.dart';
import '../../../services/fake_motion.dart';
import '../../../state/fake_clock.dart';

void main() {
  late ProviderContainer container;
  late FakeMotion motion;

  final tester = FlameTester<StarlingGame>(
    StarlingGame.new,
    createGameWidget: (game) => RiverpodAwareGameWidget(
      key: GlobalKey<RiverpodAwareGameWidgetState<StarlingGame>>(),
      game: game,
    ),
    pumpWidget: (gameWidget, tester) async {
      tester.view
        ..physicalSize = const Size(720, 1280)
        ..devicePixelRatio = 2;
      addTearDown(tester.view.reset);

      final now = DateTime(2026, 12, 20, 12);
      container = ProviderContainer.test(
        overrides: [
          clockProvider.overrideWithValue(FakeClock(now).clock),
          ...saveOverrides(loaded: loadedPet(raisedPet, now)),
          motionProvider.overrideWithValue(motion = FakeMotion()),
          minigamesProvider.overrideWithValue({
            Minigame.catchFruit: () => CatchMinigame(random: math.Random(2)),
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

  /// Waits for the game to load, then opens Catch from the menu.
  Future<CatchMinigame> start(StarlingGame game, WidgetTester tester) async {
    await tester.runAsync(game.ready);
    await tester.pump();
    // In real time from the start, which its images need to load.
    await tester.runAsync(() async {
      session()
        ..openMenu()
        ..start(Minigame.catchFruit);
      await tester.pump();
      await game.ready();
      // Registers the game's listener.
      await tester.pump();
    });
    return game.descendants().whereType<CatchMinigame>().single;
  }

  /// Runs the game until [drop] has landed, leaning so that it lands in the
  /// basket.
  void catchDrop(StarlingGame game, CatchMinigame minigame, Drop drop) {
    motion.lean((drop.x - 90) / 74 * 20);
    while (minigame.run.time < drop.landsAt) {
      game.update(1 / 60);
    }
  }

  tester.testGameWidget(
    'catching a fruit raises the score and hitting a rock lowers it',
    verify: (game, tester) async {
      final minigame = await start(game, tester);
      final run = minigame.run;
      motion.lean(0);

      expect(run.score, 0);
      final rock = run.drops.indexWhere((drop) => drop.kind == DropKind.rock);
      expect(rock, greaterThan(0), reason: 'the seed starts with fruit');
      for (final fruit in run.drops.take(rock)) {
        final before = run.score;
        catchDrop(game, minigame, fruit);
        expect(run.score, greaterThan(before));
      }
      final before = run.score;
      catchDrop(game, minigame, run.drops[rock]);
      expect(run.score, lessThan(before));
    },
  );

  tester.testGameWidget(
    'tilting moves the basket, from the angle at the start',
    verify: (game, tester) async {
      final run = (await start(game, tester)).run;

      motion.lean(15);
      game.update(1);
      expect(run.basketX, 90);

      motion.lean(25);
      game.update(1);
      expect(run.basketX, greaterThan(100));

      motion.lean(5);
      game.update(1);
      expect(run.basketX, lessThan(80));
    },
  );

  tester.testGameWidget(
    'the buttons move the basket, and a pause lets go of them',
    verify: (game, tester) async {
      final run = (await start(game, tester)).run;
      final steering = container.read(steeringProvider.notifier);

      steering.press(Steer.left);
      game.update(0.25);
      final left = run.basketX;
      expect(left, lessThan(60));

      steering
        ..release(Steer.left)
        ..press(Steer.right);
      game.update(0.1);
      final right = run.basketX;
      expect(right, greaterThan(left));

      session().pause();
      await tester.pump();
      session().resume();
      await tester.pump();
      game.update(0.5);
      expect(run.basketX, right);
    },
  );

  for (final (systemBar, inset) in [(0.0, 0), (48.0, 24)]) {
    tester.testGameWidget(
      'draws the play area above a system bar of $systemBar',
      verify: (game, tester) async {
        await start(game, tester);
        // In physical pixels, two to a logical one.
        tester.view.padding = FakeViewPadding(bottom: systemBar * 2);
        await tester.pump();

        final recorder = PictureRecorder();
        // One pixel per game pixel, from two logical ones.
        game.render(Canvas(recorder)..scale(0.5));
        final pixels = (await tester.runAsync(() async {
          final image = await recorder.endRecording().toImage(180, 320);
          return image.toByteData();
        }))!;
        Color at(int x, int y) {
          final i = (y * 180 + x) * 4;
          return Color.fromARGB(
            pixels.getUint8(i + 3),
            pixels.getUint8(i),
            pixels.getUint8(i + 1),
            pixels.getUint8(i + 2),
          );
        }

        // The bright edge of the grass.
        const edge = Color(0xFF86CC7E);
        final top = CatchRun.groundY.toInt() - 4 - inset;
        expect(at(2, top - 1), isNot(edge));
        expect(at(2, top), edge);
        expect(at(2, 319), orchardGrass);
        // The basket, in the middle, moves along with the ground. Beside it is
        // only the hill behind.
        final rim = CatchRun.rimY.toInt() - inset;
        expect(at(90, rim + 4), isNot(at(70, rim + 4)));
        expect(at(90, rim - 4), at(70, rim - 4));
      },
    );
  }

  tester.testGameWidget(
    'ends at 45 seconds and reports its score',
    verify: (game, tester) async {
      final minigame = await start(game, tester);
      motion.lean(0);
      catchDrop(
        game,
        minigame,
        minigame.run.drops.firstWhere((drop) => drop.kind != DropKind.rock),
      );

      game.update(44.9 - minigame.run.time);
      expect(container.read(minigameSessionProvider), isA<MinigamePlaying>());

      game.update(0.2);
      final results = container.read(minigameSessionProvider);
      expect(results, isA<MinigameResults>());
      expect((results! as MinigameResults).score, minigame.run.score);

      await tester.pump();
      expect(game.descendants().whereType<CatchMinigame>(), isEmpty);
      expect((motion.sensorUsed, motion.screenOn), (false, false));
    },
  );

  tester.testGameWidget(
    'a pause frees the sensor and the screen, and measures the angle anew',
    verify: (game, tester) async {
      final run = (await start(game, tester)).run;
      expect((motion.sensorUsed, motion.screenOn), (true, true));
      motion.lean(0);

      session().pause();
      await tester.pump();
      expect((motion.sensorUsed, motion.screenOn), (false, false));

      session().resume();
      await tester.pump();
      expect((motion.sensorUsed, motion.screenOn), (true, true));
      motion.lean(20);
      game.update(1);
      expect(run.basketX, 90);
    },
  );

  tester.testGameWidget(
    'leaving frees the sensor and the screen',
    verify: (game, tester) async {
      await start(game, tester);
      session().close();
      await tester.pump();
      expect((motion.sensorUsed, motion.screenOn), (false, false));
    },
  );
}
