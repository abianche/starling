import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:starling/game/minigames/catch/catch_run.dart';
import 'package:starling/l10n/app_localizations.dart';
import 'package:starling/state/steering.dart';
import 'package:starling/ui/catch_controls.dart';
import 'package:starling/ui/pixel/pixel_canvas.dart';

void main() {
  late ProviderContainer container;
  Steer? held() => container.read(steeringProvider);

  Future<void> pump(
    WidgetTester tester, {
    String locale = 'en',
    double systemBar = 0,
  }) {
    // Exactly the game's grid at 2 logical pixels per game pixel.
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(360, 640)
      ..padding = FakeViewPadding(bottom: systemBar);
    addTearDown(tester.view.reset);
    container = ProviderContainer.test();
    return tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: Locale(locale),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const PixelCanvas(child: CatchControls()),
        ),
      ),
    );
  }

  testWidgets('steer while held, even if the finger slides off', (
    tester,
  ) async {
    await pump(tester);

    final left = await tester.startGesture(tester.getCenter(find.text('<')));
    expect(held(), Steer.left);
    await left.moveBy(const Offset(0, -200));
    expect(held(), Steer.left);

    final right = await tester.startGesture(
      tester.getCenter(find.text('>')),
      pointer: 77,
    );
    expect(held(), Steer.right);
    await right.up();
    expect(held(), Steer.left);
    await left.up();
    expect(held(), isNull);
  });

  testWidgets('a second finger on a button keeps it held', (tester) async {
    await pump(tester);
    final centre = tester.getCenter(find.text('>'));

    final first = await tester.startGesture(centre);
    final second = await tester.startGesture(centre, pointer: 77);
    await first.up();
    expect(held(), Steer.right);
    await second.cancel();
    expect(held(), isNull);
  });

  testWidgets("a screen reader's tap steers for a moment", (tester) async {
    await pump(tester);
    for (final (label, steer) in [
      ('Move left', Steer.left),
      ('Move right', Steer.right),
    ]) {
      tester.semantics.tap(find.semantics.byLabel(label));
      expect(held(), steer);
      await tester.pump(const Duration(milliseconds: 300));
      expect(held(), isNull);
    }
  });

  testWidgets("a screen reader's tap doesn't let go of a held button", (
    tester,
  ) async {
    await pump(tester);
    final finger = await tester.startGesture(tester.getCenter(find.text('<')));
    tester.semantics.tap(find.semantics.byLabel('Move left'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(held(), Steer.left);
    await finger.up();
    expect(held(), isNull);
  });

  // The game draws the play area higher by the same inset (see
  // catch_minigame_test.dart).
  for (final (systemBar, inset) in [(0.0, 0), (48.0, 24)]) {
    testWidgets('a finger can lift after the buttons are gone', (tester) async {
      for (final end in [
        (TestGesture finger) => finger.up(),
        (TestGesture finger) => finger.cancel(),
      ]) {
        await pump(tester);
        final finger = await tester.startGesture(
          tester.getCenter(find.text('<')),
        );
        await tester.pumpWidget(const SizedBox());
        await end(finger);
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('sit under the play area with a system bar of $systemBar', (
      tester,
    ) async {
      await pump(tester, systemBar: systemBar);
      for (final symbol in ['<', '>']) {
        final button = find.ancestor(
          of: find.text(symbol),
          matching: find.byType(CustomPaint),
        );
        expect(
          tester.getTopLeft(button.first).dy / 2,
          // A missed drop is drawn down to 8 pixels under the ground line.
          greaterThanOrEqualTo(CatchRun.groundY + 8 - inset),
        );
      }
    });
  }

  for (final (locale, left, right) in [
    ('en', 'Move left', 'Move right'),
    ('it', 'Sposta a sinistra', 'Sposta a destra'),
  ]) {
    testWidgets('have screen reader labels in $locale', (tester) async {
      await pump(tester, locale: locale);
      expect(find.bySemanticsLabel(left), findsOneWidget);
      expect(find.bySemanticsLabel(right), findsOneWidget);
    });
  }
}
