import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/pet_state.dart';
import '../game/room/pet_form.dart';
import '../l10n/app_localizations.dart';
import '../state/evolution_moment.dart';
import '../state/pet.dart';
import 'form_name.dart';
import 'pixel/message_panel.dart';
import 'pixel/pixel_widgets.dart';

/// Names the stage or form the pet has just grown into, under the pet, until
/// the player closes it. Shows nothing before the room has played the
/// animation.
class EvolutionOverlay extends ConsumerWidget {
  const EvolutionOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(evolutionMomentProvider) != EvolutionPhase.announced) {
      return const SizedBox.shrink();
    }
    final (name, stage, form) = ref.watch(
      petProvider.select(
        (pet) => (pet.name!, pet.stage, petForm(pet, pet.stage)),
      ),
    );
    final l10n = AppLocalizations.of(context);
    final grown = formName(l10n, form);
    return MessagePanel(
      showPet: true,
      children: [
        Semantics(
          header: true,
          child: Text(
            stage == LifeStage.elder
                ? l10n.evolutionElderTitle(name)
                : l10n.evolutionTitle(name),
          ),
        ),
        Text(
          switch (stage) {
            LifeStage.juvenile => l10n.evolutionJuvenile(grown),
            LifeStage.elder => l10n.evolutionElder(grown),
            _ => grown,
          },
        ),
        PixelButton(
          onPressed: () =>
              ref.read(evolutionMomentProvider.notifier).dismiss(stage),
          label: l10n.evolutionDismiss,
        ),
      ],
    );
  }
}
