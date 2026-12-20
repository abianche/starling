import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:starling/l10n/app_localizations.dart';
import 'package:starling/ui/unreadable_save_screen.dart';

void main() {
  Future<void> pumpScreen(WidgetTester tester, Locale locale) =>
      tester.pumpWidget(
        MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const UnreadableSaveScreen(),
        ),
      );

  for (final (locale, title, body) in [
    (const Locale('en'), "Can't open the save", 'Try updating the game.'),
    (
      const Locale('it'),
      'Impossibile aprire il salvataggio',
      'Prova ad aggiornare il gioco.',
    ),
  ]) {
    testWidgets('in ${locale.languageCode} says the save is kept, in full', (
      tester,
    ) async {
      await pumpScreen(tester, locale);

      final titleFinder = find.text(title);
      final bodyFinder = find.textContaining(body);
      expect(titleFinder, findsOneWidget);
      expect(bodyFinder, findsOneWidget);
      for (final finder in [titleFinder, bodyFinder]) {
        final paragraph = tester.renderObject<RenderParagraph>(finder);
        expect(paragraph.didExceedMaxLines, isFalse);
        expect(
          paragraph.getMinIntrinsicHeight(paragraph.size.width),
          lessThanOrEqualTo(paragraph.size.height + 1e-6),
        );
      }
      expect(
        tester.getSemantics(titleFinder),
        isSemantics(label: title, isHeader: true),
      );
    });
  }
}
