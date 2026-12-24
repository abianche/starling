import 'dart:async';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flame/cache.dart';
import 'package:flame/components.dart';

import '../../art/creature.dart';
import '../../art/egg.dart';
import '../../art/pixels.dart';
import 'pet_look.dart';

/// The sprite of [form] for every look, the egg included.
///
/// Each one is drawn the first time it's asked for, then kept in [images].
Future<Map<PetLook, Sprite>> petSprites(
  Images images,
  CreatureForm form,
) async => {
  for (final look in PetLook.values)
    look: Sprite(
      await images.fetchOrGenerate(
        look == PetLook.egg ? 'egg' : 'creature/${form.name}/${look.name}',
        () => gridImage(drawPet(form, look)),
      ),
    ),
};

/// The pixels of [form] with [look].
Grid drawPet(CreatureForm form, PetLook look) => switch (look) {
  PetLook.egg => egg(),
  PetLook.idle => form.draw(Expression.idle),
  PetLook.happy => form.draw(Expression.happy),
  PetLook.sad => form.draw(Expression.sad),
  PetLook.asleep => form.draw(Expression.asleep),
  PetLook.sick => form.draw(Expression.sick),
};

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
