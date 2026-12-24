import 'pet_state.dart';

/// The Juvenile care quality from which an Adult is well cared for, which
/// Aurora needs too.
const int wellCaredForMark = 60;

/// Aurora's marks: at least this Bond, and no growth stat below the other.
const int auroraBond = 90;
const int auroraLowestStat = 40;

/// The evolution rules: play picks the line, care picks the outcome.
abstract final class Evolution {
  /// The line of a new Juvenile: the one of its highest growth stat. Ties go
  /// to Bond, then Smarts, then Agility, then Strength.
  static Line line({
    required int agility,
    required int smarts,
    required int strength,
    required int bond,
  }) {
    var (best, highest) = (Line.gentle, bond);
    for (final (line, value) in [
      (Line.clever, smarts),
      (Line.swift, agility),
      (Line.sturdy, strength),
    ]) {
      if (value > highest) (best, highest) = (line, value);
    }
    return best;
  }

  /// The form of a new Adult of [line] that finished its Juvenile stage with
  /// [careQuality]. Aurora can be reached from any line, but only well cared
  /// for.
  static AdultForm form({
    required Line line,
    required int careQuality,
    required int agility,
    required int smarts,
    required int strength,
    required int bond,
  }) {
    final wellCaredFor = careQuality >= wellCaredForMark;
    if (wellCaredFor &&
        bond >= auroraBond &&
        [agility, smarts, strength].every((s) => s >= auroraLowestStat)) {
      return AdultForm.aurora;
    }
    return switch (line) {
      Line.swift => wellCaredFor ? AdultForm.darter : AdultForm.scrapwing,
      Line.clever => wellCaredFor ? AdultForm.sage : AdultForm.muddle,
      Line.sturdy => wellCaredFor ? AdultForm.bulwark : AdultForm.brute,
      Line.gentle => wellCaredFor ? AdultForm.lumen : AdultForm.mope,
    };
  }
}
