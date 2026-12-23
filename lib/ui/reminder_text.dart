import 'package:flutter/widgets.dart';

import '../domain/pet_state.dart';
import '../l10n/app_localizations.dart';
import '../services/notifications.dart';

/// The reminder that [pet] will want [need], in the language the app shows.
/// Works without a `BuildContext`, because a save can happen off screen.
NotificationText reminderText(PetState pet, Need need) {
  final l10n = lookupAppLocalizations(
    basicLocaleListResolution(
      WidgetsBinding.instance.platformDispatcher.locales,
      AppLocalizations.supportedLocales,
    ),
  );
  final name = pet.name ?? l10n.reminderUnnamed;
  return NotificationText(
    message: switch (need) {
      Need.fullness => l10n.reminderHungry(name),
      Need.energy => l10n.reminderTired(name),
      Need.mood => l10n.reminderCuddle(name),
      Need.hygiene => l10n.reminderBath(name),
    },
    channel: l10n.reminderChannel,
  );
}
