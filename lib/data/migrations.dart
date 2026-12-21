/// The save format version this build writes.
const int saveFormatVersion = 1;

/// A step that turns a save of one format version into the next.
typedef Migration = Map<String, Object?> Function(Map<String, Object?> json);

/// The migration steps, in order: `migrations[i]` turns version `i + 1` into
/// `i + 2`. A released version is never edited; a format change bumps
/// [saveFormatVersion] and adds its step here.
const List<Migration> migrations = [];

/// [json] brought up to [saveFormatVersion] by running each step from its
/// own version on. Throws a [FormatException] for a version this build can't
/// read: missing, below 1, or newer than [saveFormatVersion].
Map<String, Object?> migrate(Map<String, Object?> json) {
  assert(migrations.length == saveFormatVersion - 1);
  final version = json['formatVersion'];
  if (version is! int || version < 1 || version > saveFormatVersion) {
    throw FormatException('Unsupported save format version', version);
  }
  var current = json;
  for (final step in migrations.skip(version - 1)) {
    current = step(current);
  }
  return current;
}
