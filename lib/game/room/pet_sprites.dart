import 'dart:async';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flame/cache.dart';
import 'package:flame/components.dart';

import '../../art/animation.dart';
import '../../art/creature.dart';
import '../../art/egg.dart';
import '../../art/pixels.dart';
import '../../domain/genome.dart';
import 'pet_look.dart';

/// The sprite of [genome] as [form] for every look, the egg included, with a
/// golden halo around the creature if [glow]. An [elder] is drawn grown old.
///
/// Each one is drawn the first time it's asked for, then kept in [images].
Future<Map<PetLook, Sprite>> petSprites(
  Images images,
  Genome genome,
  CreatureForm form, {
  bool elder = false,
  bool glow = false,
}) async => {
  for (final look in PetLook.values)
    look: await _sprite(images, genome, form, look, elder: elder, glow: glow),
};

Future<Sprite> _sprite(
  Images images,
  Genome genome,
  CreatureForm form,
  PetLook look, {
  bool elder = false,
  bool glow = false,
}) async => Sprite(
  await images.fetchOrGenerate(
    look == PetLook.egg
        ? 'egg/${genome.palette.name}'
        : 'creature/$genome/${form.name}${elder ? '/elder' : ''}/${look.name}${glow ? '/glow' : ''}',
    () => gridImage(drawPet(genome, form, look, elder: elder, glow: glow)),
  ),
);

/// The animation of [genome] as [form] for every look; the egg's is its still
/// sprite. An [elder] moves more slowly.
///
/// Each frame is drawn the first time it's asked for, then kept in [images].
Future<Map<PetLook, SpriteAnimation>> petAnimations(
  Images images,
  Genome genome,
  CreatureForm form, {
  bool elder = false,
}) async => {
  for (final look in PetLook.values)
    look: switch (look.expression) {
      null => still(await _sprite(images, genome, form, look, elder: elder)),
      final expression => await _animation(
        images,
        genome,
        form,
        animations[expression]!,
        elder: elder,
      ),
    },
};

/// The animation of [genome] as [form] for every gesture, which plays once. An
/// [elder] moves more slowly.
///
/// Each frame is drawn the first time it's asked for, then kept in [images].
Future<Map<Gesture, SpriteAnimation>> petGestures(
  Images images,
  Genome genome,
  CreatureForm form, {
  bool elder = false,
}) async => {
  for (final gesture in Gesture.values)
    gesture: await _animation(
      images,
      genome,
      form,
      gesture.frames,
      elder: elder,
      loop: false,
    ),
};

Future<SpriteAnimation> _animation(
  Images images,
  Genome genome,
  CreatureForm form,
  List<Frame> frames, {
  required bool elder,
  bool loop = true,
}) async => SpriteAnimation([
  for (final (face, pose, time) in frames)
    SpriteAnimationFrame(
      await _frame(images, genome, form, face, pose, elder: elder),
      elder ? time * elderSlowness : time,
    ),
], loop: loop);

Future<Sprite> _frame(
  Images images,
  Genome genome,
  CreatureForm form,
  Expression face,
  Pose pose, {
  required bool elder,
}) async => Sprite(
  await images.fetchOrGenerate(
    'creature/$genome/${form.name}${elder ? '/elder' : ''}/${face.name}/${pose.name}',
    () => gridImage(
      creatureFrame(
        genome: genome,
        form: form,
        expression: face,
        pose: pose,
        elder: elder,
      ),
    ),
  ),
);

/// An animation that only shows [sprite].
SpriteAnimation still(Sprite sprite) =>
    SpriteAnimation.spriteList([sprite], stepTime: double.infinity);

/// The pixels of [genome] as [form] with [look], and a golden halo if [glow].
Grid drawPet(
  Genome genome,
  CreatureForm form,
  PetLook look, {
  bool elder = false,
  bool glow = false,
}) {
  final expression = look.expression;
  return expression == null
      ? egg(genome.palette)
      : creature(
          genome: genome,
          form: form,
          expression: expression,
          elder: elder,
          glow: glow,
        );
}

/// [grid] as an image of the same size.
Future<Image> gridImage(Grid grid) {
  final pixels = _premultiplied(rgbaBytes(grid));
  final image = Completer<Image>();
  decodeImageFromPixels(
    pixels,
    grid[0].length,
    grid.length,
    PixelFormat.rgba8888,
    image.complete,
  );
  return image.future;
}

/// [rgba] with each colour multiplied by its alpha, which is how the engine
/// reads raw pixels.
Uint8List _premultiplied(Uint8List rgba) {
  for (var i = 0; i < rgba.length; i += 4) {
    final alpha = rgba[i + 3];
    for (var c = i; c < i + 3; c++) {
      rgba[c] = (rgba[c] * alpha / 255).round();
    }
  }
  return rgba;
}
