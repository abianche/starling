import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_localizations.dart';
import '../state/steering.dart';
import 'pixel/pixel_theme.dart';
import 'pixel/pixel_widgets.dart';

/// The buttons that move the basket in Catch, one in each bottom corner, on the
/// ground under the play area. Goes in a `PixelCanvas`.
class CatchControls extends StatelessWidget {
  const CatchControls({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _SteerButton(Steer.left, symbol: '<', label: l10n.catchMoveLeft),
            _SteerButton(
              Steer.right,
              symbol: '>',
              label: l10n.catchMoveRight,
            ),
          ],
        ),
      ),
    );
  }
}

/// Steers for as long as a finger that landed on it stays down, even if it
/// slides off.
class _SteerButton extends ConsumerStatefulWidget {
  const _SteerButton(this.steer, {required this.symbol, required this.label});

  final Steer steer;
  final String symbol;

  /// Read by screen readers instead of [symbol].
  final String label;

  @override
  ConsumerState<_SteerButton> createState() => _SteerButtonState();
}

class _SteerButtonState extends ConsumerState<_SteerButton> {
  /// The fingers holding it.
  final Set<int> _fingers = {};

  void _press(PointerDownEvent event) {
    setState(() => _fingers.add(event.pointer));
    ref.read(steeringProvider.notifier).press(widget.steer);
  }

  void _lift(PointerEvent event) {
    setState(() => _fingers.remove(event.pointer));
    if (_fingers.isEmpty) {
      ref.read(steeringProvider.notifier).release(widget.steer);
    }
  }

  @override
  Widget build(BuildContext context) {
    final held = _fingers.isNotEmpty;
    return Semantics(
      button: true,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: _press,
        onPointerUp: _lift,
        onPointerCancel: _lift,
        child: CustomPaint(
          painter: PixelFramePainter(
            fill: PixelPalette.button,
            light: held ? null : PixelPalette.buttonLight,
            shade: held ? null : PixelPalette.buttonShade,
          ),
          child: SizedBox(
            width: 64,
            height: 32,
            child: Padding(
              padding: EdgeInsets.only(top: held ? 1 : 0),
              child: Center(
                child: Text(
                  widget.symbol,
                  semanticsLabel: widget.label,
                  style: const TextStyle(fontSize: PixelText.size * 2),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
