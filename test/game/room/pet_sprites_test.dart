import 'package:flame/cache.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:starling/art/animation.dart';
import 'package:starling/art/creature.dart';
import 'package:starling/art/egg.dart';
import 'package:starling/art/pixels.dart';
import 'package:starling/domain/genome.dart';
import 'package:starling/game/room/pet_look.dart';
import 'package:starling/game/room/pet_sprites.dart';

import '../../art/genomes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every look is its own 64×64 sprite', () async {
    final sprites = await petSprites(Images(), plainGenome, CreatureForm.sage);

    expect(sprites.keys, PetLook.values);
    final pixels = <String>{};
    for (final sprite in sprites.values) {
      expect((sprite.image.width, sprite.image.height), (64, 64));
      pixels.add('${(await sprite.image.toByteData())!.buffer.asUint8List()}');
    }
    expect(pixels, hasLength(PetLook.values.length));
  });

  test('each look is drawn with its own expression', () {
    const expressions = {
      PetLook.idle: Expression.idle,
      PetLook.happy: Expression.happy,
      PetLook.sad: Expression.sad,
      PetLook.asleep: Expression.asleep,
      PetLook.sick: Expression.sick,
    };
    for (final MapEntry(key: look, value: expression) in expressions.entries) {
      expect(
        drawPet(plainGenome, CreatureForm.sage, look),
        creature(
          genome: plainGenome,
          form: CreatureForm.sage,
          expression: expression,
        ),
        reason: look.name,
      );
    }
    expect(
      drawPet(plainGenome, CreatureForm.sage, PetLook.egg),
      egg(plainGenome.palette),
    );
  });

  test('every look has its animation, and the egg its still sprite', () async {
    final images = Images();
    final drawn = await petAnimations(images, plainGenome, CreatureForm.sage);

    expect(drawn.keys, PetLook.values);
    for (final MapEntry(key: look, value: animation) in drawn.entries) {
      expect(
        [for (final frame in animation.frames) frame.stepTime],
        look == PetLook.egg
            ? [double.infinity]
            : [for (final (_, _, time) in animations[look.expression]!) time],
        reason: look.name,
      );
    }

    final again = await petAnimations(images, plainGenome, CreatureForm.sage);
    for (final look in PetLook.values) {
      expect(
        again[look]!.frames.first.sprite.image,
        same(drawn[look]!.frames.first.sprite.image),
      );
    }
  });

  test('every gesture plays once, more slowly for an Elder', () async {
    for (final elder in [false, true]) {
      final drawn = await petGestures(
        Images(),
        plainGenome,
        CreatureForm.sage,
        elder: elder,
      );
      expect(drawn.keys, Gesture.values);
      for (final MapEntry(key: gesture, value: animation) in drawn.entries) {
        expect(animation.loop, isFalse);
        expect(
          [for (final frame in animation.frames) frame.stepTime],
          [
            for (final (_, _, time) in gesture.frames)
              elder ? time * elderSlowness : time,
          ],
          reason: gesture.name,
        );
      }
    }
  });

  test('an Elder has sprites of its own and moves more slowly', () async {
    final images = Images();
    final adult = await petAnimations(images, plainGenome, CreatureForm.sage);
    final elder = await petAnimations(
      images,
      plainGenome,
      CreatureForm.sage,
      elder: true,
    );

    for (final look in PetLook.values.where((look) => look != PetLook.egg)) {
      final (old, young) = (elder[look]!.frames, adult[look]!.frames);
      expect(old.first.sprite.image, isNot(same(young.first.sprite.image)));
      for (final (i, frame) in old.indexed) {
        expect(frame.stepTime, moreOrLessEquals(young[i].stepTime * 1.5));
      }
    }
  });

  test('a sprite is drawn once, then reused', () async {
    final images = Images();
    final first = await petSprites(images, plainGenome, CreatureForm.sage);
    final second = await petSprites(images, plainGenome, CreatureForm.sage);
    final other = await petSprites(images, plainGenome, CreatureForm.lumen);

    final recoloured = await petSprites(
      images,
      plainGenome.copyWith(palette: PaletteGene.sky),
      CreatureForm.sage,
    );

    for (final look in PetLook.values) {
      expect(recoloured[look]!.image, isNot(same(first[look]!.image)));
      expect(second[look]!.image, same(first[look]!.image));
    }
    expect(other[PetLook.idle]!.image, isNot(same(first[PetLook.idle]!.image)));
  });

  test(
    'an image holds the grid\'s pixels, see-through ones included',
    () async {
      final Grid grid = [
        ['#FF8000', null, '#2B214026'],
      ];
      final data = await (await gridImage(grid)).toByteData();
      // The engine keeps colours multiplied by their alpha: 0x2B × 0x26 / 255.
      expect(data!.buffer.asUint8List(), [
        0xFF, 0x80, 0, 0xFF, //
        0, 0, 0, 0,
        6, 5, 10, 0x26,
      ]);
    },
  );
}
