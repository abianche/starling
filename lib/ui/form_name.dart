import '../art/creature.dart';
import '../domain/pet_state.dart';
import '../l10n/app_localizations.dart';

/// The name of [form]: its stage, Juvenile line or adult form.
String formName(AppLocalizations l10n, CreatureForm form) => switch (form) {
  CreatureForm.hatchling => l10n.stageHatchling,
  CreatureForm.fledgling => l10n.stageFledgling,
  CreatureForm.swift => l10n.lineSwift,
  CreatureForm.clever => l10n.lineClever,
  CreatureForm.sturdy => l10n.lineSturdy,
  CreatureForm.gentle => l10n.lineGentle,
  CreatureForm.darter => l10n.formDarter,
  CreatureForm.sage => l10n.formSage,
  CreatureForm.bulwark => l10n.formBulwark,
  CreatureForm.lumen => l10n.formLumen,
  CreatureForm.aurora => l10n.formAurora,
  CreatureForm.scrapwing => l10n.formScrapwing,
  CreatureForm.muddle => l10n.formMuddle,
  CreatureForm.brute => l10n.formBrute,
  CreatureForm.mope => l10n.formMope,
};

/// The name of [stage].
String stageName(AppLocalizations l10n, LifeStage stage) => switch (stage) {
  LifeStage.egg => l10n.stageEgg,
  LifeStage.hatchling => l10n.stageHatchling,
  LifeStage.fledgling => l10n.stageFledgling,
  LifeStage.juvenile => l10n.stageJuvenile,
  LifeStage.adult => l10n.stageAdult,
  LifeStage.elder => l10n.stageElder,
};
