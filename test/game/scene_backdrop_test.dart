import 'dart:typed_data';
import 'dart:ui';

import 'package:flame_riverpod/flame_riverpod.dart';
import 'package:flutter/widgets.dart' show GlobalKey;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:starling/domain/pet_state.dart';
import 'package:starling/game/minigames/catch/catch_minigame.dart';
import 'package:starling/game/minigames/minigame_colors.dart';
import 'package:starling/game/room/room_colors.dart';
import 'package:starling/game/room/room_component.dart';
import 'package:starling/game/starling_game.dart';
import 'package:starling/state/clock.dart';
import 'package:starling/state/minigame_session.dart';
import 'package:starling/state/motion.dart';

import '../data/fake_save_repository.dart';
import '../domain/raised_pet.dart';
import '../services/fake_motion.dart';
import '../state/fake_clock.dart';

/// What the game draws, by physical pixel; clear where it draws nothing.
class _Frame {
  _Frame(this._bytes, this._width);

  final ByteData _bytes;
  final int _width;

  Color at(int x, int y) {
    final i = (y * _width + x) * 4;
    int channel(int offset) => _bytes.getUint8(i + offset);
    return Color.fromARGB(channel(3), channel(0), channel(1), channel(2));
  }
}

void main() {
  late ProviderContainer container;

  Future<StarlingGame> pump(
    WidgetTester tester,
    Size screen,
    double dpr, {
    PetState? pet,
  }) async {
    tester.view
      ..physicalSize = screen
      ..devicePixelRatio = dpr;
    addTearDown(tester.view.reset);
    final now = DateTime(2026, 12, 20, 12);
    container = ProviderContainer.test(
      overrides: [
        clockProvider.overrideWithValue(FakeClock(now).clock),
        ...saveOverrides(loaded: loadedPet(pet ?? raisedPet, now)),
        motionProvider.overrideWithValue(FakeMotion()),
      ],
    );
    final game = StarlingGame();
    // Flame loads on real async work, so start it outside the fake clock.
    await tester.runAsync(
      () => tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: RiverpodAwareGameWidget(
            key: GlobalKey<RiverpodAwareGameWidgetState<StarlingGame>>(),
            game: game,
          ),
        ),
      ),
    );
    return game;
  }

  Future<void> load(WidgetTester tester, StarlingGame game) async {
    await tester.runAsync(() async {
      await tester.pump();
      await game.ready();
    });
    await tester.pump();
  }

  /// Draws the game as it is now.
  Future<_Frame> draw(WidgetTester tester, StarlingGame game) async {
    final size = tester.view.physicalSize;
    final recorder = PictureRecorder();
    game.render(Canvas(recorder)..scale(tester.view.devicePixelRatio));
    final picture = recorder.endRecording();
    final bytes = await tester.runAsync(() async {
      final image = await picture.toImage(
        size.width.toInt(),
        size.height.toInt(),
      );
      return image.toByteData();
    });
    return _Frame(bytes!, size.width.toInt());
  }

  testWidgets('the wall goes on above the room and the floor below it', (
    tester,
  ) async {
    // The room is 1920 pixels high, with 240 above and below.
    final game = await pump(tester, const Size(1080, 2400), 2.625);
    await load(tester, game);
    final frame = await draw(tester, game);

    expect(frame.at(0, 0), roomWall);
    expect(frame.at(0, 2399), roomFloor);
    for (var x = 0; x < 1080; x++) {
      for (final y in [0, 120, 239]) {
        expect(frame.at(x, y), frame.at(x, 240), reason: '($x, $y)');
      }
      for (final y in [2160, 2280, 2399]) {
        expect(frame.at(x, y), frame.at(x, 2159), reason: '($x, $y)');
      }
    }
  });

  testWidgets('the wall and the floor go on beside the room', (tester) async {
    // The room is 900 pixels wide, with 730 on each side.
    final game = await pump(tester, const Size(2360, 1640), 2);
    await load(tester, game);
    final frame = await draw(tester, game);

    for (var y = 0; y < 1640; y++) {
      for (final x in [0, 729]) {
        expect(frame.at(x, y), frame.at(730, y), reason: '($x, $y)');
      }
      for (final x in [1630, 2359]) {
        expect(frame.at(x, y), frame.at(1629, y), reason: '($x, $y)');
      }
    }
  });

  Future<void> play(
    WidgetTester tester,
    StarlingGame game,
    Minigame minigame,
  ) async {
    // In real time, which its images need to load.
    await tester.runAsync(() async {
      container.read(minigameSessionProvider.notifier)
        ..openMenu()
        ..start(minigame);
      await tester.pump();
      await game.ready();
      await tester.pump();
    });
  }

  for (final (minigame, bottom) in const [
    (Minigame.catchFruit, orchardGrass),
    (Minigame.memorySong, stageFront),
    (Minigame.tugOfWar, fieldSand),
  ]) {
    testWidgets('the background of ${minigame.name} goes on around the game, '
        'until the player is back', (tester) async {
      final game = await pump(tester, const Size(1080, 2400), 2.625);
      await load(tester, game);
      await play(tester, game, minigame);
      var frame = await draw(tester, game);
      for (var x = 0; x < 1080; x++) {
        expect(frame.at(x, 0), frame.at(x, 240), reason: '$x');
        expect(frame.at(x, 2399), bottom, reason: '$x');
        expect(frame.at(x, 2159), bottom, reason: '$x');
      }

      container.read(minigameSessionProvider.notifier).close();
      await tester.pump();
      await tester.pump();
      frame = await draw(tester, game);
      expect(frame.at(0, 0), roomWall);
      expect(frame.at(0, 2399), roomFloor);
    });
  }

  testWidgets('beside a minigame the background moves up with it', (
    tester,
  ) async {
    // An iPad, its home bar over the bottom of the game.
    final game = await pump(tester, const Size(2360, 1640), 2);
    tester.view.padding = const FakeViewPadding(bottom: 60);
    await load(tester, game);
    await play(tester, game, Minigame.catchFruit);
    final lift = game.descendants().whereType<CatchMinigame>().single.lift;
    expect(lift, greaterThan(0));

    final frame = await draw(tester, game);
    for (var y = 0; y < 1640; y++) {
      expect(frame.at(0, y), frame.at(730, y), reason: '$y');
      expect(frame.at(2359, y), frame.at(1629, y), reason: '$y');
    }
  });

  testWidgets('shows nothing of the room before its window is right', (
    tester,
  ) async {
    final game = await pump(
      tester,
      const Size(1080, 2400),
      2.625,
      pet: raisedPet.copyWith(rest: Rest.night),
    );
    RoomComponent? room() =>
        game.descendants().whereType<RoomComponent>().firstOrNull;

    // Every colour of a window pane while the game loads.
    final seen = <Color>{};
    for (var i = 0; i < 200 && !(room()?.isMounted ?? false); i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump();
      if (game.isMounted) seen.add((await draw(tester, game)).at(75, 855));
    }

    expect(room()!.current, RoomTime.night);
    expect(seen, {const Color(0x00000000), const Color(0xFF232E63)});
  });
}
