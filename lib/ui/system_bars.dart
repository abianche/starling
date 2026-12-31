import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../game/room/room_colors.dart';
import '../state/minigame_session.dart';

/// Keeps the status and navigation bars' icons readable over [child]: dark on
/// the room, light around a minigame, which is black.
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

  static const minigame = SystemUiOverlayStyle(
    statusBarColor: Color(0x00000000),
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: Color(0xFF000000),
    systemNavigationBarIconBrightness: Brightness.light,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playing = ref.watch(
      minigameSessionProvider.select((session) => session is MinigamePlaying),
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: playing ? minigame : room,
      child: child,
    );
  }
}
