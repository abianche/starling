import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/debug_edit.dart';
import '../domain/pet_state.dart';
import '../l10n/app_localizations.dart';
import '../state/clock.dart';
import '../state/debug_tools.dart';
import '../state/minigame_session.dart';
import '../state/pet.dart';
import 'debug_growth.dart';
import 'debug_section.dart';
import 'need_bars_overlay.dart';
import 'pet_lab_panel.dart';
import 'pixel/above_keyboard.dart';
import 'pixel/pixel_canvas.dart';
import 'pixel/pixel_theme.dart';
import 'pixel/pixel_widgets.dart';

/// The debug panel and the button that opens it, under the need bars. It shows
/// the pet's age and next stages, jumps in time and speeds it up, sets the
/// pet's state and opens the pet lab.
/// Hidden during a minigame. `main` only adds it when the debug tools are enabled.
class DebugPanelOverlay extends ConsumerStatefulWidget {
  const DebugPanelOverlay({super.key});

  /// Where the need bars end, in game pixels from the top.
  static const double _needBarsBottom = 84;

  @override
  ConsumerState<DebugPanelOverlay> createState() => _DebugPanelOverlayState();
}

class _DebugPanelOverlayState extends ConsumerState<DebugPanelOverlay> {
  bool _open = false;
  bool _labOpen = false;

  void _setOpen(bool open) => setState(() => _open = open);

  void _setLabOpen(bool open) => setState(() => _labOpen = open);

