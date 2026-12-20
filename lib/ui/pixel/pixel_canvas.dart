import 'package:flutter/widgets.dart';

import '../../game/pixel_grid.dart';
import 'pixel_theme.dart';

/// Lays [child] out on the game's 180×320 grid, over the letterboxed game, so
/// one unit in [child] is one game pixel.
///
/// Every overlay builds on this: sizes, paddings and fonts inside are in game
/// pixels, and whole numbers land on whole physical pixels like the sprites.
/// Where a notch or system bar covers the game, [child] is inset to clear it.
class PixelCanvas extends StatelessWidget {
  const PixelCanvas({super.key, required this.child});

  final Widget child;

  /// The grid of the nearest [PixelCanvas].
  static PixelGrid gridOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_PixelScope>()!.grid;

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final safe = MediaQuery.paddingOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final grid = PixelGrid.fit(
          canvas: constraints.biggest,
          devicePixelRatio: dpr,
        );
        final size = constraints.biggest;
        final game = grid.origin & (gameResolution * grid.pixel);
        // The part of each edge under a notch or system bar, in whole game
        // pixels. Usually the letterbox already covers it.
        double inset(double covered) =>
            (covered / grid.pixel - 1e-6).ceilToDouble().clamp(0, 1e9);
        final insets = EdgeInsets.fromLTRB(
          inset(safe.left - game.left),
          inset(safe.top - game.top),
          inset(safe.right - (size.width - game.right)),
          inset(safe.bottom - (size.height - game.bottom)),
        );
        return Stack(
          children: [
            Positioned(
              left: grid.origin.dx,
              top: grid.origin.dy,
              width: gameResolution.width * grid.pixel,
              height: gameResolution.height * grid.pixel,
              child: FittedBox(
                fit: BoxFit.fill,
                child: SizedBox.fromSize(
                  size: gameResolution,
                  child: _PixelScope(
                    grid: grid,
                    child: DefaultTextStyle(
                      style: PixelText.body,
                      maxLines: 1,
                      softWrap: false,
                      child: Padding(padding: insets, child: child),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _PixelScope extends InheritedWidget {
  const _PixelScope({required this.grid, required super.child});

  final PixelGrid grid;

  @override
  bool updateShouldNotify(_PixelScope old) =>
      old.grid.scale != grid.scale ||
      old.grid.devicePixelRatio != grid.devicePixelRatio;
}
