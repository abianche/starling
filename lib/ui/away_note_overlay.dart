import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/away_topic.dart';
import '../domain/catch_up.dart';
import '../domain/pet_state.dart';
import '../l10n/app_localizations.dart';
import '../state/away_note.dart';
import '../state/pet.dart';
import 'pixel/pixel_canvas.dart';
import 'pixel/pixel_theme.dart';
import 'pixel/pixel_widgets.dart';

/// The "while you were away" note, over a dimmed room that takes no taps until
/// the note is dismissed. Shows nothing while there is no note.
class AwayNoteOverlay extends ConsumerWidget {
  const AwayNoteOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(awayNoteProvider);
    if (summary == null) return const SizedBox.shrink();
    final pet = ref.watch(petProvider);
    final l10n = AppLocalizations.of(context);
    return Stack(
      children: [
        const ModalBarrier(dismissible: false, color: PixelPalette.dim),
        PixelCanvas(
          // Fills the game and centres the panel on a whole pixel.
          child: WholePixels(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: PixelPanel(
                padding: const EdgeInsets.all(6),
                // A message, not a label: its lines wrap.
                child: DefaultTextStyle(
                  style: PixelText.body,
                  textAlign: TextAlign.center,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 6,
                    children: [
                      Semantics(header: true, child: Text(l10n.awayNoteTitle)),
                      for (final line in _lines(l10n, summary, pet)) Text(line),
                      PixelButton(
                        onPressed: ref.read(awayNoteProvider.notifier).dismiss,
                        label: l10n.awayNoteDismiss,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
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
