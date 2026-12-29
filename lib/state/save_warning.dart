import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether to tell the player that the pet couldn't be saved.
final saveWarningProvider = NotifierProvider<SaveWarning, bool>(
  SaveWarning.new,
);

/// Warns once when saves start failing, and again only if they fail after one
/// that worked: with a full disk every action fails, and a warning after each
/// of them would stop the player from playing.
class SaveWarning extends Notifier<bool> {
  bool _failing = false;

  @override
  bool build() => false;

  void saveFailed() {
    if (_failing) return;
    _failing = true;
    state = true;
  }

  /// Also takes back a warning still open: everything is saved now.
  void saveWorked() {
    _failing = false;
    state = false;
  }

  void dismiss() => state = false;
}
