import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/away_topic.dart';
import '../domain/catch_up.dart';
import '../domain/pet_state.dart';
import '../l10n/app_localizations.dart';
import '../state/away_note.dart';
import '../state/evolution_moment.dart';
import '../state/minigame_session.dart';
import '../state/pet.dart';
import 'pixel/message_panel.dart';
import 'pixel/pixel_widgets.dart';

/// The "while you were away" note, over a dimmed room that takes no taps until
/// the note is dismissed. Shows nothing while there is no note, and waits for a
/// pet that hatched meanwhile to be named, for the evolution moment and for the
/// player to be done with a minigame. The goodbye to a retired pet replaces it.
class AwayNoteOverlay extends ConsumerWidget {
  const AwayNoteOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(awayNoteProvider);
    if (summary == null) return const SizedBox.shrink();
    final pet = ref.watch(petProvider);
    final evolving = ref.watch(evolutionMomentProvider) != null;
    final inMinigames = ref.watch(minigameSessionProvider) != null;
    if (pet.needsName || pet.retired || evolving || inMinigames) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    return MessagePanel(
      children: [
        Semantics(header: true, child: Text(l10n.awayNoteTitle)),
        for (final line in _lines(l10n, summary, pet)) Text(line),
        PixelButton(
          onPressed: ref.read(awayNoteProvider.notifier).dismiss,
          label: l10n.awayNoteDismiss,
        ),
      ],
    );
  }

  /// How the pet slept, if it did, then the one thing that matters most now
  /// ([AwayTopic]). Reads the live [pet], so a note left open stays true.
  static List<String> _lines(
    AppLocalizations l10n,
    AwaySummary summary,
    PetState pet,
  ) {
    return [
      if (pet.asleep)
        l10n.awayNoteAsleep
      else if (summary.slept || summary.after.asleep)
        l10n.awayNoteSlept,
      ?switch (AwayTopic.of(pet)) {
        AwayTopic.needsMedicine => l10n.awayNoteSick,
        AwayTopic.needsRest =>
          pet.asleep ? l10n.awayNoteHealing : l10n.awayNoteResting,
        AwayTopic.lowFullness => l10n.awayNoteHungry,
        AwayTopic.lowEnergy => l10n.awayNoteTired,
        AwayTopic.lowMood => l10n.awayNoteCuddle,
        AwayTopic.lowHygiene => l10n.awayNoteBath,
        AwayTopic.well => l10n.awayNoteWell,
        null => null,
      },
    ];
  }
}
