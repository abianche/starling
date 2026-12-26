import 'dart:ui' show Size;

import 'package:flame/game.dart';
import 'package:flame_riverpod/flame_riverpod.dart';
import 'package:flutter/widgets.dart' show GlobalKey;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:starling/game/pixel_perfect_viewport.dart';
import 'package:starling/game/room/room_component.dart';
import 'package:starling/game/scene_router.dart';
import 'package:starling/game/starling_game.dart';

import '../data/fake_save_repository.dart';

void main() {
  // A 1080×2400 phone at 2.625x, so 411.43×914.29 logical pixels.
  const dpr = 2.625;
  final logicalScreen = Vector2(1080 / dpr, 2400 / dpr);

  Future<StarlingGame> pumpGame(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(1080, 2400)
      ..devicePixelRatio = dpr;
    addTearDown(tester.view.reset);

    final game = StarlingGame();
    // Flame loads on real async work, so run it outside the fake clock,
    // as Flame's own test helpers do.
    await tester.runAsync(() async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: saveOverrides(),
          child: RiverpodAwareGameWidget(
            key: GlobalKey<RiverpodAwareGameWidgetState<StarlingGame>>(),
            game: game,
          ),
        ),
      );
      await tester.pump();
      await game.ready();
      // Lets the router's provider subscription register.
      await tester.pump();
    });
    return game;
  }

  testWidgets('loads into the room', (tester) async {
    final game = await pumpGame(tester);

    expect(game.router.currentRoute.name, Routes.room);
    final room = game.router.currentRoute.children
        .whereType<RoomComponent>()
        .single;
    expect(room.size, StarlingGame.resolution);
  });

  testWidgets('shows 180×320 game pixels at 6 physical pixels each', (
    tester,
  ) async {
    final game = await pumpGame(tester);
    final viewport = game.camera.viewport as PixelPerfectViewport;

    expect(game.camera.viewfinder.zoom * dpr, closeTo(6, 1e-3));
    expect(game.camera.visibleWorldRect.size.width, closeTo(180, 1e-3));
    expect(game.camera.visibleWorldRect.size.height, closeTo(320, 1e-3));
    expect(viewport.size.x * dpr, closeTo(1080, 1e-3));
    expect(viewport.size.y * dpr, closeTo(1920, 1e-3));
  });

  testWidgets('centres the game and letterboxes the rest', (tester) async {
    final game = await pumpGame(tester);
    final viewport = game.camera.viewport as PixelPerfectViewport;

    // (2400 - 1920) / 2 = 240 physical pixels above and below.
    expect(viewport.position.x, 0);
    expect(viewport.position.y * dpr, closeTo(240, 1e-3));

    // Screen centre maps to the centre of the room.
    final centre = game.camera.globalToLocal(logicalScreen / 2);
    expect(centre.x, closeTo(90, 1e-3));
    expect(centre.y, closeTo(160, 1e-3));
  });
}
