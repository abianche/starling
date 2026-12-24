import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:starling/art/creature.dart';
import 'package:starling/art/pixels.dart';
import 'package:starling/game/room/pet_look.dart';
import 'package:starling/game/room/pet_sprites.dart';

import '../../tool/sprites/png.dart';

void main() {
  test('the drawn creature and egg match the exported PNGs', () async {
    for (final form in CreatureForm.values) {
      for (final look in PetLook.values) {
        final path = look == PetLook.egg
            ? 'egg'
            : 'adult_${form.name}_${look.name}';
        final png = File(
          'assets/images/creatures/$path.png',
        ).readAsBytesSync();
        final grid = drawPet(form, look);
        expect(rgbaBytes(grid), decodePng(png).rgba, reason: path);

        // The same again as the engine holds them.
        final codec = await instantiateImageCodec(png);
        final loaded = (await codec.getNextFrame()).image;
        final drawn = await gridImage(grid);
        expect(
          (await drawn.toByteData())!.buffer.asUint8List(),
          (await loaded.toByteData())!.buffer.asUint8List(),
          reason: '$path in the engine',
        );
      }
    }
  });
}
