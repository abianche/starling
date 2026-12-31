import 'dart:io';
import 'dart:ui' show Color;

import 'package:flutter_test/flutter_test.dart';
import 'package:starling/game/room/room_colors.dart';
import 'package:starling/game/room/room_component.dart';

import '../../tool/sprites/catalog.dart';
import '../../tool/sprites/png.dart';

const _width = 180, _height = 320, _dot = 4;

void main() {
  /// The committed picture of the room at [time], as a colour per pixel.
  List<List<Color>> picture(RoomTime time) {
    final png = decodePng(File('$roomDir/${time.name}.png').readAsBytesSync());
    expect((png.width, png.height), (_width, _height));
    expect(png.alpha, isFalse);
    return [
      for (var y = 0; y < _height; y++)
        [
          for (var i = y * _width * 4; i < (y + 1) * _width * 4; i += 4)
            Color.fromARGB(
              png.rgba[i + 3],
              png.rgba[i],
              png.rgba[i + 1],
              png.rgba[i + 2],
            ),
        ],
    ];
  }

  for (final time in RoomTime.values) {
    test('the ${time.name} room is drawn at 4 pixels per dot', () {
      final room = picture(time);
      for (var y = 0; y < _height; y++) {
        for (var x = 0; x < _width; x++) {
          expect(
            room[y][x],
            room[y - y % _dot][x - x % _dot],
            reason: '($x, $y)',
          );
        }
      }
    });

    test('around the ${time.name} room the wall and the floor go on', () {
      final room = picture(time);
      expect(room.first.first, roomWall);
      expect(room.last, everyElement(roomFloor));
    });
  }

  test('day and night differ only in the window', () {
    final day = picture(RoomTime.day), night = picture(RoomTime.night);
    final changed = [
      for (var y = 0; y < _height; y++)
        for (var x = 0; x < _width; x++)
          if (day[y][x] != night[y][x]) (x, y),
    ];
    expect(changed, isNotEmpty);
    // The panes, on the wall to the left of the pet.
    for (final (x, y) in changed) {
      expect(x, inInclusiveRange(12, 47));
      expect(y, inInclusiveRange(100, 135));
    }
  });
}
