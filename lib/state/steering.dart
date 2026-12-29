import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'minigame_session.dart';

/// A way to move with the on-screen controls of a minigame.
enum Steer { left, right }

/// The way the player is steering a minigame with its on-screen controls, or
/// null while none is held.
final steeringProvider = NotifierProvider<Steering, Steer?>(Steering.new);

/// Follows the controls being held. With several, the last one pressed counts.
class Steering extends Notifier<Steer?> {
  final List<Steer> _held = [];

  @override
  Steer? build() {
    // Lets go of everything when a run starts, pauses or ends: the controls
    // are gone by then, and never hear the finger lift.
    ref.watch(minigameSessionProvider);
    _held.clear();
    return null;
  }

  void press(Steer steer) {
    _held
      ..remove(steer)
      ..add(steer);
    state = _held.last;
  }

  void release(Steer steer) {
    _held.remove(steer);
    state = _held.lastOrNull;
  }
}
