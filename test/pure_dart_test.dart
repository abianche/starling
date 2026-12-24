import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final area in ['lib/domain', 'lib/art']) {
    test('$area imports no Flutter, Flame or Riverpod', () {
      final forbidden = RegExp(
        r'''^\s*(import|export)\s+['"](package:(flutter|flutter_riverpod|flame[a-z_]*)/|dart:ui)''',
        multiLine: true,
      );
      final offenders = Directory(area)
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart'))
          .where((file) => forbidden.hasMatch(file.readAsStringSync()))
          .map((file) => file.path)
          .toList();

      expect(offenders, isEmpty);
    });
  }
}
