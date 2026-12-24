import 'package:flutter_test/flutter_test.dart';
import 'package:starling/art/pixels.dart';

void main() {
  test('contrast runs from 1 to 21, whichever colour comes first', () {
    expect(contrast('#336699', '#336699'), 1);
    expect(contrast('#000000', '#FFFFFF'), closeTo(21, 0.001));
    expect(contrast('#FFFFFF', '#000000'), closeTo(21, 0.001));
  });

  test('rgbaBytes gives four bytes per pixel, row by row', () {
    expect(
      rgbaBytes([
        ['#FF0080', null],
        ['#2B214026', '#FFFFFF'],
      ]),
      [
        0xFF,
        0,
        0x80,
        0xFF,
        0,
        0,
        0,
        0,
        0x2B,
        0x21,
        0x40,
        0x26,
        ...List.filled(4, 0xFF),
      ],
    );
  });
}
