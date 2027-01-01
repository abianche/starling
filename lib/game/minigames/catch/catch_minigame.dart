import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import '../../../services/motion.dart';
import '../../../state/minigame_session.dart';
import '../../../state/motion.dart';
import '../../../state/steering.dart';
import '../minigame_component.dart';
import '../time_bar.dart';
import 'catch_run.dart';
import 'tilt.dart';

/// Catch: the player leans the device, or holds on-screen buttons, to move a
/// basket under falling fruit and away from rocks.
class CatchMinigame extends MinigameComponent {
  CatchMinigame({math.Random? random})
    : run = CatchRun(random ?? math.Random());

  final CatchRun run;

  late final Map<DropKind, Sprite> _drops;
  late final Sprite _basket;
  late final Sprite _sparkle;
  late final Sprite _leaves;

  @override
  late final Sprite scenery;

  /// Above a system bar, like the buttons, so they never cover the play.
  @override
  double get lift => bottomInset;

  late final Motion _motion;
  StreamSubscription<Gravity>? _readings;
  Tilt _tilt = Tilt();

  @override
  Future<void> onLoad() async {
    final images = findGame()!.images;
    Future<Sprite> load(String name) =>
        Sprite.load('$name.png', images: images);
    _drops = {
      DropKind.apple: await load('items/apple'),
      DropKind.pear: await load('items/pear'),
      DropKind.rock: await load('items/pebble'),
    };
    _basket = await load('items/basket');
    _sparkle = await load('items/sparkle');
    scenery = await load('minigames/catch_orchard');
    _leaves = await load('minigames/catch_leaves');
  }

  @override
  void onMount() {
    addToGameWidgetBuild(
      () =>
          ref.listen(minigameSessionProvider, (_, session) => _follow(session)),
    );
    super.onMount();
    _motion = ref.read(motionProvider);
    _follow(ref.read(minigameSessionProvider));
  }

  @override
  void onRemove() {
    _stop();
    super.onRemove();
  }

  /// Reads the sensor and keeps the screen on only while the game is played.
  void _follow(MinigameSession? session) => switch (session) {
    MinigamePlaying(paused: false) => _play(),
    _ => _stop(),
  };

  void _play() {
    if (_readings != null) return;
    // The player may hold the device another way after a pause.
    _tilt = Tilt();
    run.tiltRestarted();
    _readings = _motion.gravity.listen((gravity) => _tilt.add(gravity));
    unawaited(_motion.keepScreenOn(true));
  }

  void _stop() {
    if (_readings == null) return;
    unawaited(_readings?.cancel());
    _readings = null;
    unawaited(_motion.keepScreenOn(false));
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (run.over) return;
    run.update(
      dt,
      _tilt.angle,
      steer: switch (ref.read(steeringProvider)) {
        Steer.left => -1,
        Steer.right => 1,
        null => 0,
      },
    );
    if (run.over) finish(run.score);
  }

  /// The sideways steps of the basket after a rock, in whole game pixels, and
  /// how long each one lasts in seconds.
  static const _shake = [-2, 2, -2, 2, -1, 1];
  static const _shakeStepTime = 0.05;

  static const _sparkleTime = 0.25;

  @override
  void render(Canvas canvas) {
    canvas
      ..save()
      ..translate(0, -lift);
    for (final drop in run.falling) {
      _draw(canvas, _drops[drop.kind]!, drop.x, drop.yAt(run.time));
    }
    final step = (run.sinceHit ?? double.infinity) / _shakeStepTime;
    final shake = step < _shake.length ? _shake[step.floor()] : 0;
    final basketX = run.basketX + shake;
    _draw(canvas, _basket, basketX, CatchRun.rimY + _basket.srcSize.y / 2 - 2);
    if ((run.sinceCatch ?? double.infinity) < _sparkleTime) {
      _draw(canvas, _sparkle, basketX, CatchRun.rimY - 8);
    }
    // The background has them too; here they cover what falls, so it comes out
    // from behind them.
    _leaves.render(canvas);
    canvas.restore();
    drawTimeBar(canvas, 1 - run.time / CatchRun.length);
  }

  /// Draws [sprite] centred on ([x], [y]), moved to the nearest whole game
  /// pixel.
  void _draw(Canvas canvas, Sprite sprite, double x, double y) => sprite.render(
    canvas,
    position: (Vector2(x, y) - sprite.srcSize / 2)..round(),
  );
}
