/// A minimal PNG writer and reader, with no dependencies.
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:starling/art/pixels.dart';

const _signature = [137, 80, 78, 71, 13, 10, 26, 10];
const _rgb = 2, _rgba = 6;

/// Encodes [g] as an 8-bit PNG: RGBA, or RGB if every pixel is solid, since the
/// App Store refuses an icon with an alpha channel.
Uint8List encodePng(Grid g) {
  final h = g.length, w = g[0].length;
  final pixels = rgbaBytes(g);
  final solid = g.every((row) => row.every((c) => c?.length == 7));
  final raw = BytesBuilder();
  for (var i = 0; i < pixels.length; i += 4) {
    if (i % (w * 4) == 0) raw.addByte(0); // filter: none
    raw.add(Uint8List.sublistView(pixels, i, i + (solid ? 3 : 4)));
  }
  final header = ByteData(13)
    ..setUint32(0, w)
    ..setUint32(4, h)
    ..setUint8(8, 8) // bit depth
    ..setUint8(9, solid ? _rgb : _rgba); // colour type
  final out = BytesBuilder()
    ..add(_signature)
    ..add(_chunk('IHDR', header.buffer.asUint8List()))
    ..add(_chunk('IDAT', ZLibCodec(level: 9).encode(raw.takeBytes())))
    ..add(_chunk('IEND', const []));
  return out.takeBytes();
}

/// Decodes a PNG written by [encodePng] into its size, whether it has an alpha
/// channel, and its RGBA bytes.
({int width, int height, bool alpha, Uint8List rgba}) decodePng(
  Uint8List bytes,
) {
  final data = ByteData.sublistView(bytes);
  for (var i = 0; i < _signature.length; i++) {
    if (bytes[i] != _signature[i]) throw const FormatException('Not a PNG');
  }
  var pos = 8, w = 0, h = 0, channels = 4;
  final idat = BytesBuilder();
  while (pos < bytes.length) {
    final len = data.getUint32(pos);
    final type = String.fromCharCodes(bytes, pos + 4, pos + 8);
    final body = Uint8List.sublistView(bytes, pos + 8, pos + 8 + len);
    if (type == 'IHDR') {
      w = data.getUint32(pos + 8);
      h = data.getUint32(pos + 12);
      if (body[8] != 8 || body[12] != 0) {
        throw const FormatException('Only 8-bit, not interlaced');
      }
      channels = switch (body[9]) {
        _rgb => 3,
        _rgba => 4,
        _ => throw const FormatException('Only RGB and RGBA'),
      };
    } else if (type == 'IDAT') {
      idat.add(body);
    }
    pos += 12 + len;
  }
  final raw = ZLibCodec().decode(idat.takeBytes());
  final stride = 1 + w * channels;
  final rgba = BytesBuilder();
  for (var y = 0; y < h; y++) {
    final start = y * stride;
    if (raw[start] != 0) throw const FormatException('Only filter type none');
    for (var i = start + 1; i < start + stride; i += channels) {
      rgba.add(raw.sublist(i, i + 3));
      rgba.addByte(channels == 4 ? raw[i + 3] : 255);
    }
  }
  return (width: w, height: h, alpha: channels == 4, rgba: rgba.takeBytes());
}

Uint8List _chunk(String type, List<int> body) {
  final typeBytes = type.codeUnits;
  final crc = _crc32([...typeBytes, ...body]);
  final b = BytesBuilder()
    ..add((ByteData(4)..setUint32(0, body.length)).buffer.asUint8List())
    ..add(typeBytes)
    ..add(body)
    ..add((ByteData(4)..setUint32(0, crc)).buffer.asUint8List());
  return b.takeBytes();
}

final _crcTable = List<int>.generate(256, (n) {
  var c = n;
  for (var k = 0; k < 8; k++) {
    c = (c & 1) != 0 ? 0xEDB88320 ^ (c >> 1) : c >> 1;
  }
  return c;
});

int _crc32(List<int> bytes) {
  var c = 0xFFFFFFFF;
  for (final b in bytes) {
    c = _crcTable[(c ^ b) & 0xFF] ^ (c >> 8);
  }
  return c ^ 0xFFFFFFFF;
}
