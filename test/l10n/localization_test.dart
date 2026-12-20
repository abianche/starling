import 'dart:convert';
import 'dart:io';

import 'package:flame_riverpod/flame_riverpod.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:starling/game/starling_game.dart';
import 'package:starling/l10n/app_localizations.dart';
import 'package:starling/main.dart';

import '../data/fake_save_repository.dart';

Map<String, dynamic> _readArb(String name) =>
    jsonDecode(File('lib/l10n/$name').readAsStringSync())
        as Map<String, dynamic>;

Iterable<String> _messageKeys(Map<String, dynamic> arb) =>
    arb.keys.where((key) => !key.startsWith('@'));

Future<Locale> _pumpWithDeviceLocale(WidgetTester tester, Locale locale) async {
  tester.platformDispatcher.localesTestValue = [locale];
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);
  await tester.pumpWidget(
    ProviderScope(overrides: saveOverrides(), child: const MainApp()),
  );
  // The game loop never settles, so pump once instead of pumpAndSettle.
  await tester.pump();
  return Localizations.localeOf(
    tester.element(find.byType(RiverpodAwareGameWidget<StarlingGame>)),
  );
}

void main() {
  test('English and Italian ARB files have the same keys', () {
    final en = _messageKeys(_readArb('app_en.arb')).toList();
    final it = _messageKeys(_readArb('app_it.arb')).toList();

    expect(en.first, 'appTitle');
    expect(it.toSet(), en.toSet());
  });

  test('both locales load', () async {
    final en = await AppLocalizations.delegate.load(const Locale('en'));
    final it = await AppLocalizations.delegate.load(const Locale('it'));

    expect(en.localeName, 'en');
    expect(en.appTitle, 'Starling');
    expect(it.localeName, 'it');
    expect(it.appTitle, 'Starling');
  });

  testWidgets('the app follows an Italian device locale', (tester) async {
    final locale = await _pumpWithDeviceLocale(
      tester,
      const Locale('it', 'IT'),
    );

    expect(locale.languageCode, 'it');
  });

  testWidgets('the app follows an English device locale', (tester) async {
    final locale = await _pumpWithDeviceLocale(
      tester,
      const Locale('en', 'GB'),
    );

    expect(locale.languageCode, 'en');
  });

  testWidgets('other device locales get English', (tester) async {
    final locale = await _pumpWithDeviceLocale(
      tester,
      const Locale('fr', 'FR'),
    );

    expect(locale.languageCode, 'en');
  });
}
