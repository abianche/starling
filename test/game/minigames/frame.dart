import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:starling/game/starling_game.dart';

/// Draws [game] as it is now, on a view of 360×640 logical pixels, and gives
/// the colour of each game pixel.
Future<Color Function(int x, int y)> drawFrame(
  WidgetTester tester,
  StarlingGame game,
) async {
  final recorder = PictureRecorder();
  // One pixel per game pixel, from two logical ones.
  game.render(Canvas(recorder)..scale(0.5));
  final pixels = (await tester.runAsync(() async {
    final image = await recorder.endRecording().toImage(180, 320);
    return image.toByteData();
  }))!;
  return (x, y) {
    final i = (y * 180 + x) * 4;
    return Color.fromARGB(
      pixels.getUint8(i + 3),
      pixels.getUint8(i),
      pixels.getUint8(i + 1),
      pixels.getUint8(i + 2),
    );
  };
}
