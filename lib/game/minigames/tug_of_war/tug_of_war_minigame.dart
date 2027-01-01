import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/cache.dart';
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame_riverpod/flame_riverpod.dart';

import '../../../art/creature.dart';
import '../../../domain/genome.dart';
import '../../../domain/seeded_random.dart';
import '../../../domain/pet_state.dart';
import '../../../state/minigame_session.dart';
import '../../../state/pet.dart';
import '../../room/pet_form.dart';
import '../../room/pet_look.dart';
import '../../room/pet_sprites.dart';
import '../minigame_component.dart';
import '../time_bar.dart';
import 'tug_of_war_run.dart';

/// Tug of War: the player taps anywhere in time with a pulse to pull the rope
/// away from a little rival.
class TugOfWarMinigame extends MinigameComponent with TapCallbacks {
  TugOfWarMinigame({math.Random? random}) : _random = random ?? math.Random();

  final TugOfWarRun run = TugOfWarRun();

  /// Picks the rival.
  final math.Random _random;

  late final Map<PetLook, Sprite> _pet;
  late final Map<PetLook, Sprite> _rival;

  /// The rival's own cache, freed with the run: the next one has another rival.
  final Images _rivalImages = Images();

  late final Sprite _sparkle;

  /// The rope as drawn, which follows the run's smoothly.
  double _rope = 0;

  @override
  Future<void> onLoad() async {
    final game = findGame()! as RiverpodGameMixin;
    // [ref] works only once mounted; the game's own already does.
    final pet = game.ref.read(petProvider);
    _pet = await petSprites(
      game.images,
      pet.genome,
      petForm(pet, pet.stage),
      elder: pet.stage == LifeStage.elder,
    );
    _rival = await petSprites(
      _rivalImages,
      _rivalOf(pet.genome),
      CreatureForm.fledgling,
    );
    _sparkle = await Sprite.load('items/sparkle.png', images: game.images);
  }

  /// A random creature of another colour than [pet].
  Genome _rivalOf(Genome pet) {
    final rival = Genome.fromSeed(_random.nextInt(SeededRandom.maxSeed));
    if (rival.palette != pet.palette) return rival;
    const palettes = PaletteGene.values;
    return rival.copyWith(
      palette: palettes[(pet.palette.index + 1) % palettes.length],
    );
  }

  @override
  void onMount() {
    addToGameWidgetBuild(
      () => ref.listen(minigameSessionProvider, (before, now) {
        if (before case MinigamePlaying(paused: true)) {
          if (now case MinigamePlaying(paused: false)) run.rest();
        }
      }),
    );
    super.onMount();
  }

  @override
  void onRemove() {
    _rivalImages.clearCache();
    super.onRemove();
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (run.over) return;
    run.update(dt);
    _rope += (run.rope - _rope) * (1 - math.exp(-_ropeFollow * dt));
    if (run.over) finish(run.score);
  }

  // As the finger lands, not as it lifts: the player taps in a rhythm.
  @override
  void onTapDown(TapDownEvent event) => run.tap();

  /// How quickly the drawn rope follows the run's.
  static const _ropeFollow = 10.0;

  static final _sky = Paint()..color = const Color(0xFFFFE3C2);
  static final _ground = Paint()..color = const Color(0xFFD9A566);
  static final _groundMark = Paint()..color = const Color(0xFFF6D9A8);
  static final _ink = Paint()..color = const Color(0xFF1E1633);
  static final _white = Paint()..color = const Color(0xFFFFFFFF);
  static final _ropeLight = Paint()..color = const Color(0xFFF3E3B8);
  static final _ropeDark = Paint()..color = const Color(0xFFC79A5B);
  static final _flag = Paint()..color = const Color(0xFFE5533D);
  static final _pad = Paint()..color = const Color(0xFF2A6583);
  static final _padOnBeat = Paint()..color = const Color(0xFFF7C948);
  static final _padHit = Paint()..color = const Color(0xFF5FB36A);

  /// The top of the ground, and where the creatures stand.
  static const _groundY = 120.0;
  static const _feetY = 148.0;
  static const _ropeY = 134.0;

  /// The creatures' centres with the rope in the middle.
  static const _petX = 38.0;
  static const _rivalX = 142.0;

  /// How far the creatures and the flag move from the middle to an end.
  static const _creatureTravel = 6.0;
  static const _flagTravel = 22.0;

  /// The lean back of whoever has just pulled.
  static const _tug = 2.0;
  static const _tugTime = 0.2;

  static const _padY = 236.0;
  static const _padRadius = 26;

  /// How far outside the pad the ring starts to close in on it.
  static const _ringTravel = 36;

  /// How long the pad shows a hit, and the sideways steps it takes after a miss
  /// in whole game pixels.
  static const _hitTime = 0.25;
  static const _shake = [-2, 2, -2, 2, -1, 1];
  static const _shakeStepTime = 0.05;

  @override
  void render(Canvas canvas) {
    canvas
      ..drawRect(size.toRect(), _sky)
      ..drawRect(Rect.fromLTRB(0, _groundY, width, height), _ground);
    _drawTug(canvas);
    _drawPad(canvas);
    drawTimeBar(canvas, 1 - run.time / TugOfWarRun.length);
  }

