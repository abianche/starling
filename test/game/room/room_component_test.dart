import 'package:flame_riverpod/flame_riverpod.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter/widgets.dart' show GlobalKey;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:starling/game/room/room_component.dart';
import 'package:starling/game/starling_game.dart';
import 'package:starling/state/clock.dart';
import 'package:starling/state/pet.dart';

import '../../data/fake_save_repository.dart';
import '../../domain/raised_pet.dart';
import '../../state/fake_clock.dart';

void main() {
  late FakeClock fake;
  late ProviderContainer container;

  FlameTester<StarlingGame> roomAt(int hour) => FlameTester<StarlingGame>(
    StarlingGame.new,
    createGameWidget: (game) => RiverpodAwareGameWidget(
      key: GlobalKey<RiverpodAwareGameWidgetState<StarlingGame>>(),
      game: game,
    ),
    pumpWidget: (gameWidget, tester) async {
      fake = FakeClock(DateTime(2026, 12, 20, hour));
      container = ProviderContainer.test(
        overrides: [
          clockProvider.overrideWithValue(fake.clock),
          ...saveOverrides(
            loaded: loadedPet(raisedPet.copyWith(energy: 50), fake.now),
          ),
        ],
      );
      await tester.pumpWidget(
        UncontrolledProviderScope(container: container, child: gameWidget),
      );
    },
  );

  Future<RoomComponent> roomIn(StarlingGame game, WidgetTester tester) async {
    await tester.runAsync(game.ready);
    // Builds the game widget again, which registers the room's listener.
    await tester.pump();
    return game.descendants().whereType<RoomComponent>().single;
  }

  Future<void> pass(WidgetTester tester, Duration time) async {
    fake.advance(time);
    container.read(petProvider.notifier).tick();
    await tester.pump();
  }

  roomAt(21).testGameWidget(
    'the window turns to night when the pet falls asleep for the night, and '
    'to day when it wakes up',
    verify: (game, tester) async {
      final room = await roomIn(game, tester);
      await pass(tester, const Duration(minutes: 59));
      expect(room.current, RoomTime.day);

      await pass(tester, const Duration(minutes: 1));
      expect(room.current, RoomTime.night);

      await pass(tester, const Duration(hours: 8, minutes: 59));
      expect(room.current, RoomTime.night);

      await pass(tester, const Duration(minutes: 1));
      expect(room.current, RoomTime.day);
    },
  );

  roomAt(12).testGameWidget(
    'the window stays on day while the pet naps',
    verify: (game, tester) async {
      final room = await roomIn(game, tester);

      container.read(petProvider.notifier).startNap();
      await tester.pump();

      expect(container.read(petProvider).asleep, isTrue);
      expect(room.current, RoomTime.day);
    },
  );
}
