import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:starling/data/save.dart';
import 'package:starling/domain/pet_state.dart';
import 'package:starling/l10n/app_localizations.dart';
import 'package:starling/state/clock.dart';
import 'package:starling/state/pet.dart';
import 'package:starling/ui/away_note_overlay.dart';
import 'package:starling/ui/goodbye_overlay.dart';
import 'package:starling/ui/pixel/pixel_canvas.dart';
import 'package:starling/ui/pixel/pixel_widgets.dart';

import '../data/fake_save_repository.dart';
import '../domain/raised_pet.dart';
import '../state/fake_clock.dart';

void main() {
  final now = DateTime(2026, 12, 30, 12);

  Future<ProviderContainer> pump(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
    String name = 'Pip',
    int days = 30,
  }) async {
    final elder = raisedPet.copyWith(
      name: name,
      stage: LifeStage.elder,
      seenStage: LifeStage.elder,
      hatchedAt: now.subtract(Duration(days: days)),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          clockProvider.overrideWithValue(FakeClock(now).clock),
          ...saveOverrides(
            loaded: Loaded(
              Save(
                pet: elder,
                lastSeen: now.subtract(const Duration(hours: 2)),
                // Answered, so closing the note asks nothing.
                reminders: ReminderChoice.declined,
              ),
            ),
          ),
        ],
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Stack(children: [AwayNoteOverlay(), GoodbyeOverlay()]),
        ),
      ),
    );
    addTearDown(() => tester.pumpWidget(const SizedBox()));
    return ProviderScope.containerOf(
      tester.element(find.byType(GoodbyeOverlay)),
    );
  }

  for (final (locale, title, dismiss) in [
    ('en', 'Pip has laid an egg!', 'Safe travels!'),
    ('it', 'Pip ha fatto un uovo!', 'Buon viaggio!'),
  ]) {
    testWidgets('replaces the away note and leads to the egg in $locale', (
      tester,
    ) async {
      final container = await pump(tester, locale: Locale(locale));
      expect(find.text(title), findsOneWidget);
      expect(find.byType(PixelPanel), findsOneWidget);

      await tester.tap(find.text(dismiss));
      await tester.pump();

      expect(find.byType(PixelPanel), findsNothing);
      expect(container.read(petProvider).isEgg, isTrue);
    });
  }

  testWidgets('shows nothing before the Elder retires', (tester) async {
    await pump(tester, days: 26);

    expect(find.textContaining('egg'), findsNothing);
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('stays below the pet in ${locale.languageCode}', (
      tester,
    ) async {
      await pump(tester, locale: locale, name: 'W' * 12);

      final panel = tester.renderObject<RenderBox>(find.byType(PixelPanel));
      final canvas = tester.renderObject<RenderBox>(
        find
            .descendant(
              of: find.byType(PixelCanvas),
              matching: find.byType(DefaultTextStyle),
            )
            .first,
      );
      final top = panel.localToGlobal(Offset.zero, ancestor: canvas);
      // The pet's sprite ends 32 pixels below the middle of the room.
      expect(top.dy, greaterThanOrEqualTo(canvas.size.height / 2 + 32));
    });
  }
}
