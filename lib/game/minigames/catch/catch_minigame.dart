import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';

import '../../../services/motion.dart';
import '../../../state/minigame_session.dart';
import '../../../state/motion.dart';
import '../../../state/steering.dart';
import '../minigame_component.dart';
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

  late final Motion _motion;
  StreamSubscription<Gravity>? _readings;
  Tilt _tilt = Tilt();

  @override
  Future<void> onLoad() async {
    final images = findGame()!.images;
    Future<Sprite> load(String name) =>
        Sprite.load('items/$name.png', images: images);
    _drops = {
      DropKind.apple: await load('apple'),
      DropKind.pear: await load('pear'),
      DropKind.rock: await load('pebble'),
    };
    _basket = await load('basket');
    _sparkle = await load('sparkle');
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

  static final _sky = Paint()..color = const Color(0xFFBFE6FA);
  static final _grass = Paint()..color = const Color(0xFF5FB36A);
  static final _ink = Paint()..color = const Color(0xFF1E1633);
  static final _timeLeft = Paint()..color = const Color(0xFFF7C948);

  /// The sideways steps of the basket after a rock, in whole game pixels, and
  /// how long each one lasts in seconds.
  static const _shake = [-2, 2, -2, 2, -1, 1];
  static const _shakeStepTime = 0.05;

  static const _sparkleTime = 0.25;

  @override
  void render(Canvas canvas) {
    canvas.drawRect(size.toRect(), _sky);
    // Above a system bar, like the buttons, so they never cover the play.
    final lift = bottomInset;
    canvas
      ..save()
      ..translate(0, -lift);
    canvas.drawRect(
      Rect.fromLTRB(0, CatchRun.groundY - 4, width, height + lift),
      _grass,
    );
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
    canvas.restore();
    _drawTimeLeft(canvas);
  }

  /// Draws [sprite] centred on ([x], [y]), moved to the nearest whole game
  /// pixel.
  void _draw(Canvas canvas, Sprite sprite, double x, double y) => sprite.render(
    canvas,
    position: (Vector2(x, y) - sprite.srcSize / 2)..round(),
  );

  /// A bar in the top left corner that empties as the time runs out.
  void _drawTimeLeft(Canvas canvas) {
    const frame = Rect.fromLTWH(6, 8, 92, 8);
    final left = 1 - run.time / CatchRun.length;
    canvas.drawRect(frame, _ink);
    canvas.drawRect(
      Rect.fromLTWH(
        frame.left + 1,
        frame.top + 1,
        ((frame.width - 2) * left).roundToDouble(),
        frame.height - 2,
      ),
      _timeLeft,
    );
  }
}
