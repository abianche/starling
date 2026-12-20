import 'package:flame_riverpod/flame_riverpod.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:starling/game/room/pet_component.dart';
import 'package:starling/game/starling_game.dart';
import 'package:starling/main.dart';
import 'package:starling/state/clock.dart';
import 'package:starling/state/pet.dart';
import 'package:starling/ui/care_buttons_overlay.dart';
import 'package:starling/ui/need_bars_overlay.dart';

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
      // Lets the pet's provider subscription register.
      await tester.pump();
    });
    return game;
  }

  PetComponent petOf(StarlingGame game) =>
      game.descendants().whereType<PetComponent>().single;

  testWidgets('shows the game with the need bars and care buttons overlays', (
    tester,
  ) async {
    final game = await pumpApp(tester);

    expect(game.overlays.isActive(Overlays.needBars), isTrue);
    expect(find.byType(NeedBarsOverlay), findsOneWidget);
    expect(game.overlays.isActive(Overlays.careButtons), isTrue);
    expect(find.byType(CareButtonsOverlay), findsOneWidget);
  });

  testWidgets('time passing reaches the overlay and the pet', (tester) async {
    final game = await pumpApp(tester);
    expect(petOf(game).current, PetLook.happy);

    fake.advance(const Duration(minutes: 60));
    game.ref.read(petProvider.notifier).tick();
    await tester.pump();

    expect(find.bySemanticsLabel('Fullness: 95 out of 100'), findsOneWidget);

    // 22:00, bedtime.
    fake.advance(const Duration(hours: 9));
    game.ref.read(petProvider.notifier).tick();
    await tester.pump();

    expect(petOf(game).current, PetLook.asleep);
  });

  testWidgets('a Meal tap in the overlay feeds the pet', (tester) async {
    final game = await pumpApp(tester);
    fake.advance(const Duration(minutes: 60));

    await tester.tap(find.text('Meal'));
    await tester.pump();

    expect(game.ref.read(petProvider).fullness, 100);
    expect(find.bySemanticsLabel('Fullness: 100 out of 100'), findsOneWidget);
  });

  testWidgets('a tap on the pet reaches it through the overlays', (
    tester,
  ) async {
    final game = await pumpApp(tester);
    final screen = tester.view.physicalSize / tester.view.devicePixelRatio;

    await tester.tapAt(Offset(screen.width / 2, screen.height / 2));
    // Lets Flame's tap recogniser finish its countdown.
    await tester.pump(const Duration(milliseconds: 100));

    expect(game.ref.read(petProvider).bond, 1);
  });
}
