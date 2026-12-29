import 'package:flame/components.dart';
import 'package:flame/extensions.dart';
import 'package:flame_riverpod/flame_riverpod.dart';

import '../../state/minigame_session.dart';
import '../pixel_grid.dart';

/// A minigame scene, filling the game. Built anew for each run; its time stops
/// while the run is paused.
///
/// The top right corner is covered by the button to leave.
abstract class MinigameComponent extends PositionComponent
    with RiverpodComponentMixin {
  MinigameComponent() : super(size: gameResolution.toVector2());

  /// Ends the run with [score], from 0 to 1, and goes back to the room. Only
  /// the first call of a run counts, and one after the player left does nothing.
  void finish(double score) {
    // [ref] works only while mounted, and a delayed callback may come later.
    if (!isMounted) return;
    ref.read(minigameSessionProvider.notifier).finish(score);
  }
}
