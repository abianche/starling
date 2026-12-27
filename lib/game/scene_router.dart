import 'package:flame/extensions.dart';
import 'package:flame/game.dart';
import 'package:flame_riverpod/flame_riverpod.dart';

import '../domain/pet_state.dart';
import '../state/minigame_session.dart';
import 'minigames/minigame_component.dart';
import 'pixel_grid.dart';
import 'room/room_component.dart';

/// Route names for [SceneRouter].
abstract final class Routes {
  static const room = 'room';

  static String minigame(Minigame game) => 'minigame-${game.name}';
}

/// Switches between the room and the minigames, one route each, following
/// [minigameSessionProvider].
class SceneRouter extends RouterComponent with RiverpodComponentMixin {
  SceneRouter({
    required Map<Minigame, MinigameComponent Function()> Function() minigames,
  }) : super(
         initialRoute: Routes.room,
         routes: {
           Routes.room: Route(
             () => RoomComponent(size: gameResolution.toVector2()),
           ),
           for (final game in Minigame.values)
             Routes.minigame(game): Route(
               () => minigames()[game]!(),
               // Each run starts from scratch.
               maintainState: false,
             ),
         },
       );

  @override
  void onMount() {
    addToGameWidgetBuild(
      () => ref.listen(minigameSessionProvider, (_, session) => _show(session)),
    );
    super.onMount();
  }

  void _show(MinigameSession? session) {
    if (session case MinigamePlaying(:final game, :final paused)) {
      pushNamed(Routes.minigame(game));
      // The route's own time, not the engine's: Flame restarts the engine by
      // itself when the app is shown again.
      currentRoute.timeScale = paused ? 0 : 1;
    } else {
      popUntilNamed(Routes.room);
    }
  }
}
