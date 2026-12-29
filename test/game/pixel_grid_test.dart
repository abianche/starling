import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:starling/game/pixel_grid.dart';

void main() {
  PixelGrid gridFor(double width, double height, double dpr) =>
      PixelGrid.fit(canvas: Size(width, height), devicePixelRatio: dpr);

  group('scale', () {
    test('uses the exact factor when the screen is a multiple', () {
      // 1080×1920 at 3x.
      expect(gridFor(360, 640, 3).scale, 6);
    });

    test('rounds down to the largest whole factor that fits', () {
      // 1170×2532 at 3x: width allows 6.5, so 6.
      expect(gridFor(390, 844, 3).scale, 6);
    });

    test('counts physical pixels, not logical ones', () {
      // 1080×2400 at 2.625x: logical width allows only 2.28,
      // physical width allows exactly 6.
      expect(gridFor(1080 / 2.625, 2400 / 2.625, 2.625).scale, 6);
    });

    test('is limited by the tighter side on wide screens', () {
      // A 1280×720 landscape screen at 1x: height allows 2.25.
      expect(gridFor(1280, 720, 1).scale, 2);
    });

    test('never goes below 1 on tiny screens', () {
      expect(gridFor(100, 100, 1).scale, 1);
    });
  });

  group('insets', () {
    const covered = EdgeInsets.only(top: 24, bottom: 47);

    test('are whole game pixels where the game fills the screen', () {
      const canvas = Size(360, 640);
      expect(
        gridFor(360, 640, 3).insets(canvas: canvas, covered: covered),
        const EdgeInsets.only(top: 12, bottom: 24),
      );
    });

    test('are zero where the letterbox sits under the bars', () {
      const canvas = Size(390, 844);
      expect(
        gridFor(390, 844, 3).insets(canvas: canvas, covered: covered),
        EdgeInsets.zero,
      );
    });
  });

  group('origin', () {
    test('centres the game on a whole physical pixel', () {
      // 1170×2532 at 3x: the game is 1080×1920, 45 and 306 physical pixels in.
      final grid = gridFor(390, 844, 3);
      expect(grid.pixel, 2);
      expect(grid.origin, const Offset(15, 102));
    });

    test('drops the odd physical pixel of the letterbox', () {
      // 1081×1920 at 1x: scale 6, half of the spare pixel is floored.
      final grid = gridFor(1081, 1920, 1);
      expect(grid.origin, Offset.zero);
    });
  });
}
