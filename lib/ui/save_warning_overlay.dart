import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_localizations.dart';
import '../state/away_note.dart';
import '../state/evolution_moment.dart';
import '../state/minigame_session.dart';
import '../state/pet.dart';
import '../state/reminder_offer.dart';
import '../state/save_warning.dart';
import 'pixel/message_panel.dart';
import 'pixel/pixel_widgets.dart';

/// Tells the player that the pet couldn't be saved, until they close it. Waits
/// for every other panel and for the player to be done with a minigame.
class SaveWarningOverlay extends ConsumerWidget {
  const SaveWarningOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final warned = ref.watch(saveWarningProvider);
    final naming = ref.watch(petProvider.select((pet) => pet.needsName));
    final evolving = ref.watch(evolutionMomentProvider) != null;
    final inMinigames = ref.watch(minigameSessionProvider) != null;
    final noteOpen = ref.watch(awayNoteProvider) != null;
    final offered = ref.watch(reminderOfferProvider);
    final retired = ref.watch(petProvider.select((pet) => pet.retired));
    if (!warned ||
        retired ||
        naming ||
        evolving ||
        inMinigames ||
        noteOpen ||
        offered) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    return MessagePanel(
      children: [
        Semantics(header: true, child: Text(l10n.saveWarningTitle)),
        Text(l10n.saveWarningBody),
        PixelButton(
          onPressed: ref.read(saveWarningProvider.notifier).dismiss,
          label: l10n.saveWarningDismiss,
        ),
      ],
    );
  }
}
