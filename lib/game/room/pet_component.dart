import 'dart:async';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame_riverpod/flame_riverpod.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../art/animation.dart' show Gesture, elderSlowness;
import '../../art/creature.dart';
import '../../domain/care.dart';
import '../../domain/genome.dart';
import '../../domain/pet_state.dart';
import '../../state/evolution_moment.dart';
import '../../state/pet.dart';
import 'idle_gestures.dart';
import 'pet_effects.dart';
import 'pet_form.dart';
import 'pet_look.dart';
import 'pet_sprites.dart';

/// What the pet's sprites are drawn from.
typedef _Outfit = ({Genome genome, CreatureForm form, bool elder});

/// One step of the evolution animation: what to show for each look, and for how
/// many seconds.
typedef _GrowthStep = (Map<PetLook, SpriteAnimation> animations, double time);

/// The pet in the room. Plays the animation of its genome and form for the
/// [PetLook] from [petProvider] and cuddles it when tapped, which it answers
/// with a heart and a happy face; a tapped egg is warmed and wobbles. An idle
/// pet makes a [Gesture] now and then.
///
/// A pet that grew into a stage the player hasn't seen keeps its old form until
/// [evolutionMomentProvider] starts the moment, then flickers into the new one.
class PetComponent extends SpriteAnimationGroupComponent<PetLook>
    with
        RiverpodComponentMixin,
        TapCallbacks,
        HasGameReference<RiverpodGameMixin> {
  PetComponent({super.position}) : super(anchor: Anchor.center);

  /// The outfit being shown, or drawn to be shown next.
  late _Outfit _outfit;

  /// The sideways steps of a wobble in whole game pixels, so the egg stays on
  /// the pixel grid, and how long each one lasts in seconds.
  static const _wobbleSteps = [-2, 0, 2, 0, -1, 0, 1, 0];
  static const _wobbleStepTime = 0.05;

  late final double _restX = x;

  /// Seconds since the wobble started; null while still.
  double? _wobble;

  /// The animations of the outfit that is worn: one per look, and the gestures
  /// that take the place of the idle one for a moment.
  Map<PetLook, SpriteAnimation> _looks = const {};
  Map<Gesture, SpriteAnimation> _gestures = const {};

  late final IdleGestures _idleGestures;

  /// Whether a gesture is being played.
  bool _gesturing = false;

  late final Sprite _heartSprite, _zSprite;

  /// The heart of the cuddle the pet is reacting to; null when there is none.
  CuddleHeart? _heart;

  /// The "z"s over the pet; null while it's awake.
  SleepingZs? _zs;

  /// The stage the evolution animation being drawn or played leads to; null
  /// when there is none.
  LifeStage? _growingTo;

  /// The steps left of the evolution animation, and the seconds spent in the
  /// first of them.
  List<_GrowthStep> _growthSteps = const [];
  double _growthTime = 0;

  @override
  Future<void> onLoad() async {
    _heartSprite = await game.loadSprite('items/heart.png');
    _zSprite = await game.loadSprite('items/z.png');
    // [ref] works only once mounted; the game's own already does.
    _idleGestures = IdleGestures(game.ref.read(gestureRandomProvider));
    final pet = game.ref.read(petProvider);
    await _wear(_outfitOf(pet));
    current = PetLook.of(pet);
  }

  @override
  void onMount() {
    // Registered before super.onMount, which subscribes them. `listen` rather
    // than `watch`, so a change doesn't rebuild the whole GameWidget.
    addToGameWidgetBuild(() {
      ref
        ..listen(
          petProvider.select(PetLook.of),
          (_, _) => _showLook(),
        )
        ..listen(
          petProvider.select(
            (pet) => (pet.genome, pet.stage, pet.seenStage, pet.line, pet.form),
          ),
          (_, _) => _refresh(),
        )
        ..listen(evolutionMomentProvider, (_, _) => _refresh());
    });
    super.onMount();
    // The pet may have changed while its sprites were drawn.
    _refresh();
  }

  EvolutionPhase? get _phase => game.ref.read(evolutionMomentProvider);

  /// What [pet] wears: its new form only once it was seen growing into it.
  _Outfit _outfitOf(PetState pet) {
    final old = pet.grewUnseen && _phase != EvolutionPhase.announced;
    return _outfitIn(pet, old ? pet.seenStage : pet.stage);
  }

  static _Outfit _outfitIn(PetState pet, LifeStage stage) => (
    genome: pet.genome,
    form: petForm(pet, stage),
    elder: stage == LifeStage.elder,
  );

  /// Brings what is shown in line with the pet and the evolution moment.
  void _refresh() {
    final pet = ref.read(petProvider);
    // The pet is checked too: a new egg can be heard of here before the moment
    // it ends.
    final growing = pet.grewUnseen && _phase == EvolutionPhase.growing;
    if (!growing) {
      _growingTo = null;
      _growthSteps = const [];
    }
    final outfit = _outfitOf(pet);
    if (outfit != _outfit) unawaited(_wear(outfit));
    // Starts over if the pet grows again meanwhile.
    if (growing && _growingTo != pet.stage) unawaited(_grow(pet));
    _showLook();
  }

  /// Shows the pet's look, or its happy face during a cuddle unless it's sick,
  /// and the "z"s while it sleeps. Falling asleep, growing or a new egg ends
  /// the cuddle.
  void _showLook() {
    final look = PetLook.of(ref.read(petProvider));
    final growing = _growingTo != null;
    if (growing || look == PetLook.asleep || look == PetLook.egg) {
      _heart?.removeFromParent();
      _heart = null;
    }
    final shown = _heart != null && look != PetLook.sick ? PetLook.happy : look;
    if (shown != PetLook.idle || growing) _stopGesture();
    current = shown;

    if (look == PetLook.asleep && !growing) {
      if (_zs == null) {
        add(
          _zs = SleepingZs(
            _zSprite,
            position: _besideHead,
            slowness: _outfit.elder ? elderSlowness : 1,
          ),
        );
      }
    } else {
      _zs?.removeFromParent();
      _zs = null;
    }
  }

  /// Where the heart and the "z"s start, up and to the right of the face.
  Vector2 get _besideHead {
    final scale = _outfit.form.scale;
    return Vector2(
      (frameMargin + 32 + 15 * scale).roundToDouble(),
      (frameMargin + 61 - 47 * scale).roundToDouble(),
    );
  }

  /// Plays the reaction to a cuddle, once: more cuddles meanwhile don't start
  /// it over.
  void _react() {
    if (_heart != null) return;
    add(
      _heart = CuddleHeart(
        _heartSprite,
        position: _besideHead,
        onDone: () {
          _heart = null;
          _showLook();
        },
      ),
    );
    _showLook();
  }

  /// Shows the pet in [outfit], once its frames are drawn.
  Future<void> _wear(_Outfit outfit) async {
    _outfit = outfit;
    final looks = await _animations(outfit);
    final gestures = await petGestures(
      game.images,
      outfit.genome,
      outfit.form,
      elder: outfit.elder,
    );
    // Another pet or form may have come in the meantime.
    if (_outfit != outfit || _growthSteps.isNotEmpty) return;
    _gesturing = false;
    _gestures = gestures;
    animations = _looks = looks;
  }

  /// Ends the gesture being played and starts a new breath; does nothing
  /// without one.
  void _stopGesture() {
    if (!_gesturing) return;
    _gesturing = false;
    animations = _looks;
  }

  /// Plays a gesture when one is due. It waits for an idle pet to have breathed
  /// in, as gestures are drawn standing straight.
  void _playGestures(double dt) {
    if (_gesturing) {
      if (animationTicker!.done()) _stopGesture();
      return;
    }
    // The gestures of a new outfit may still be being drawn.
    if (current != PetLook.idle ||
        _growingTo != null ||
        animation != _looks[PetLook.idle]) {
      return;
    }
    final line = ref.read(petProvider).line;
    _idleGestures.update(_outfit.elder ? dt / elderSlowness : dt, line);
    if (animationTicker!.currentIndex != 0) return;
    final gesture = _idleGestures.take(line);
    if (gesture == null) return;
    _gesturing = true;
    animations = {..._looks, PetLook.idle: _gestures[gesture]!};
  }

  /// Plays the evolution animation from the form [pet] was last seen in to its own,
  /// once its sprites are drawn.
  Future<void> _grow(PetState pet) async {
    _growingTo = pet.stage;
    final to = _outfitIn(pet, pet.stage);
    final before = await _glowing(_outfitIn(pet, pet.seenStage));
    final after = await _glowing(to);
    final grown = await _animations(to);
    // The pet may have grown again, or a new egg replaced it, in the meantime.
    if (_growingTo != pet.stage) return;
    _growthTime = 0;
    // Under three changes back and forth a second, so it's safe for players
    // sensitive to flashes.
    _growthSteps = [
      (before, 0.5),
      (after, 0.25),
      (before, 0.25),
      (after, 0.25),
      (before, 0.25),
      (after, 0.5),
      // A look at the new form before it's announced.
      (grown, 0.6),
    ];
    animations = before;
  }

  Future<Map<PetLook, SpriteAnimation>> _animations(_Outfit outfit) =>
      petAnimations(
        game.images,
        outfit.genome,
        outfit.form,
        elder: outfit.elder,
      );

  /// The pet in [outfit] in its golden halo, standing still.
  Future<Map<PetLook, SpriteAnimation>> _glowing(_Outfit outfit) async {
    final sprites = await petSprites(
      game.images,
      outfit.genome,
      outfit.form,
      elder: outfit.elder,
      glow: true,
    );
    return sprites.map((look, sprite) => MapEntry(look, still(sprite)));
  }

  void _playGrowth(double dt) {
    if (_growthSteps.isEmpty) return;
    _growthTime += dt;
    while (_growthTime >= _growthSteps.first.$2) {
      _growthTime -= _growthSteps.first.$2;
      if (_growthSteps.length == 1) {
        _growthSteps = const [];
        ref.read(evolutionMomentProvider.notifier).announce();
        return;
      }
      _growthSteps = _growthSteps.sublist(1);
      animations = _growthSteps.first.$1;
    }
  }

  @override
  void onTapUp(TapUpEvent event) {
    if (_phase == EvolutionPhase.growing) return;
    final notifier = ref.read(petProvider.notifier);
    if (ref.read(petProvider).isEgg) {
      _wobble = 0;
      notifier.warm();
    } else if (notifier.care(CareAction.cuddle) is CareDone) {
      _react();
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    _playGrowth(dt);
    _playGestures(dt);
    final wobble = _wobble;
    if (wobble == null) return;
    final step = wobble ~/ _wobbleStepTime;
    final done = step >= _wobbleSteps.length;
    x = _restX + (done ? 0 : _wobbleSteps[step]);
    _wobble = done ? null : wobble + dt;
  }
}
