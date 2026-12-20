import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'save.dart';
import 'save_codec.dart';

/// The one place the game reads and writes its save.
abstract interface class SaveRepository {
  /// Reads the save. Never throws: a save that can't be read is [Unreadable].
  Future<LoadResult> load();

  /// Writes [save] over the previous one. Throws if the last [load] found an
  /// [Unreadable] save, so it is never overwritten.
  Future<void> save(Save save);
}

/// Keeps the save as `save.json` in [directory], replaced atomically: each
/// save is written to a temporary file, flushed and renamed over the old one.
/// Saves run one at a time, in the order they were asked for.
class FileSaveRepository implements SaveRepository {
  FileSaveRepository(this.directory);

  /// The repository in the app support directory, created if missing.
  static Future<FileSaveRepository> open() async {
    final directory = await getApplicationSupportDirectory();
    await directory.create(recursive: true);
    return FileSaveRepository(directory);
  }

  final Directory directory;

  File get file => File('${directory.path}${Platform.pathSeparator}save.json');

  File get _temp => File('${file.path}.tmp');

  Future<void> _queue = Future.value();
  bool _locked = false;

  @override
  Future<LoadResult> load() async {
    final String text;
    try {
      if (!await file.exists()) return const NoSave();
      text = await file.readAsString();
    } on FileSystemException catch (error) {
      _locked = true;
      return Unreadable(error);
    }
    try {
      return Loaded(SaveCodec.decode(jsonDecode(text)));
    } on Object catch (error) {
      // Damaged JSON, a missing field or a newer format: all unreadable.
      _locked = true;
      return Unreadable(error);
    }
  }

  @override
  Future<void> save(Save save) {
    if (_locked) {
      return Future.error(
        StateError('The save on disk is unreadable; not overwriting it'),
      );
    }
    final json = jsonEncode(SaveCodec.encode(save));
    final write = _queue.then((_) => _write(json));
    // A failed write doesn't stop the ones after it.
    _queue = write.then((_) {}, onError: (_) {});
    return write;
  }

  Future<void> _write(String json) async {
    final temp = await _temp.open(mode: FileMode.writeOnly);
    try {
      await temp.writeString(json);
      await temp.flush();
    } finally {
      await temp.close();
    }
    await _temp.rename(file.path);
  }
}
