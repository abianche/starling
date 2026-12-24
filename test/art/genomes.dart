import 'package:starling/domain/genome.dart';

/// A plain genome to change one gene of.
const plainGenome = Genome(
  body: BodyGene.round,
  eyes: EyesGene.round,
  wings: WingsGene.folded,
  tail: TailGene.short,
  markings: MarkingsGene.speckles,
  palette: PaletteGene.moss,
);
