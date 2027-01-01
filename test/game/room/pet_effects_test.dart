import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:starling/art/pixels.dart';
import 'package:starling/game/room/pet_effects.dart';
import 'package:starling/game/room/pet_sprites.dart';

/// Records where images are drawn.
class _RecordingCanvas extends Fake implements Canvas {
  final drawn = <Rect>[];

  @override
  void drawImageRect(Image image, Rect src, Rect dst, Paint paint) =>
      drawn.add(dst);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the "z"s rise one after the other, on whole pixels', () async {
    // As big as the exported "z".
    final sprite = Sprite(
      await gridImage([
        for (var y = 0; y < 7; y++) [for (var x = 0; x < 7; x++) ink],
      ]),
    );
    final zs = SleepingZs(sprite, position: Vector2.zero());
    List<Rect> drawn() {
      final canvas = _RecordingCanvas();
      zs.render(canvas);
      return canvas.drawn;
    }

    expect(drawn(), [const Rect.fromLTWH(0, 0, 7, 7)]);

    var before = drawn();
    var highest = 0.0;
    var restarts = 0;
    for (var i = 0; i < 200; i++) {
      zs.update(0.05);
      final now = drawn();
      for (final (z, rect) in now.indexed) {
        expect(rect.left, rect.left.roundToDouble());
        expect(rect.top, rect.top.roundToDouble());
        if (rect.top < highest) highest = rect.top;
        // Each one only goes up, until it starts again from the pet.
        if (z < before.length && rect.top > before[z].top) {
          expect(rect.topLeft, Offset.zero);
          restarts++;
        }
      }
      if (now.length == 2) expect(now[0].overlaps(now[1]), isFalse);
      before = now;
    }
    expect(before, hasLength(2));
    expect(highest, lessThan(-14));
    expect(restarts, greaterThan(2));
  });

  test('slower "z"s take as many times longer', () async {
    final sprite = Sprite(
      await gridImage([
        [ink],
      ]),
    );
    List<Rect> after(double seconds, {double slowness = 1}) {
      final canvas = _RecordingCanvas();
      SleepingZs(sprite, position: Vector2.zero(), slowness: slowness)
        ..update(seconds)
        ..render(canvas);
      return canvas.drawn;
    }

    expect(after(3, slowness: 1.5), after(2));
    expect(after(3, slowness: 1.5), isNot(after(3)));
  });
}
