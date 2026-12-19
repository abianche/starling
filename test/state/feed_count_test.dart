import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:starling/state/feed_count.dart';

void main() {
  test('starts at zero and counts each feed', () {
    final container = ProviderContainer.test();

    expect(container.read(feedCountProvider), 0);
    container.read(feedCountProvider.notifier)
      ..feed()
      ..feed();
    expect(container.read(feedCountProvider), 2);
  });
}
