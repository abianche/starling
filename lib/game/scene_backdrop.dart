import 'dart:typed_data';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/extensions.dart';
import 'package:flame_riverpod/flame_riverpod.dart';

import '../state/minigame_session.dart';

/// Fills the whole screen behind the game, so what is around it belongs to the
/// scene: the edges of the room's picture stretched outwards, or black for a
/// minigame.
class SceneBackdrop extends Component with HasGameReference<RiverpodGameMixin> {
  SceneBackdrop() : super(priority: -1);

  static final _identity = Float64List.fromList(const [
    1, 0, 0, 0, //
    0, 1, 0, 0,
    0, 0, 1, 0,
    0, 0, 0, 1,
  ]);

  final _black = Paint()..color = const Color(0xFF000000);

  /// Null until the room is loaded.
  Paint? _room;

  /// Called by the room once it's ready to be shown with its [picture], so the
  /// two appear together.
  void showRoom(Image picture) => _room = Paint()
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
    final screen = game.canvasSize.toRect();
    if (game.ref.read(minigameSessionProvider) is MinigamePlaying) {
      canvas.drawRect(screen, _black);
      return;
    }
    final room = _room;
    if (room == null) return;
    // On the game's own grid, so the edges line up with the room.
    final origin = game.camera.viewport.position.toOffset();
    final pixel = game.camera.viewfinder.zoom;
    canvas
      ..save()
      ..translate(origin.dx, origin.dy)
      ..scale(pixel)
      ..drawRect(-origin / pixel & screen.size / pixel, room)
      ..restore();
  }
}
