import 'package:flutter_test/flutter_test.dart';
import 'package:starling/art/egg.dart';

import 'fingerprint.dart';

void main() {
  test('the egg keeps its exact pixels', () {
    // Taken from a sprite that matched the PNG the game used to ship.
    expect(fingerprint(egg()), '26ad0dea');
  });
}
