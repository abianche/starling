import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/pet_name.dart';
import '../l10n/app_localizations.dart';
import '../state/pet.dart';
import 'pixel/message_panel.dart';
import 'pixel/pixel_widgets.dart';

/// Asks for the pet's name once it has hatched, until it gets one. Can't be
/// skipped: the room takes no taps meanwhile.
class NamingOverlay extends ConsumerWidget {
  const NamingOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ref.watch(petProvider.select((pet) => pet.needsName))
      ? const _NamingPanel()
      : const SizedBox.shrink();
}

class _NamingPanel extends ConsumerStatefulWidget {
  const _NamingPanel();

  @override
  ConsumerState<_NamingPanel> createState() => _NamingPanelState();
}

class _NamingPanelState extends ConsumerState<_NamingPanel> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _confirm() => ref.read(petProvider.notifier).giveName(_name.text);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final media = MediaQuery.of(context);
    // The keyboard counts as covered space, so the panel is centred above it.
    return MediaQuery(
      data: media.copyWith(
        padding: media.padding.copyWith(
          bottom: max(media.padding.bottom, media.viewInsets.bottom),
        ),
      ),
      child: MessagePanel(
        children: [
          Semantics(header: true, child: Text(l10n.namingTitle)),
          PixelTextField(
            controller: _name,
            hint: l10n.namingHint,
            maxLength: nameMaxLength,
            onSubmitted: (_) => _confirm(),
          ),
          ValueListenableBuilder(
            valueListenable: _name,
            builder: (context, value, _) => PixelButton(
              onPressed: PetName.parse(value.text) == null ? null : _confirm,
              label: l10n.namingConfirm,
            ),
          ),
        ],
      ),
    );
  }
}
