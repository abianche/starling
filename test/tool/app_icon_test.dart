import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:starling/game/starling_game.dart';

import '../../tool/sprites/app_icon.dart';
import '../../tool/sprites/png.dart';

const _androidRes = 'android/app/src/main/res';

String _androidColour(String name) => RegExp(
  '<color name="$name">(.*)</color>',
).firstMatch(File('$_androidRes/values/colors.xml').readAsStringSync())![1]!;

void main() {
  group('resize', () {
    test('keeps whole dots when the size is a multiple of the grid', () {
      const grid = [
        ['#FF0000', null],
        [null, '#0000FF'],
      ];
      expect(resize(grid, 4), [
        ['#FF0000', '#FF0000', null, null],
        ['#FF0000', '#FF0000', null, null],
        [null, null, '#0000FF', '#0000FF'],
        [null, null, '#0000FF', '#0000FF'],
      ]);
    });

    test('averages the dots a pixel covers, without darkening the edges', () {
      const grid = [
        ['#FF0000', '#0000FF'],
        ['#FF0000', '#0000FF'],
      ];
      expect(resize(grid, 1), [
        ['#800080'],
      ]);
      expect(
        resize(const [
          ['#FF0000', null],
          ['#FF0000', null],
        ], 1),
        [
          ['#FF000080'],
        ],
      );
    });
  });

  for (final name in ['AppIcon', 'AppIcon-development']) {
    test('$name has every size its Contents.json lists, all opaque', () {
      final set = 'ios/Runner/Assets.xcassets/$name.appiconset';
      final contents = jsonDecode(
        File('$set/Contents.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      for (final image
          in (contents['images'] as List).cast<Map<String, dynamic>>()) {
        final points = double.parse((image['size'] as String).split('x').first);
        final scale = int.parse((image['scale'] as String)[0]);
        final png = decodePng(
          File('$set/${image['filename']}').readAsBytesSync(),
        );
        expect(png.width, points * scale, reason: '${image['filename']}');
        expect(png.height, png.width);
        expect(png.alpha, isFalse, reason: 'the App Store refuses alpha');
      }
    });
  }

  test('every development iOS configuration uses the development icon', () {
    final project = File(
      'ios/Runner.xcodeproj/project.pbxproj',
    ).readAsStringSync();
    final icons = RegExp(
      r'APP_DISPLAY_NAME = "(.*)";\s*'
      r'ASSETCATALOG_COMPILER_APPICON_NAME = "?([\w-]+)"?;',
    ).allMatches(project).map((m) => (m[1], m[2])).toList();
    expect(icons, hasLength(6));
    expect(icons.toSet(), {
      ('Starling Dev', 'AppIcon-development'),
      ('Starling', 'AppIcon'),
    });
  });

  test('the development icon looks different at every size', () {
    final icons = appIcons();
    for (final path in icons.keys.where((p) => p.contains('/main/'))) {
      final development = path.replaceFirst('/main/', '/development/');
      expect(icons[development]!(), isNot(icons[path]!()), reason: path);
    }
  });

  test("Android's icon background is the script's", () {
    expect(_androidColour('ic_launcher_background'), iconBackground);
  });

  test("the splash is the room's background colour on both platforms", () {
    final room = StarlingGame().backgroundColor();
    final hex = room.toARGB32().toRadixString(16).substring(2).toUpperCase();
    expect(_androidColour('room_background'), '#$hex');

    for (final name in ['LaunchScreen', 'Main']) {
      final colour =
          RegExp(
            'key="backgroundColor" red="(.*?)" green="(.*?)" blue="(.*?)" alpha="1"',
          ).firstMatch(
            File('ios/Runner/Base.lproj/$name.storyboard').readAsStringSync(),
          )!;
      final channels = [for (var i = 1; i <= 3; i++) double.parse(colour[i]!)];
      expect(channels[0], closeTo(room.r, 0.002), reason: name);
      expect(channels[1], closeTo(room.g, 0.002), reason: name);
      expect(channels[2], closeTo(room.b, 0.002), reason: name);
    }
  });
}
