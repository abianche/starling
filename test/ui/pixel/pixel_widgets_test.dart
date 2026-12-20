import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:starling/ui/pixel/pixel_canvas.dart';
import 'package:starling/ui/pixel/pixel_theme.dart';
import 'package:starling/ui/pixel/pixel_widgets.dart';

import 'fits.dart';

void main() {
  Future<void> pumpOnCanvas(WidgetTester tester, Widget child) =>
      tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: PixelCanvas(
            child: Align(alignment: Alignment.topLeft, child: child),
          ),
        ),
      );

  void phone(WidgetTester tester) {
    // 1170×2532 at 3x: scale 6, so a game pixel is 2 logical pixels and the
    // game starts at (15, 102).
    tester.view
      ..physicalSize = const Size(1170, 2532)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  group('PixelCanvas', () {
    testWidgets('lays children out in game pixels over the game', (
      tester,
    ) async {
      phone(tester);
      await pumpOnCanvas(tester, const SizedBox(width: 10, height: 5));

      expect(
        tester.getRect(find.byType(SizedBox).last),
        const Rect.fromLTWH(15, 102, 20, 10),
      );
    });

    testWidgets('clears a status bar that covers the game', (tester) async {
      // 1080×1920 at 3x: the game fills the screen, with no letterbox to hide
      // a 24-logical-pixel status bar (12 game pixels).
      tester.view
        ..physicalSize = const Size(1080, 1920)
        ..devicePixelRatio = 3
        ..padding = const FakeViewPadding(top: 72);
      addTearDown(tester.view.reset);
      await pumpOnCanvas(tester, const SizedBox(width: 10, height: 5));

      expect(
        tester.getRect(find.byType(SizedBox).last),
        const Rect.fromLTWH(0, 24, 20, 10),
      );
    });

    testWidgets('adds no inset where the letterbox covers the bars', (
      tester,
    ) async {
      // 1080×2400 at 2.625x: the game starts 240 physical pixels down, below
      // a 63-physical-pixel status bar.
      tester.view
        ..physicalSize = const Size(1080, 2400)
        ..devicePixelRatio = 2.625
        ..padding = const FakeViewPadding(top: 63, bottom: 63);
      addTearDown(tester.view.reset);
      await pumpOnCanvas(tester, const SizedBox(width: 10, height: 5));

      expect(
        tester.getRect(find.byType(SizedBox).last).topLeft,
        const Offset(0, 240 / 2.625),
      );
    });

    testWidgets('gives text the pixel font', (tester) async {
      await pumpOnCanvas(tester, const Text('Hello'));

      final style = styleOf(tester, find.text('Hello'));
      expect(style.fontFamily, PixelText.fontFamily);
      expect(style.fontSize, PixelText.size);
      expect(style.color, PixelPalette.ink);
    });
  });

  group('PixelButton', () {
    testWidgets('has whole-pixel, even-width sizes', (tester) async {
      await pumpOnCanvas(tester, PixelButton(onPressed: () {}, label: 'Bath'));

      final size = tester.getSize(find.byType(WholePixels).last);
      expect(size.width % 2, 0);
      expect(size.height, size.height.roundToDouble());
      expect(fits(tester, find.text('Bath')), isTrue);
    });

    testWidgets('the tap area is at least 48 logical pixels around the frame', (
      tester,
    ) async {
      // 1080×2400 at 2.625x: scale 6, a game pixel is 2.29 logical pixels,
      // so the frame is under 48 logical pixels tall.
      tester.view
        ..physicalSize = const Size(1080, 2400)
        ..devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      var taps = 0;
      await pumpOnCanvas(
        tester,
        PixelButton(onPressed: () => taps++, label: 'Bath'),
      );
      final frame = tester.getRect(
        find.descendant(
          of: find.byType(PixelButton),
          matching: find.byType(CustomPaint),
        ),
      );
      final tapArea = tester.getRect(find.byType(WholePixels).first);
      expect(frame.height, lessThan(PixelButton.minTapSize));
      expect(tapArea.height, greaterThanOrEqualTo(PixelButton.minTapSize));
      expect(tapArea.contains(frame.center), isTrue);

      // Just below the drawn frame still presses the button.
      await tester.tapAt(frame.bottomCenter + const Offset(0, 3));
      expect(taps, 1);
    });

    testWidgets('a frame already large enough gets no extra tap area', (
      tester,
    ) async {
      // 2700×4800 at 1x: scale 15, a game pixel is 15 logical pixels.
      tester.view
        ..physicalSize = const Size(2700, 4800)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpOnCanvas(tester, PixelButton(onPressed: () {}, label: 'Bath'));

      expect(
        tester.getSize(find.byType(WholePixels).first),
        tester.getSize(find.byType(WholePixels).last),
      );
    });

    testWidgets('taps while enabled, sinks while held', (tester) async {
      var taps = 0;
      await pumpOnCanvas(
        tester,
        PixelButton(onPressed: () => taps++, label: 'Bath'),
      );
      PixelFramePainter painter() =>
          tester
                  .widget<CustomPaint>(
                    find.descendant(
                      of: find.byType(PixelButton),
                      matching: find.byType(CustomPaint),
                    ),
                  )
                  .painter!
              as PixelFramePainter;
      expect(painter().fill, PixelPalette.button);
      expect(painter().shade, PixelPalette.buttonShade);

      final gesture = await tester.startGesture(
        tester.getCenter(find.text('Bath')),
      );
      await tester.pump();
      expect(painter().shade, isNull);

      await gesture.up();
      await tester.pump();
      expect(taps, 1);
      expect(painter().shade, PixelPalette.buttonShade);
    });

    testWidgets('looks and reads as disabled without onPressed', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpOnCanvas(
        tester,
        const PixelButton(onPressed: null, label: 'Bath'),
      );

      final paint = tester.widget<CustomPaint>(
        find.descendant(
          of: find.byType(PixelButton),
          matching: find.byType(CustomPaint),
        ),
      );
      expect((paint.painter! as PixelFramePainter).fill, PixelPalette.disabled);
      expect(
        styleOf(tester, find.text('Bath')).color,
        PixelPalette.disabledText,
      );
      expect(
        tester.getSemantics(find.byType(PixelButton)),
        isSemantics(
          label: 'Bath',
          isButton: true,
          hasEnabledState: true,
          isEnabled: false,
        ),
      );
      semantics.dispose();
    });
  });

  group('PixelBar', () {
    test('fills in whole pixels inside its frame', () {
      expect(const PixelBar(value: 1).fillWidth, 88);
      expect(const PixelBar(value: 0.95).fillWidth, 84);
      expect(const PixelBar(value: 0).fillWidth, 0);
    });

    test('uses the low colour when low', () {
      expect(const PixelBar(value: 0.5).fillColor, PixelPalette.barFill);
      expect(
        const PixelBar(value: 0.2, low: true).fillColor,
        PixelPalette.barLowFill,
      );
    });

    testWidgets('marks a low bar with a "!" that does not rely on colour', (
      tester,
    ) async {
      await pumpOnCanvas(tester, const PixelBar(value: 0.2, low: true));

      // Skips the frame and fill, then expects the mark's bar and dot.
      bool markRect(Symbol method, List<dynamic> args, Rect rect) =>
          method == #drawRect &&
          args[0] == rect &&
          (args[1] as Paint).color == PixelPalette.lowMark;
      expect(
        find.byType(PixelBar),
        paints
          ..something(
            (m, a) => markRect(m, a, const Rect.fromLTWH(85, 1, 2, 4)),
          )
          ..something(
            (m, a) => markRect(m, a, const Rect.fromLTWH(85, 6, 2, 1)),
          ),
      );

      await pumpOnCanvas(tester, const PixelBar(value: 0.2));
      expect(
        find.byType(PixelBar),
        isNot(
          paints..something(
            (m, a) =>
                m == #drawRect && (a[1] as Paint).color == PixelPalette.lowMark,
          ),
        ),
      );
    });
  });
}
