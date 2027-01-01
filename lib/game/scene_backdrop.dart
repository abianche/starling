import 'dart:typed_data';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/extensions.dart';
import 'package:flame_riverpod/flame_riverpod.dart';

import '../state/minigame_session.dart';
import 'minigames/minigame_component.dart';

/// Fills the whole screen behind the game with the scene's picture, its edges
/// stretched outwards, so what is around the game belongs to the scene.
class SceneBackdrop extends Component with HasGameReference<RiverpodGameMixin> {
  SceneBackdrop() : super(priority: -1);

  static final _identity = Float64List.fromList(const [
    1, 0, 0, 0, //
    0, 1, 0, 0,
    0, 0, 1, 0,
    0, 0, 0, 1,
  ]);

  /// Null until the room is loaded.
  Paint? _room;

  /// The run being shown and its background.
  (MinigameComponent, Paint)? _minigame;

  /// Called by the room with its [picture] once it's ready to be shown, so the
  /// two appear together, and when the picture changes.
  void showRoom(Image picture) {
    _room?.shader?.dispose();
    _room = _stretched(picture);
  }

  /// Called by a [minigame] with its [picture] once it's ready to be shown.
  void showMinigame(MinigameComponent minigame, Image picture) {
    _minigame?.$2.shader?.dispose();
    _minigame = (minigame, _stretched(picture));
  }

  /// Called by a [minigame] that is gone.
  void hideMinigame(MinigameComponent minigame) {
    if (_minigame?.$1 != minigame) return;
    _minigame?.$2.shader?.dispose();
    _minigame = null;
  }

  static Paint _stretched(Image picture) => Paint()
    ..isAntiAlias = false
    ..shader = ImageShader(
      picture,
      TileMode.clamp,
      TileMode.clamp,
      _identity,
      filterQuality: FilterQuality.none,
    );

  @override
  void render(Canvas canvas) {
    final playing = game.ref.read(minigameSessionProvider) is MinigamePlaying;
    // The room's picture stays until the minigame is loaded.
    final (paint, lift) = switch (_minigame) {
      (final minigame, final paint) when playing => (paint, minigame.lift),
      _ => (_room, 0.0),
    };
    if (paint == null) return;
    // On the game's own grid, so the edges line up with the game.
    final pixel = game.camera.viewfinder.zoom;
    final origin =
        game.camera.viewport.position.toOffset() - Offset(0, lift * pixel);
    final screen = game.canvasSize.toRect();
    canvas
      ..save()
      ..translate(origin.dx, origin.dy)
      ..scale(pixel)
      ..drawRect(-origin / pixel & screen.size / pixel, paint)
      ..restore();
  }
}
