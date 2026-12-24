import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:starling/domain/pet_state.dart';
import 'package:starling/ui/reminder_text.dart';

void main() {
  final unnamed = PetState.newEgg(DateTime.utc(2026, 12, 1), seed: 1);
  final pip = unnamed.copyWith(name: 'Pip');

  List<String> messages(WidgetTester tester, PetState pet, Locale locale) {
    tester.platformDispatcher.localesTestValue = [locale];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    return [for (final need in Need.values) reminderText(pet, need).message];
  }

  testWidgets('uses the pet\'s name, in English', (tester) async {
    expect(messages(tester, pip, const Locale('en')), [
      'Pip is getting hungry.',
      'Pip could use a nap.',
      'Pip would love a cuddle.',
      'Pip is ready for a bath.',
    ]);
  });

  testWidgets('uses the pet\'s name, in Italian', (tester) async {
    expect(messages(tester, pip, const Locale('it', 'IT')), [
      "Pip ha un po' di fame.",
      'Pip ha voglia di un pisolino.',
      'Pip ha voglia di coccole.',
      'Pip farebbe volentieri un bagnetto.',
    ]);
  });

  testWidgets('any other language gets English', (tester) async {
    expect(
      messages(tester, pip, const Locale('de')).first,
      'Pip is getting hungry.',
    );
  });

  testWidgets('a pet without a name is "Your pet"', (tester) async {
    expect(
      messages(tester, unnamed, const Locale('en')).first,
      'Your pet is getting hungry.',
    );
    expect(
      messages(tester, unnamed, const Locale('it')).first,
      "Il tuo cucciolo ha un po' di fame.",
    );
  });
}
