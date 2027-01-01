/// The colours of each palette gene.
library;

import 'dart:math' as math;

import '../domain/genome.dart';
import 'pixels.dart';

/// The colours of one plumage.
class Palette {
  const Palette({
    required this.dark,
    required this.mid,
    required this.light,
    required this.belly,
    required this.bellyShade,
    required this.speck,
    required this.accent,
    this.cheek = '#EF8AA8',
  });

  /// The plumage, from shade to light.
  final String dark, mid, light;

  final String belly, bellyShade;

  /// Speckles and pale feather tips.
  final String speck;

  /// Markings, in a colour of their own.
  final String accent;

  final String cheek;

  /// This plumage faded with age. The accent fades less, so markings still
  /// show.
  Palette get silvered {
    String fade(String colour, double by) => mix(colour, '#DCDFE8', by);
    return Palette(
      dark: fade(dark, 0.3),
      mid: fade(mid, 0.45),
      light: fade(light, 0.6),
      belly: fade(belly, 0.45),
      bellyShade: fade(bellyShade, 0.45),
      speck: speck,
      accent: fade(accent, 0.25),
      cheek: cheek,
    );
  }

  /// The dark and the pale line closed eyes and sad brows can be drawn with.
  static const darkLine = ink, paleLine = '#F7F3FF';

  /// The colour of closed eyes drawn on [surface]: whichever of a dark and a
  /// pale line stands out most against all of it.
  static String eyeLine(List<String> surface) {
    double worst(String line) =>
        surface.map((colour) => contrast(line, colour)).reduce(math.min);
    return worst(darkLine) >= worst(paleLine) ? darkLine : paleLine;
  }
}

