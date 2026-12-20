import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:starling/ui/pixel/pixel_theme.dart';

/// Loads the bundled pixel font for every test, so layout tests measure the
/// real glyphs instead of the test font's squares.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await (FontLoader(
    PixelText.fontFamily,
  )..addFont(rootBundle.load('assets/fonts/PixelifySans.ttf'))).load();
  await testMain();
}
