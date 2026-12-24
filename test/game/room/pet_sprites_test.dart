import 'package:flame/cache.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:starling/art/creature.dart';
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
