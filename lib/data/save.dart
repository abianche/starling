import '../domain/pet_state.dart';

/// What a save holds: the pet and the time it was last simulated to.
class Save {
  const Save({required this.pet, required this.lastSeen});

  final PetState pet;

  /// When the pet was last brought up to date; the next start catches up
  /// from here.
  final DateTime lastSeen;

  @override
  bool operator ==(Object other) =>
      other is Save && other.pet == pet && other.lastSeen == lastSeen;

  @override
  int get hashCode => Object.hash(pet, lastSeen);

  @override
  String toString() => 'Save($pet, lastSeen: $lastSeen)';
}

/// What loading the save found.
sealed class LoadResult {
  const LoadResult();
}

/// There is no save yet: a new game.
final class NoSave extends LoadResult {
  const NoSave();
}

/// The save was read.
final class Loaded extends LoadResult {
  const Loaded(this.save);

  final Save save;
}

/// A save exists but can't be read (damaged, or from a newer version of the
/// game). It is kept as it is and never overwritten.
final class Unreadable extends LoadResult {
  const Unreadable(this.error);

  final Object error;
}
