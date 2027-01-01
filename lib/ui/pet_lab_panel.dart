import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../art/creature.dart';
import '../art/egg.dart';
import '../domain/genome.dart';
import '../domain/seeded_random.dart';
import '../game/room/pet_sprites.dart';
import '../l10n/app_localizations.dart';
import '../state/pet_lab.dart';
import 'debug_section.dart';
import 'form_name.dart';
import 'pixel/pixel_theme.dart';
import 'pixel/pixel_widgets.dart';

/// The pet lab: makes a pet from a seed and previews it in any look and form.
/// Only the debug panel opens it. The preview and the seed stay in place while
/// the controls scroll.
class PetLabPanel extends ConsumerWidget {
  const PetLabPanel({super.key, required this.onClose});

  final VoidCallback onClose;

  static const _expressions = [
    Expression.idle,
    Expression.happy,
    Expression.sad,
    Expression.asleep,
    Expression.sick,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final shown = ref.watch(petLabProvider);
    final lab = ref.read(petLabProvider.notifier);
    final CreatureForm? form = shown.form;

    PixelButton formButton(CreatureForm? value, String label) => PixelButton(
      onPressed: form == value ? null : () => lab.showForm(value),
      label: label,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(header: true, child: Text(l10n.petLabTitle)),
            ),
            PixelButton(onPressed: onClose, label: l10n.debugClose),
          ],
        ),
        Row(
          spacing: 4,
          children: [
            PetLabPreview(
              genome: shown.genome,
              form: form,
              expression: shown.expression,
              elder: shown.elder,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.petLabSeed),
                  Text('${shown.seed}'),
                  Row(
                    spacing: 4,
                    children: [
                      PixelButton(
                        onPressed: shown.canGoBack ? lab.back : null,
                        label: '<',
                        semanticLabel: l10n.petLabBack,
                      ),
                      PixelButton(
                        onPressed: shown.canGoForward ? lab.forward : null,
                        label: '>',
                        semanticLabel: l10n.petLabForward,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        // Keeps its line while empty, so the controls don't move under a tap.
        Text(
          shown.matchesSeed ? '' : l10n.petLabChanged,
          style: const TextStyle(color: PixelPalette.lowText),
        ),
        Flexible(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _SeedField(seed: shown.seed, onEnter: lab.enter),
                Wrap(
                  spacing: 4,
                  children: [
                    PixelButton(
                      onPressed: lab.random,
                      label: l10n.petLabRandom,
                    ),
                    _CopyButton(seed: shown.seed),
                  ],
                ),
                DebugSection(
                  title: l10n.petLabLook,
                  children: [
                    for (final expression in _expressions)
                      PixelButton(
                        // The egg has no looks.
                        onPressed:
                            form == null || expression == shown.expression
                            ? null
                            : () => lab.showExpression(expression),
                        label: _expressionName(l10n, expression),
                      ),
                  ],
                ),
                DebugSection(
                  title: l10n.petLabForm,
                  children: [
                    formButton(null, l10n.stageEgg),
                    for (final value in CreatureForm.values)
                      formButton(value, formName(l10n, value)),
                    // Only an adult form grows old.
                    PixelButton(
                      onPressed: form?.isAdult ?? false
                          ? lab.toggleOldAge
                          : null,
                      label: shown.elder ? l10n.stageAdult : l10n.stageElder,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(l10n.petLabGenes),
                for (final gene in Gene.values)
                  _GeneRow(
                    name: _geneName(l10n, gene),
                    position: gene.positionIn(shown.genome),
                    count: gene.variants.length,
                    onStep: (step) => lab.changeGene(gene, step),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  static String _expressionName(AppLocalizations l10n, Expression expression) =>
      switch (expression) {
        Expression.idle => l10n.petLabIdle,
        Expression.happy => l10n.petLabHappy,
        Expression.sad => l10n.petLabSad,
        Expression.asleep => l10n.petLabAsleep,
        Expression.sick => l10n.petLabSick,
        Expression.lookUp ||
        Expression.lookLeft ||
        Expression.lookRight => throw ArgumentError.value(expression),
      };

  static String _geneName(AppLocalizations l10n, Gene gene) => switch (gene) {
    Gene.body => l10n.geneBody,
    Gene.eyes => l10n.geneEyes,
    Gene.wings => l10n.geneWings,
    Gene.tail => l10n.geneTail,
    Gene.markings => l10n.geneMarkings,
    Gene.palette => l10n.genePalette,
  };
}

/// Copies [seed], and says so until another seed is shown.
class _CopyButton extends StatefulWidget {
  const _CopyButton({required this.seed});

  final int seed;

  @override
  State<_CopyButton> createState() => _CopyButtonState();
}

class _CopyButtonState extends State<_CopyButton> {
  bool _copied = false;

  @override
  void didUpdateWidget(_CopyButton old) {
    super.didUpdateWidget(old);
    if (old.seed != widget.seed) _copied = false;
  }

  Future<void> _copy() async {
    final seed = widget.seed;
    await Clipboard.setData(ClipboardData(text: '$seed'));
    if (mounted && widget.seed == seed) setState(() => _copied = true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      liveRegion: _copied,
      child: PixelButton(
        onPressed: () => unawaited(_copy()),
        label: _copied ? l10n.petLabCopied : l10n.petLabCopy,
      ),
    );
  }
}

/// The field to type a seed in, with a message after an invalid one until
/// another seed is shown.
class _SeedField extends StatefulWidget {
  const _SeedField({required this.seed, required this.onEnter});

  /// The seed shown.
  final int seed;

  /// Returns whether the text was a valid seed.
  final bool Function(String text) onEnter;

  @override
  State<_SeedField> createState() => _SeedFieldState();
}

class _SeedFieldState extends State<_SeedField> {
  final _text = TextEditingController();
  bool _invalid = false;

  @override
  void didUpdateWidget(_SeedField old) {
    super.didUpdateWidget(old);
    if (old.seed != widget.seed) _invalid = false;
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _enter() {
    final valid = widget.onEnter(_text.text);
    if (valid) {
      _text.clear();
      FocusManager.instance.primaryFocus?.unfocus();
    }
    setState(() => _invalid = !valid);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          spacing: 4,
          children: [
            PixelTextField(
              controller: _text,
              hint: l10n.petLabSeedHint,
              // Longer than any seed, so a number that's too long is refused
              // rather than cut into another seed.
              maxLength: 20,
              width: 90,
              autofocus: false,
              keyboardType: TextInputType.number,
              onSubmitted: (_) => _enter(),
            ),
            PixelButton(onPressed: _enter, label: l10n.petLabShow),
          ],
        ),
        if (_invalid)
          Semantics(
            liveRegion: true,
            child: Text(
              l10n.petLabInvalidSeed(SeededRandom.maxSeed),
              style: const TextStyle(color: PixelPalette.lowText),
            ),
          ),
      ],
    );
  }
}

/// A gene's name and the position of its variant, between two arrows.
class _GeneRow extends StatelessWidget {
  const _GeneRow({
    required this.name,
    required this.position,
    required this.count,
    required this.onStep,
  });

  final String name;
  final int position;
  final int count;
  final ValueChanged<int> onStep;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      children: [
        Expanded(child: Text(name)),
        PixelButton(
          onPressed: () => onStep(-1),
          label: '<',
          semanticLabel: l10n.petLabPreviousVariant(name),
        ),
        SizedBox(
          width: 36,
          child: Text('${position + 1}/$count', textAlign: TextAlign.center),
        ),
        PixelButton(
          onPressed: () => onStep(1),
          label: '>',
          semanticLabel: l10n.petLabNextVariant(name),
        ),
      ],
    );
  }
}

/// The pet of [genome] at one game pixel per dot: the egg when [form] is null.
/// Keeps the last drawing until the next one is ready.
class PetLabPreview extends StatefulWidget {
  const PetLabPreview({
    super.key,
    required this.genome,
    required this.form,
    required this.expression,
    required this.elder,
  });

  final Genome genome;
  final CreatureForm? form;
  final Expression expression;
  final bool elder;

  @override
  State<PetLabPreview> createState() => _PetLabPreviewState();
}

class _PetLabPreviewState extends State<PetLabPreview> {
  ui.Image? _image;

  @override
  void initState() {
    super.initState();
    unawaited(_draw());
  }

  @override
  void didUpdateWidget(PetLabPreview old) {
    super.didUpdateWidget(old);
    if (old.genome != widget.genome ||
        old.form != widget.form ||
        old.expression != widget.expression ||
        old.elder != widget.elder) {
      unawaited(_draw());
    }
  }

  Future<void> _draw() async {
    final drawn = widget;
    final form = drawn.form;
    final image = await gridImage(
      form == null
          ? egg(drawn.genome.palette)
          : creature(
              genome: drawn.genome,
              form: form,
              expression: drawn.expression,
              elder: drawn.elder,
            ),
    );
    // Closed, or asked for another pet in the meantime.
    if (!mounted || !_shows(drawn)) {
      image.dispose();
      return;
    }
    final old = _image;
    setState(() => _image = image);
    old?.dispose();
  }

  bool _shows(PetLabPreview drawn) =>
      drawn.genome == widget.genome &&
      drawn.form == widget.form &&
      drawn.expression == widget.expression &&
      drawn.elder == widget.elder;

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RawImage(
    image: _image,
    width: 64,
    height: 64,
    fit: BoxFit.fill,
    filterQuality: FilterQuality.none,
  );
}
