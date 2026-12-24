import 'package:flame/components.dart';
import 'package:flame/extensions.dart';
import 'package:flame/game.dart';
import 'package:flame_riverpod/flame_riverpod.dart';
import 'package:flutter/widgets.dart' show WidgetsBinding;

import 'pixel_grid.dart';
import 'pixel_perfect_viewport.dart';
import 'room/room_component.dart';

/// Route names for [StarlingGame.router].
abstract final class Routes {
  static const room = 'room';
}

/// Overlay names for [StarlingGame.overlays].
abstract final class Overlays {
  static const needBars = 'needBars';
  static const careButtons = 'careButtons';
  static const eggHint = 'eggHint';
  static const debugPanel = 'debugPanel';
  static const reminderOffer = 'reminderOffer';
  static const awayNote = 'awayNote';
  static const evolution = 'evolution';
  static const naming = 'naming';
}

/// The Flame game: a fixed 180×320 portrait world shown at whole-number
/// scale, with one route per scene (the room, later each minigame).
///
/// Components reach app state through Riverpod; show it with
/// `RiverpodAwareGameWidget`.
class StarlingGame extends FlameGame with RiverpodGameMixin {
  StarlingGame()
    : super(
        camera: CameraComponent(
          viewport: PixelPerfectViewport(
            resolution: resolution,
            devicePixelRatio: _devicePixelRatio,
          ),
        )..viewfinder.anchor = Anchor.topLeft,
      );

  /// The game's logical size in game pixels.
  static final Vector2 resolution = gameResolution.toVector2();

  late final RouterComponent router;

  static double _devicePixelRatio() =>
      WidgetsBinding.instance.platformDispatcher.implicitView!.devicePixelRatio;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    router = RouterComponent(
      initialRoute: Routes.room,
      routes: {Routes.room: Route(() => RoomComponent(size: resolution))},
    );
    await world.add(router);
  }
}
