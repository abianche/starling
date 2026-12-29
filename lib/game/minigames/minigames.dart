import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/pet_state.dart';
import 'catch/catch_minigame.dart';
import 'memory_song/memory_song_minigame.dart';
import 'minigame_component.dart';
import 'tug_of_war/tug_of_war_minigame.dart';

/// How to build each playable minigame. One that isn't here yet shows as
/// coming soon in the menu.
final minigamesProvider = Provider<Map<Minigame, MinigameComponent Function()>>(
  (ref) => const {
    Minigame.catchFruit: CatchMinigame.new,
    Minigame.memorySong: MemorySongMinigame.new,
    Minigame.tugOfWar: TugOfWarMinigame.new,
  },
);
