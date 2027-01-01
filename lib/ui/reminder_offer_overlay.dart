import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_localizations.dart';
import '../state/away_note.dart';
import '../state/evolution_moment.dart';
import '../state/pet.dart';
import '../state/reminder_offer.dart';
import 'pixel/message_panel.dart';
import 'pixel/pixel_widgets.dart';

/// Asks once whether the player wants reminders, after their first time away.
/// Waits for the away note to be closed, a hatched pet to be named, the
/// evolution moment to end and a retired pet to leave.
class ReminderOfferOverlay extends ConsumerWidget {
  const ReminderOfferOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offered = ref.watch(reminderOfferProvider);
    final noteOpen = ref.watch(awayNoteProvider) != null;
    final naming = ref.watch(petProvider.select((pet) => pet.needsName));
    final evolving = ref.watch(evolutionMomentProvider) != null;
    final retired = ref.watch(petProvider.select((pet) => pet.retired));
    if (!offered || noteOpen || naming || evolving || retired) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    final offer = ref.read(reminderOfferProvider.notifier);
    return MessagePanel(
      children: [
        Text(l10n.reminderOfferBody),
        PixelButton(onPressed: offer.accept, label: l10n.reminderOfferAccept),
        PixelButton(onPressed: offer.decline, label: l10n.reminderOfferDecline),
      ],
    );
  }
}
