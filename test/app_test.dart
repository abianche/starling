import 'package:flame_riverpod/flame_riverpod.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:starling/game/room/room_component.dart';
import 'package:starling/game/starling_game.dart';
import 'package:starling/main.dart';
import 'package:starling/state/clock.dart';
import 'package:starling/state/pet.dart';
import 'package:starling/ui/placeholder_overlay.dart';

import 'state/fake_clock.dart';

void main() {
  late FakeClock fake;

  setUp(() => fake = FakeClock(DateTime(2026, 12, 20, 12)));

  Future<StarlingGame> pumpApp(WidgetTester tester) async {
    late StarlingGame game;
    // Flame loads on real async work, so run it outside the fake clock.
    await tester.runAsync(() async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [clockProvider.overrideWithValue(fake.clock)],
          child: const MainApp(),
        ),
      );
      await tester.pump();
      game = tester
          .widget<RiverpodAwareGameWidget<StarlingGame>>(
            find.byType(RiverpodAwareGameWidget<StarlingGame>),
          )
          .game!;
      await game.ready();
      // Lets the room's provider subscription register.
      await tester.pump();
    });
    return game;
  }

  RoomComponent roomOf(StarlingGame game) =>
      game.router.currentRoute.children.whereType<RoomComponent>().single;

  testWidgets('shows the game with the placeholder overlay', (tester) async {
    final game = await pumpApp(tester);

    expect(game.overlays.isActive(Overlays.placeholder), isTrue);
    expect(find.byType(PlaceholderOverlay), findsOneWidget);
  });

  testWidgets('time passing reaches the overlay and the room', (tester) async {
    final game = await pumpApp(tester);
    expect(roomOf(game).fullness, 100);

    fake.advance(const Duration(minutes: 60));
    game.ref.read(petProvider.notifier).tick();
    await tester.pump();

    expect(find.text('Fullness 95'), findsOneWidget);
    expect(roomOf(game).fullness, 95);
  });

  testWidgets('a Feed tap in the overlay reaches the room', (tester) async {
    final game = await pumpApp(tester);
    fake.advance(const Duration(minutes: 60));

    await tester.tap(find.text('Feed'));
    await tester.pump();

    expect(roomOf(game).fullness, 100);
    expect(find.text('Fullness 100'), findsOneWidget);
  });
}
