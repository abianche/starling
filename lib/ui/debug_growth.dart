import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/growth.dart';
import '../l10n/app_localizations.dart';
import '../state/clock.dart';
import '../state/pet.dart';
import 'form_name.dart';

/// The pet's age and when it reaches each stage still to come, or the time
/// left until the egg hatches, in the debug panel.
class DebugGrowth extends ConsumerStatefulWidget {
  const DebugGrowth({super.key});

  @override
  ConsumerState<DebugGrowth> createState() => _DebugGrowthState();
}

class _DebugGrowthState extends ConsumerState<DebugGrowth> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    // Its own timer, because the pet provider only notifies when the pet
    // changes, not when time passes.
    _timer = Timer.periodic(petTickInterval, (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final pet = ref.watch(petProvider);
    final now = ref.watch(clockProvider)();

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (pet.egg case final egg?)
            Text(l10n.debugHatchesIn(_minutesLeft(egg.hatchesAt, now))),
          if (pet.hatchedAt case final hatchedAt?)
            Text(
              l10n.debugAge(
                _duration(l10n, now.difference(hatchedAt).inMinutes),
              ),
            ),
          for (final (:stage, :due) in Growth.stagesToCome(pet, now)) ...[
            Text(
              l10n.debugStageIn(
                stageName(l10n, stage),
                _duration(l10n, _minutesLeft(due, now)),
              ),
            ),
            Text(l10n.debugStageDue(due.toLocal())),
          ],
        ],
      ),
    );
  }

  /// Rounded up, so it only gets to 0 when [due] comes. An egg can be past it
  /// until the pet's next tick.
  static int _minutesLeft(DateTime due, DateTime now) => due.isAfter(now)
      ? (due.difference(now).inMicroseconds / Duration.microsecondsPerMinute)
            .ceil()
      : 0;

  static String _duration(AppLocalizations l10n, int minutes) {
    final time = Duration(minutes: minutes);
    return l10n.debugDuration(
      time.inDays,
      time.inHours % Duration.hoursPerDay,
      time.inMinutes % Duration.minutesPerHour,
    );
  }
}
