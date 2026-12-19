import 'package:flame_riverpod/flame_riverpod.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:starling/game/room/room_component.dart';
import 'package:starling/game/starling_game.dart';
import 'package:starling/main.dart';
import 'package:starling/state/feed_count.dart';
import 'package:starling/ui/placeholder_overlay.dart';

void main() {
  Future<StarlingGame> pumpApp(WidgetTester tester) async {
    late StarlingGame game;
    // Flame loads on real async work, so run it outside the fake clock.
    await tester.runAsync(() async {
      await tester.pumpWidget(const ProviderScope(child: MainApp()));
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

  testWidgets('a Feed tap in the overlay reaches the room', (tester) async {
    final game = await pumpApp(tester);
    expect(roomOf(game).feedCount, 0);

    await tester.tap(find.text('Feed'));
    await tester.pump();

    expect(roomOf(game).feedCount, 1);
  });

  testWidgets('a change from the game reaches the overlay', (tester) async {
    final game = await pumpApp(tester);

    game.ref.read(feedCountProvider.notifier).feed();
    await tester.pump();

    expect(find.text('Fed once'), findsOneWidget);
    expect(roomOf(game).feedCount, 1);
  });
}
