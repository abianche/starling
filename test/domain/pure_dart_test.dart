import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('lib/domain imports no Flutter, Flame or Riverpod', () {
    final forbidden = RegExp(
      r'''^\s*(import|export)\s+['"](package:(flutter|flutter_riverpod|flame[a-z_]*)/|dart:ui)''',
      multiLine: true,
    );
    final offenders = Directory('lib/domain')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'))
        .where((file) => forbidden.hasMatch(file.readAsStringSync()))
        .map((file) => file.path)
        .toList();

    expect(offenders, isEmpty);
  });
}
