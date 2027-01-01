import 'package:flame/components.dart';
import 'package:flame/extensions.dart';
import 'package:flame_riverpod/flame_riverpod.dart';
import 'package:flutter/widgets.dart' show MediaQuery;

import '../../state/minigame_session.dart';
import '../pixel_grid.dart';
import '../starling_game.dart';

/// A minigame scene, filling the game. Built anew for each run; its time stops
/// while the run is paused.
///
/// Its background is [scenery], drawn by the game's backdrop, which carries its
/// edges on over the rest of the screen. The top right corner is covered by the
/// button to leave.
abstract class MinigameComponent extends PositionComponent
    with RiverpodComponentMixin {
  MinigameComponent() : super(size: gameResolution.toVector2());

  /// The background, 180×320 game pixels; loaded in [onLoad].
  Sprite? get scenery => null;

  /// How far the scene is moved up, in whole game pixels; the background moves
  /// along.
  double get lift => 0;

  StarlingGame? _game;

  @override
  void onMount() {
    super.onMount();
    final game = _game = findGame()! as StarlingGame;
    if (scenery case final scenery?) {
      game.backdrop.showMinigame(this, scenery.image);
    }
  }

  @override
  void onRemove() {
    _game?.backdrop.hideMinigame(this);
    super.onRemove();
  }

  /// How much of the bottom of the game is under a system bar, in whole game
  /// pixels. The overlays move up by as much.
  double get bottomInset {
    final game = findGame()!;
    // Read without depending on it, which would rebuild the game widget.
    final media = game.buildContext!
        .getInheritedWidgetOfExactType<MediaQuery>()!
        .data;
    final canvas = game.canvasSize.toSize();
    return PixelGrid.fit(
      canvas: canvas,
      devicePixelRatio: media.devicePixelRatio,
    ).insets(canvas: canvas, covered: media.padding).bottom;
  }

  /// Ends the run with [score], from 0 to 1, and goes back to the room. Only
  /// the first call of a run counts, and one after the player left does nothing.
  void finish(double score) {
    // [ref] works only while mounted, and a delayed callback may come later.
    if (!isMounted) return;
    ref.read(minigameSessionProvider.notifier).finish(score);
  }
}
