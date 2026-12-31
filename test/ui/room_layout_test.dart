import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:starling/art/creature.dart';
import 'package:starling/game/pixel_grid.dart';
import 'package:starling/game/room/room_component.dart';
import 'package:starling/l10n/app_localizations.dart';
import 'package:starling/state/clock.dart';
import 'package:starling/ui/care_buttons_overlay.dart';
import 'package:starling/ui/debug_panel_overlay.dart';
import 'package:starling/ui/need_bars_overlay.dart';
import 'package:starling/ui/pixel/pixel_widgets.dart';

import '../data/fake_save_repository.dart';
import '../domain/raised_pet.dart';
import '../state/fake_clock.dart';

/// The screens that leave the least room between the bars and the buttons:
/// size, pixel ratio and system bars at the top and bottom, in physical pixels.
const _screens = <String, (Size, double, double, double)>{
  'a 16:9 phone with three navigation buttons': (Size(1080, 1920), 3, 72, 144),
  'a small 16:9 phone': (Size(720, 1280), 2, 48, 96),
  'a 480×800 phone': (Size(480, 800), 1.5, 36, 0),
  'a narrow window on an iPad': (Size(640, 2200), 2, 0, 0),
  'an iPad in landscape': (Size(2360, 1640), 2, 48, 40),
};

void main() {
  for (final MapEntry(key: name, value: (size, dpr, top, bottom))
      in _screens.entries) {
    for (final locale in AppLocalizations.supportedLocales) {
      for (final sick in [false, true]) {
        testWidgets('no bar or button covers the ${sick ? 'sick ' : ''}pet on '
            '$name, in ${locale.languageCode}', (tester) async {
          tester.view
            ..physicalSize = size
            ..devicePixelRatio = dpr
            ..padding = FakeViewPadding(top: top, bottom: bottom);
          addTearDown(tester.view.reset);
          final now = DateTime(2026, 12, 20, 12);
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                clockProvider.overrideWithValue(FakeClock(now).clock),
                ...saveOverrides(
                  loaded: loadedPet(raisedPet.copyWith(sick: sick), now),
                ),
              ],
              child: MaterialApp(
                locale: locale,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: const Stack(
                  children: [
                    NeedBarsOverlay(),
                    CareButtonsOverlay(),
                    DebugPanelOverlay(),
                  ],
                ),
              ),
            ),
          );

          final grid = PixelGrid.fit(
            canvas: size / dpr,
            devicePixelRatio: dpr,
          );
          final standing = Rect.fromCenter(
            center:
                grid.origin +
                Offset(
                      RoomComponent.petPosition.x,
                      RoomComponent.petPosition.y,
                    ) *
                    grid.pixel,
            width: 64 * grid.pixel,
            height: 64 * grid.pixel,
          );
          // Up to the top of its hop.
          final pet = standing.expandToInclude(
            standing.shift(Offset(0, -Pose.top.lift * grid.pixel)),
          );
          final covers = [
            ...find.byType(PixelPanel).evaluate(),
            ...find.byType(PixelButton).evaluate(),
          ];
          // The need bars, the coins, the care buttons and Debug.
          expect(covers, hasLength(sick ? 9 : 8));
          for (final cover in covers) {
            final rect = tester.getRect(find.byWidget(cover.widget));
            // Touching is fine, float error aside.
            expect(
              rect.deflate(1e-3).overlaps(pet),
              isFalse,
              reason: '$rect covers $pet',
            );
          }
        });
      }
    }
  }
}
