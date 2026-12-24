import 'package:starling/art/pixels.dart';

/// A short fingerprint of [grid]'s pixels (32-bit FNV-1a).
String fingerprint(Grid grid) {
  var hash = 0x811C9DC5;
  for (final byte in rgbaBytes(grid)) {
    hash = ((hash ^ byte) * 0x01000193) & 0xFFFFFFFF;
  }
  return hash.toRadixString(16).padLeft(8, '0');
}
