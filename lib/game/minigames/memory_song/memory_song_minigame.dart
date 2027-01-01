import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame_riverpod/flame_riverpod.dart';

import '../../../domain/pet_state.dart';
import '../../../state/minigame_session.dart';
import '../../../state/pet.dart';
import '../../room/pet_form.dart';
import '../../room/pet_look.dart';
import '../../room/pet_sprites.dart';
import '../minigame_component.dart';
import '../time_bar.dart';
import 'memory_song_run.dart';
import 'song_key_component.dart';

/// Memory Song: the creature sings a sequence on four keys and the player
/// repeats it, one note longer each round.
class MemorySongMinigame extends MinigameComponent {
  MemorySongMinigame({math.Random? random})
    : run = MemorySongRun(random ?? math.Random());

  final MemorySongRun run;

  late final Map<PetLook, Sprite> _pet;
  late final Sprite _note;
  late final Sprite _noteDone;

  @override
  late final Sprite scenery;

  /// How far everything but the time bar is moved up, clear of a system bar.
  @override
  double get lift => _lift;
  double _lift = 0;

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
    Future<Sprite> load(String name) =>
        Sprite.load('minigames/song_$name.png', images: game.images);
    scenery = await load('stage');
    _note = await load('note');
    _noteDone = await load('note_done');
    for (final key in SongKey.values) {
      final column = key.index % 2, row = key.index ~/ 2;
      await add(
        SongKeyComponent(
          key,
          run,
          dark: await load(key.name),
          lit: await load('${key.name}_lit'),
          position: Vector2(10 + column * 84, _keysY + row * 66),
        ),
      );
    }
  }

  @override
  void onMount() {
    addToGameWidgetBuild(
      () => ref.listen(minigameSessionProvider, (before, now) {
        if (before case MinigamePlaying(paused: true)) {
          // Nobody remembers a song through a phone call.
          if (now case MinigamePlaying(paused: false)) run.singAgain();
        }
      }),
    );
    super.onMount();
  }

  @override
  void update(double dt) {
    super.update(dt);
    final lift = bottomInset;
    if (lift != _lift) {
      for (final key in children.whereType<SongKeyComponent>()) {
        key.y += _lift - lift;
      }
      _lift = lift;
    }
    if (run.over) return;
    run.update(dt);
    if (run.over) finish(run.score);
  }

  /// The top of the stage's floor.
  static const _floorY = 136.0;

  /// The top of the first row of keys.
  static const _keysY = 184.0;

  /// How high the creature hops with each note it sings.
  static const _hop = 4.0;

  @override
  void render(Canvas canvas) {
    canvas
      ..save()
      ..translate(0, -_lift);
    _drawPet(canvas);
    if (run.phase != SongPhase.singing) _drawNotes(canvas);
    canvas.restore();
    drawTimeBar(canvas, 1 - run.time / MemorySongRun.length);
  }

  void _drawPet(Canvas canvas) {
    final cheering = run.phase == SongPhase.cheering;
    final look = PetLook.of(ref.read(petProvider));
    final sprite =
        _pet[switch (look) {
          PetLook.idle || PetLook.sad when cheering => PetLook.happy,
          _ => look,
        }]!;
    final singing = run.phase == SongPhase.singing && run.lit != null;
    final hop = cheering || singing ? _hop : 0;
    sprite.render(
      canvas,
      position: Vector2(
        (width - sprite.srcSize.x) / 2,
        _floorY + 20 - sprite.srcSize.y - hop,
      ),
    );
  }

  /// A sign for each note of the round, green once repeated. They show only
  /// after the song, so they also tell the player it's their turn.
  void _drawNotes(Canvas canvas) {
    const step = 10.0, y = 166.0;
    final notes = run.sequence.length;
    final left = ((width - notes * step) / 2).floorToDouble();
    for (var note = 0; note < notes; note++) {
      (note < run.repeated ? _noteDone : _note).render(
        canvas,
        position: Vector2(left + note * step, y),
      );
    }
  }
}