const palettes = <PaletteGene, Palette>{
  PaletteGene.plum: Palette(
    dark: '#2A1F44',
    mid: '#45366E',
    light: '#6A56A0',
    belly: '#A08DDB', //
    bellyShade: '#7C68B8',
    speck: '#E8E4F7',
    accent: '#E9B44C',
  ),
  PaletteGene.lagoon: Palette(
    dark: '#173F55',
    mid: '#2A6583',
    light: '#417F9F',
    belly: '#9ADBEE', //
    bellyShade: '#6DBBD4',
    speck: '#E8F6FB',
    accent: '#F2A07B',
  ),
  PaletteGene.moss: Palette(
    dark: '#24472D',
    mid: '#376D43',
    light: '#4F8459',
    belly: '#D2EDBE', //
    bellyShade: '#A6D18F',
    speck: '#F0FAE8',
    accent: '#E8C65A',
  ),
  PaletteGene.chestnut: Palette(
    dark: '#5E2E15',
    mid: '#94491F',
    light: '#B06030',
    belly: '#F6D9AE', //
    bellyShade: '#E0B47E',
    speck: '#FFF1DC',
    accent: '#3E2417',
    cheek: '#E5706A',
  ),
  PaletteGene.frost: Palette(
    dark: '#5D74A6',
    mid: '#8FA6D6',
    light: '#C2D3F5',
    belly: '#FFFFFF', //
    bellyShade: '#E3E9F7',
    speck: '#FFFFFF',
    accent: '#4E6FC4',
    cheek: '#F2A0B8',
  ),
  PaletteGene.blossom: Palette(
    dark: '#B86E97',
    mid: '#E9A7C9',
    light: '#F8D0E3',
    belly: '#FFF3CC', //
    bellyShade: '#F2DDA0',
    speck: '#FFFFFF',
    accent: '#C2487F',
    cheek: '#F07A9E',
  ),
  PaletteGene.slate: Palette(
    dark: '#2E3A43',
    mid: '#4B5B66',
    light: '#61737E',
    belly: '#B3C3C9', //
    bellyShade: '#93A5AD',
    speck: '#D5DEE2',
    accent: '#E07A4F',
    cheek: '#C9909E',
  ),
  PaletteGene.midnight: Palette(
    dark: '#12183A',
    mid: '#232E63',
    light: '#3A4A8F',
    belly: '#7F92D9', //
    bellyShade: '#6073BD',
    speck: '#F4E9A6',
    accent: '#F0D45C',
  ),
  PaletteGene.ember: Palette(
    dark: '#4A1512',
    mid: '#8C2A1E',
    light: '#B5432B',
    belly: '#FFC46B', //
    bellyShade: '#F09C45',
    speck: '#FFE9B8',
    accent: '#FFB02E',
  ),
  PaletteGene.sunflower: Palette(
    dark: '#B87A12',
    mid: '#EDB52C',
    light: '#FBD968',
    belly: '#FFF6D2', //
    bellyShade: '#F4E0A0',
    speck: '#FFFFFF',
    accent: '#6E4218',
    cheek: '#F08A6A',
  ),
  PaletteGene.cherry: Palette(
    dark: '#5A1030',
    mid: '#9C2348',
    light: '#BC3C5F',
    belly: '#FFD3D6', //
    bellyShade: '#F0A9B2',
    speck: '#FFF0F0',
    accent: '#4C1634',
    cheek: '#FF9DB0',
  ),
  PaletteGene.mint: Palette(
    dark: '#4C9A85',
    mid: '#86D0B8',
    light: '#B8EBD8',
    belly: '#FFFFFF', //
    bellyShade: '#DDF3EA',
    speck: '#FFFFFF',
    accent: '#2F7D74',
    cheek: '#F6A5B5',
  ),
  PaletteGene.lavender: Palette(
    dark: '#8A74B8',
    mid: '#BBA6E3',
    light: '#DBCDF5',
    belly: '#FFF4FB', //
    bellyShade: '#EFDDF0',
    speck: '#FFFFFF',
    accent: '#7450B5',
    cheek: '#F29AC0',
  ),
  PaletteGene.peach: Palette(
    dark: '#CE7A52',
    mid: '#F5AF85',
    light: '#FFD2B3',
    belly: '#FFF5E6', //
    bellyShade: '#FBE0C6',
    speck: '#FFFFFF',
    accent: '#B9503C',
    cheek: '#F27C7C',
  ),
  PaletteGene.cocoa: Palette(
    dark: '#2E1B14',
    mid: '#523327',
    light: '#71493A',
    belly: '#D9B79A', //
    bellyShade: '#BB9377',
    speck: '#F3E2D0',
    accent: '#F0C9A0',
  ),
  PaletteGene.sand: Palette(
    dark: '#A58A5C',
    mid: '#D3BA88',
    light: '#EBDAB2',
    belly: '#FFFBEF', //
    bellyShade: '#F0E6CC',
    speck: '#FFFFFF',
    accent: '#7A5636',
    cheek: '#EE9A8A',
  ),
  PaletteGene.coral: Palette(
    dark: '#B8483F',
    mid: '#F08272',
    light: '#FFAE9C',
    belly: '#FFEFE2', //
    bellyShade: '#FAD3C2',
    speck: '#FFFFFF',
    accent: '#2C7F8C',
    cheek: '#FF6F7D',
  ),
  PaletteGene.teal: Palette(
    dark: '#0E3F40',
    mid: '#166264',
    light: '#247E7D',
    belly: '#A9EBDD', //
    bellyShade: '#74CDBF',
    speck: '#E6FBF6',
    accent: '#F27F9B',
  ),
  PaletteGene.olive: Palette(
    dark: '#3A3D18',
    mid: '#5E6328',
    light: '#777C38',
    belly: '#E9E3A6', //
    bellyShade: '#CBC57E',
    speck: '#F8F5D6',
    accent: '#C4552D',
  ),
  PaletteGene.berry: Palette(
    dark: '#3F123F',
    mid: '#732A70',
    light: '#96438F',
    belly: '#F3B6E3', //
    bellyShade: '#D88CC8',
    speck: '#FCE6F7',
    accent: '#5ED1C2',
  ),
  PaletteGene.sky: Palette(
    dark: '#3E8CBC',
    mid: '#79C1E8',
    light: '#B0E0F8',
    belly: '#FFFFFF', //
    bellyShade: '#DDF0FA',
    speck: '#FFFFFF',
    accent: '#F2C230',
    cheek: '#F59CB4',
  ),
  PaletteGene.snow: Palette(
    dark: '#9AA6B8',
    mid: '#CFD8E4',
    light: '#F0F4FA',
    belly: '#FFFFFF', //
    bellyShade: '#E6EBF2',
    speck: '#FFFFFF',
    accent: '#5B6478',
    cheek: '#F5A9BA',
  ),
  PaletteGene.charcoal: Palette(
    dark: '#17171D',
    mid: '#2C2C36',
    light: '#454552',
    belly: '#8D8D9C', //
    bellyShade: '#6E6E7D',
    speck: '#F2F2F5',
    accent: '#D8433F',
    cheek: '#C8798C',
  ),
  PaletteGene.lime: Palette(
    dark: '#6A9A24',
    mid: '#A5D044',
    light: '#CDEB7C',
    belly: '#FBFFE2', //
    bellyShade: '#E4F2B6',
    speck: '#FFFFFF',
    accent: '#2F7A3C',
    cheek: '#F2958F',
  ),
};
