/// A minimal RGBA PNG writer and reader, with no dependencies.
library;

import 'dart:io';
import 'dart:typed_data';

import 'pixels.dart';

const _signature = [137, 80, 78, 71, 13, 10, 26, 10];

/// Encodes [g] as an 8-bit RGBA PNG.
Uint8List encodePng(Grid g) {
  final h = g.length, w = g[0].length;
  final raw = BytesBuilder();
  for (final row in g) {
    raw.addByte(0); // filter: none
    for (final c in row) {
      raw.add(_rgba(c));
    }
  }
  final header = ByteData(13)
    ..setUint32(0, w)
    ..setUint32(4, h)
    ..setUint8(8, 8) // bit depth
    ..setUint8(9, 6); // colour type: RGBA
  final out = BytesBuilder()
    ..add(_signature)
    ..add(_chunk('IHDR', header.buffer.asUint8List()))
    ..add(_chunk('IDAT', ZLibCodec(level: 9).encode(raw.takeBytes())))
    ..add(_chunk('IEND', const []));
  return out.takeBytes();
}

/// Decodes a PNG written by [encodePng] into rows of RGBA pixels.
List<List<int>> decodePng(Uint8List bytes) {
  final data = ByteData.sublistView(bytes);
  for (var i = 0; i < _signature.length; i++) {
    if (bytes[i] != _signature[i]) throw const FormatException('Not a PNG');
  }
  var pos = 8, w = 0, h = 0;
  final idat = BytesBuilder();
  while (pos < bytes.length) {
    final len = data.getUint32(pos);
    final type = String.fromCharCodes(bytes, pos + 4, pos + 8);
    final body = Uint8List.sublistView(bytes, pos + 8, pos + 8 + len);
    if (type == 'IHDR') {
      w = data.getUint32(pos + 8);
      h = data.getUint32(pos + 12);
      if (body[8] != 8 || body[9] != 6 || body[12] != 0) {
        throw const FormatException('Only 8-bit RGBA, not interlaced');
      }
    } else if (type == 'IDAT') {
      idat.add(body);
    }
    pos += 12 + len;
  }
  final raw = ZLibCodec().decode(idat.takeBytes());
  final stride = 1 + w * 4;
  final rows = <List<int>>[];
  for (var y = 0; y < h; y++) {
    final start = y * stride;
    if (raw[start] != 0) throw const FormatException('Only filter type none');
    rows.add([
      for (var x = 0; x < w; x++)
        _pack(raw.sublist(start + 1 + x * 4, start + 5 + x * 4)),
    ]);
  }
  return rows;
}

/// The pixels of [g] as RGBA values, in the same shape [decodePng] returns.
List<List<int>> rgbaRows(Grid g) => [
  for (final row in g) [for (final c in row) _pack(_rgba(c))],
];

int _pack(List<int> rgba) => rgba.fold(0, (v, byte) => (v << 8) | byte);

List<int> _rgba(String? c) {
  if (c == null) return const [0, 0, 0, 0];
  int at(int i) => int.parse(c.substring(i, i + 2), radix: 16);
  return [at(1), at(3), at(5), c.length == 9 ? at(7) : 255];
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