  bool _within(double? since, double time) => since != null && since < time;

  void _drawTug(Canvas canvas) {
    final middle = width / 2;
    // The rope moves left, towards the pet, as the pet wins.
    final shift = (-_rope * _creatureTravel).roundToDouble();
    final petTug = _within(run.sinceHit, _tugTime) ? _tug : 0;
    final rivalTug = _within(run.sinceMiss, _tugTime) ? _tug : 0;
    final petX = _petX + shift - petTug;
    final rivalX = _rivalX + shift + rivalTug;

    // The middle, and the two ends the flag is pulled to.
    for (final (dx, w) in const [
      (-_flagTravel, 2.0),
      (0.0, 4.0),
      (_flagTravel, 2.0),
    ]) {
      canvas.drawRect(
        Rect.fromLTWH(middle + dx - w / 2, _feetY - 6, w, 12),
        _groundMark,
      );
    }

    final look = PetLook.of(ref.read(petProvider));
    _drawCreature(
      canvas,
      _pet[switch (look) {
        PetLook.idle ||
        PetLook.sad when _within(run.sinceHit, _hitTime) => PetLook.happy,
        _ => look,
      }]!,
      petX,
    );
    _drawCreature(
      canvas,
      _rival[run.rope < 0 ? PetLook.happy : PetLook.idle]!,
      rivalX,
    );

    _drawRope(canvas, petX, rivalX);
    final flagX = (middle - _rope * _flagTravel).roundToDouble();
    canvas
      ..drawRect(Rect.fromLTWH(flagX - 4, _ropeY - 2, 8, 14), _ink)
      ..drawRect(Rect.fromLTWH(flagX - 3, _ropeY - 1, 6, 12), _flag);
  }

  void _drawCreature(Canvas canvas, Sprite sprite, double x) => sprite.render(
    canvas,
    position: Vector2(x - sprite.srcSize.x / 2, _feetY - sprite.srcSize.y),
  );

  /// The rope from [left] to [right], with stripes that move along with it.
  void _drawRope(Canvas canvas, double left, double right) {
    canvas
      ..drawRect(
        Rect.fromLTRB(left - 1, _ropeY - 1, right + 1, _ropeY + 4),
        _ink,
      )
      ..drawRect(Rect.fromLTRB(left, _ropeY, right, _ropeY + 3), _ropeLight);
    for (var x = left + 2; x + 2 <= right; x += 5) {
      canvas.drawRect(Rect.fromLTWH(x, _ropeY, 2, 3), _ropeDark);
    }
  }

  /// The pad pulses on the beat, and a ring closes in on it to show when that
  /// will be.
  void _drawPad(Canvas canvas) {
    final hit = _within(run.sinceHit, _hitTime);
    final step = (run.sinceMiss ?? double.infinity) / _shakeStepTime;
    final x = width / 2 + (step < _shake.length ? _shake[step.floor()] : 0);
    final radius = _padRadius + (run.onBeat ? 2 : 0);
    _drawDisc(canvas, x, radius, _ink);
    _drawDisc(canvas, x, radius - 2, run.onBeat || hit ? _white : _ink);
    _drawDisc(
      canvas,
      x,
      radius - 4,
      hit ? _padHit : (run.onBeat ? _padOnBeat : _pad),
    );
    if (run.approach case final approach?) {
      final ring = _padRadius + ((1 - approach) * _ringTravel).round();
      _drawRing(canvas, ring + 2, 5, _ink);
      _drawRing(canvas, ring + 1, 3, _white);
    }
    if (hit) {
      _sparkle.render(
        canvas,
        position: Vector2(x, _padY) - _sparkle.srcSize / 2,
      );
    }
  }

  void _drawDisc(Canvas canvas, double x, int radius, Paint paint) {
    for (var row = -radius; row < radius; row++) {
      final half = _halfWidth(radius, row);
      canvas.drawRect(
        Rect.fromLTWH(x - half, _padY + row, half * 2, 1),
        paint,
      );
    }
  }

  /// A ring around the pad, [thickness] game pixels wide inside [radius].
  void _drawRing(Canvas canvas, int radius, int thickness, Paint paint) {
    final inner = radius - thickness;
    final x = width / 2;
    for (var row = -radius; row < radius; row++) {
      final half = _halfWidth(radius, row);
      final hole = _halfWidth(inner, row);
      canvas
        ..drawRect(
          Rect.fromLTRB(x - half, _padY + row, x - hole, _padY + row + 1),
          paint,
        )
        ..drawRect(
          Rect.fromLTRB(x + hole, _padY + row, x + half, _padY + row + 1),
          paint,
        );
    }
  }

  /// Half the width of a disc's [row], counted from its middle.
  static double _halfWidth(int radius, int row) {
    final fromMiddle = row + 0.5;
    final square = radius * radius - fromMiddle * fromMiddle;
    return square <= 0 ? 0 : math.sqrt(square).roundToDouble();
  }
}
