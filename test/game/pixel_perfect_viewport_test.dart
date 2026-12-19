import 'package:flame/extensions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:starling/game/pixel_perfect_viewport.dart';

void main() {
  final resolution = Vector2(180, 320);

  int scaleFor(double width, double height, double dpr) => pixelScale(
    canvasSize: Vector2(width, height),
    resolution: resolution,
    devicePixelRatio: dpr,
  );

  group('pixelScale', () {
    test('uses the exact factor when the screen is a multiple', () {
      // 1080×1920 at 3x.
      expect(scaleFor(360, 640, 3), 6);
    });

    test('rounds down to the largest whole factor that fits', () {
      // 1170×2532 at 3x: width allows 6.5, so 6.
      expect(scaleFor(390, 844, 3), 6);
    });

    test('counts physical pixels, not logical ones', () {
      // 1080×2400 at 2.625x: logical width allows only 2.28,
      // physical width allows exactly 6.
      expect(scaleFor(1080 / 2.625, 2400 / 2.625, 2.625), 6);
    });

    test('is limited by the tighter side on wide screens', () {
      // A 1280×720 desktop window at 1x: height allows 2.25.
      expect(scaleFor(1280, 720, 1), 2);
    });

    test('never goes below 1 on tiny screens', () {
      expect(scaleFor(100, 100, 1), 1);
    });
  });
}
