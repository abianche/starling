import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/cache.dart';
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/sprite.dart';
import 'package:flame_riverpod/flame_riverpod.dart';

import '../../../art/creature.dart';
import '../../../domain/genome.dart';
import '../../../domain/pet_state.dart';
import '../../../domain/seeded_random.dart';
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
  late final Sprite _ropePicture;
  late final Sprite _knot;
  late final Sprite _flag;
  late final Sprite _drum;
  late final Sprite _drumOnBeat;
  late final Sprite _drumHit;

  /// The ring in every size from the drum's up, a game pixel apart.
  late final List<Sprite> _rings;

  @override
  late final Sprite scenery;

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
    Future<Sprite> load(String name) =>
        Sprite.load('$name.png', images: game.images);
    _sparkle = await load('items/sparkle');
    scenery = await load('minigames/tug_field');
    _ropePicture = await load('minigames/tug_rope');
    _knot = await load('minigames/tug_knot');
    _flag = await load('minigames/tug_flag');
    _drum = await load('minigames/tug_drum');
    _drumOnBeat = await load('minigames/tug_drum_beat');
    _drumHit = await load('minigames/tug_drum_hit');
    final sheet = SpriteSheet(
      image: await game.images.load('minigames/tug_rings.png'),
      srcSize: Vector2.all(_ringSize),
    );
    _rings = [
      for (var i = 0; i <= _ringTravel; i++) sheet.getSpriteById(i),
    ];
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

  /// Where the creatures stand, and the middle of the rope.
  static const _feetY = 148.0;
  static const _ropeY = 135.5;

  /// The creatures' centres with the rope in the middle.
  static const _petX = 38.0;
  static const _rivalX = 142.0;

  /// How far the creatures and the flag move from the middle to an end. The
  /// flag's three marks are part of the field's picture.
  static const _creatureTravel = 6.0;
  static const _flagTravel = 20.0;

  /// The lean back of whoever has just pulled.
  static const _tug = 2.0;
  static const _tugTime = 0.2;

  static const _drumY = 236.0;

  /// How far outside the drum the ring starts to close in on it, and the size
  /// of its picture.
  static const _ringTravel = 36;
  static const _ringSize = 128.0;

  /// How long the drum shows a hit, and the sideways steps it takes after a miss
  /// in whole game pixels.
  static const _hitTime = 0.25;
  static const _shake = [-2, 2, -2, 2, -1, 1];
  static const _shakeStepTime = 0.05;

  @override
  void render(Canvas canvas) {
    _drawTug(canvas);
    _drawDrum(canvas);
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
    _draw(canvas, _flag, flagX, _ropeY + 2);
  }

  /// Draws [sprite] centred on ([x], [y]), moved to the nearest whole game
  /// pixel.
  void _draw(Canvas canvas, Sprite sprite, double x, double y) => sprite.render(
    canvas,
    position: (Vector2(x, y) - sprite.srcSize / 2)..round(),
  );

  void _drawCreature(Canvas canvas, Sprite sprite, double x) => sprite.render(
    canvas,
    position: Vector2(x - sprite.srcSize.x / 2, _feetY - sprite.srcSize.y),
  );

  /// The rope from [left] to [right], its twists moving along with it, and the
  /// knots it's held by.
  void _drawRope(Canvas canvas, double left, double right) {
    final top = _ropeY - _ropePicture.srcSize.y / 2;
    canvas
      ..save()
      ..clipRect(Rect.fromLTRB(left, top, right, top + _ropePicture.srcSize.y));
    _ropePicture.render(canvas, position: Vector2(left, top));
    canvas.restore();
    _draw(canvas, _knot, left, _ropeY);
    _draw(canvas, _knot, right, _ropeY);
  }

  /// The drum pulses on the beat, and a ring closes in on it to show when that
  /// will be.
  void _drawDrum(Canvas canvas) {
    final hit = _within(run.sinceHit, _hitTime);
    final step = (run.sinceMiss ?? double.infinity) / _shakeStepTime;
    final x = width / 2 + (step < _shake.length ? _shake[step.floor()] : 0);
    _draw(
      canvas,
      hit ? _drumHit : (run.onBeat ? _drumOnBeat : _drum),
      x,
      _drumY,
    );
    if (run.approach case final approach?) {
      final size = ((1 - approach) * _ringTravel).round();
      _draw(canvas, _rings[size], width / 2, _drumY);
    }
    if (hit) _draw(canvas, _sparkle, x, _drumY);
  }
}
