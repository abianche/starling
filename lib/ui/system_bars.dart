import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/pet_state.dart';
import '../game/minigames/minigame_colors.dart';
import '../game/room/room_colors.dart';
import '../state/minigame_session.dart';

/// Keeps the status and navigation bars' icons readable over [child], which
/// shows the room or a minigame under them.
class SystemBars extends ConsumerWidget {
  const SystemBars({super.key, required this.child});

  final Widget child;

  /// The navigation bar has a colour of its own only where the system keeps it
  /// apart from the app, before Android 15.
  static const room = SystemUiOverlayStyle(
    statusBarColor: Color(0x00000000),
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: roomFloor,
    systemNavigationBarIconBrightness: Brightness.dark,
  );

  static SystemUiOverlayStyle minigame(Minigame game) => switch (game) {
    Minigame.catchFruit => room.copyWith(
      systemNavigationBarColor: orchardGrass,
    ),
    Minigame.memorySong => room.copyWith(
      systemNavigationBarColor: stageFront,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
    Minigame.tugOfWar => room.copyWith(systemNavigationBarColor: fieldSand),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playing = ref.watch(
      minigameSessionProvider.select(
        (session) => session is MinigamePlaying ? session.game : null,
      ),
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: playing == null ? room : minigame(playing),
      child: child,
    );
  }
}
