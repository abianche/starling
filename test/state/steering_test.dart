import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:starling/state/minigame_session.dart';
import 'package:starling/state/steering.dart';

void main() {
  late ProviderContainer container;
  late Steering steering;
  Steer? held() => container.read(steeringProvider);

  setUp(() {
    container = ProviderContainer.test();
    steering = container.read(steeringProvider.notifier);
  });

  test('steers while held', () {
    expect(held(), isNull);
    steering.press(Steer.left);
    expect(held(), Steer.left);
    steering.release(Steer.left);
    expect(held(), isNull);
  });

  test('with both held, the last one pressed counts', () {
    steering
      ..press(Steer.left)
      ..press(Steer.right);
    expect(held(), Steer.right);
    steering.release(Steer.left);
    expect(held(), Steer.right);
    steering
      ..press(Steer.left)
      ..release(Steer.left);
    expect(held(), Steer.right);
  });

  test('is let go when the minigame session changes', () {
    steering.press(Steer.left);
    container.read(minigameSessionProvider.notifier).openMenu();
    expect(held(), isNull);
  });
}
