import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_localizations.dart';
import '../state/goodbye.dart';
import '../state/pet.dart';
import 'pixel/message_panel.dart';
import 'pixel/pixel_widgets.dart';

/// Says that the Elder has laid an egg and sets off, under the Elder, until the
/// player says goodbye.
class GoodbyeOverlay extends ConsumerWidget {
  const GoodbyeOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(goodbyeProvider)) return const SizedBox.shrink();
    final name = ref.watch(petProvider.select((pet) => pet.name!));
    final l10n = AppLocalizations.of(context);
    return MessagePanel(
      showPet: true,
      children: [
        Semantics(header: true, child: Text(l10n.goodbyeTitle(name))),
        Text(l10n.goodbyeBody),
        PixelButton(
          onPressed: ref.read(goodbyeProvider.notifier).close,
          label: l10n.goodbyeDismiss,
        ),
      ],
    );
  }
}
