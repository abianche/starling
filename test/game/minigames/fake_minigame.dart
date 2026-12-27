import 'package:starling/game/minigames/minigame_component.dart';

/// A minigame that only counts the time it ran; the test finishes it.
class FakeMinigame extends MinigameComponent {
  /// Seconds of game time since it started.
  double played = 0;

  @override
  void update(double dt) {
    super.update(dt);
    played += dt;
  }
}
