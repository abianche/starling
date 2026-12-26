import 'dart:async';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flame/cache.dart';
import 'package:flame/components.dart';

import '../../art/creature.dart';
import '../../art/egg.dart';
import '../../art/pixels.dart';
import '../../domain/genome.dart';
import 'pet_look.dart';

/// The sprite of [genome] as [form] for every look, the egg included, with a
/// golden halo around the creature if [glow].
///
/// Each one is drawn the first time it's asked for, then kept in [images].
Future<Map<PetLook, Sprite>> petSprites(
  Images images,
  Genome genome,
  CreatureForm form, {
  bool glow = false,
}) async => {
  for (final look in PetLook.values)
    look: Sprite(
      await images.fetchOrGenerate(
        look == PetLook.egg
            ? 'egg/${genome.palette.name}'
            : 'creature/$genome/${form.name}/${look.name}${glow ? '/glow' : ''}',
        () => gridImage(drawPet(genome, form, look, glow: glow)),
      ),
    ),
};

/// The pixels of [genome] as [form] with [look], and a golden halo if [glow].
Grid drawPet(
  Genome genome,
  CreatureForm form,
  PetLook look, {
  bool glow = false,
}) {
  Grid draw(Expression expression) => creature(
    genome: genome,
    form: form,
    expression: expression,
    glow: glow,
  );
  return switch (look) {
    PetLook.egg => egg(genome.palette),
    PetLook.idle => draw(Expression.idle),
    PetLook.happy => draw(Expression.happy),
    PetLook.sad => draw(Expression.sad),
    PetLook.asleep => draw(Expression.asleep),
    PetLook.sick => draw(Expression.sick),
  };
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