  @override
  Widget build(BuildContext context) {
    final playing = ref.watch(
      minigameSessionProvider.select((session) => session is MinigamePlaying),
    );
    if (playing) return const SizedBox.shrink();
    if (!_open) {
      return PixelCanvas(
        child: Align(
          alignment: Alignment.topRight,
          child: Padding(
            padding: const EdgeInsets.only(
              top: DebugPanelOverlay._needBarsBottom,
              right: 4,
            ),
            child: PixelButton(
              onPressed: () => _setOpen(true),
              label: AppLocalizations.of(context).debugTitle,
            ),
          ),
        ),
      );
    }
    return Stack(
      children: [
        const ModalBarrier(dismissible: false, color: PixelPalette.dim),
        AboveKeyboard(
          child: PixelCanvas(
            child: WholePixels(
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: PixelPanel(
                  child: _labOpen
                      ? PetLabPanel(onClose: () => _setLabOpen(false))
                      : _Panel(
                          onClose: () => _setOpen(false),
                          onOpenLab: () => _setLabOpen(true),
                        ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Panel extends ConsumerWidget {
  const _Panel({required this.onClose, required this.onOpenLab});

  final VoidCallback onClose;
  final VoidCallback onOpenLab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final pet = ref.watch(petProvider);
    final tools = ref.read(debugToolsProvider);
    final health = DebugHealth.of(pet);
    final speed = ref.watch(gameTimeProvider.select((time) => time.speed));

    PixelButton healthButton(DebugHealth value, String label) => PixelButton(
      onPressed: health == value ? null : () => tools.setHealth(value),
      label: label,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(header: true, child: Text(l10n.debugTitle)),
            ),
            PixelButton(onPressed: onClose, label: l10n.debugClose),
          ],
        ),
        Flexible(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const DebugGrowth(),
                DebugSection(
                  title: l10n.debugJump,
                  children: [
                    PixelButton(
                      onPressed: () => tools.jump(const Duration(minutes: 10)),
                      label: l10n.debugJumpMinutes(10),
                    ),
                    for (final hours in const [2, 12])
                      PixelButton(
                        onPressed: () => tools.jump(Duration(hours: hours)),
                        label: l10n.debugJumpHours(hours),
                      ),
                    PixelButton(
                      onPressed: tools.jumpToBedtime,
                      label: l10n.debugJumpBedtime,
                    ),
                    PixelButton(
                      onPressed: tools.jumpToWakeUp,
                      label: l10n.debugJumpWakeUp,
                    ),
                  ],
                ),
                DebugSection(
                  title: l10n.debugSpeed,
                  children: [
                    for (final value in timeSpeeds)
                      PixelButton(
                        onPressed: value == speed
                            ? null
                            : () => tools.setSpeed(value),
                        label: l10n.debugSpeedTimes(value),
                      ),
                  ],
                ),
                if (!pet.isEgg)
                  for (final need in Need.values)
                    _NeedSlider(
                      label: NeedBar.labelOf(l10n, need),
                      value: pet.valueOf(need),
                      onChanged: (value) => tools.setNeed(need, value),
                    ),
                DebugSection(
                  title: l10n.debugCoins(pet.coins),
                  children: [
                    PixelButton(onPressed: () => tools.setCoins(0), label: '0'),
                    for (final more in const [1, 10, 100])
                      PixelButton(
                        onPressed: () => tools.setCoins(pet.coins + more),
                        label: '+$more',
                      ),
                  ],
                ),
                if (!pet.isEgg) ...[
                  DebugSection(
                    title: l10n.debugRest,
                    children: [
                      PixelButton(
                        onPressed: pet.rest == Rest.awake
                            ? null
                            : () => tools.setNapping(false),
                        label: l10n.debugAwake,
                      ),
                      PixelButton(
                        onPressed: pet.rest == Rest.napping
                            ? null
                            : () => tools.setNapping(true),
                        label: l10n.debugNapping,
                      ),
                    ],
                  ),
                  DebugSection(
                    title: l10n.debugHealth,
                    children: [
                      healthButton(DebugHealth.well, l10n.debugWell),
                      healthButton(DebugHealth.sick, l10n.debugSick),
                      healthButton(DebugHealth.medicated, l10n.debugMedicated),
                    ],
                  ),
                ],
                DebugSection(
                  title: l10n.debugStartOver,
                  children: [
                    PixelButton(
                      onPressed: tools.reset,
                      label: l10n.debugNewEgg,
                    ),
                  ],
                ),
                DebugSection(
                  title: l10n.petLabTitle,
                  children: [
                    PixelButton(
                      onPressed: onOpenLab,
                      label: l10n.debugOpenPetLab,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// A need's bar, set by a tap or a horizontal drag. A drag reports its value
/// once, when it ends, so it saves once.
class _NeedSlider extends StatefulWidget {
  const _NeedSlider({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  State<_NeedSlider> createState() => _NeedSliderState();
}

class _NeedSliderState extends State<_NeedSlider> {
  static const double _barWidth = 80;

  /// The value under the finger during a drag.
  int? _dragged;

  // The bar's frame takes one pixel at each end.
  int _valueAt(Offset position) =>
      ((position.dx - 1) / (_barWidth - 2) * statMax).round().clamp(
        statMin,
        statMax,
      );

  void _drag(Offset position) => setState(() => _dragged = _valueAt(position));

  void _endDrag() {
    final value = _dragged;
    setState(() => _dragged = null);
    if (value != null) widget.onChanged(value);
  }

  @override
  Widget build(BuildContext context) {
    final value = _dragged ?? widget.value;
    final tap = (PixelButton.minTapSize / PixelCanvas.gridOf(context).pixel)
        .ceilToDouble();
    return Row(
      spacing: 4,
      children: [
        SizedBox(width: NeedBar.labelWidth, child: Text(widget.label)),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (details) =>
              widget.onChanged(_valueAt(details.localPosition)),
          onHorizontalDragStart: (details) => _drag(details.localPosition),
          onHorizontalDragUpdate: (details) => _drag(details.localPosition),
          onHorizontalDragEnd: (_) => _endDrag(),
          onHorizontalDragCancel: () => setState(() => _dragged = null),
          child: WholePixels(
            minSize: Size(_barWidth, tap),
            child: PixelBar(value: value / statMax, width: _barWidth),
          ),
        ),
        Text('$value'),
      ],
    );
  }
}
