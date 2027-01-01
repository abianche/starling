/// The creature's animations and gestures: which drawings follow each other, and
/// for how long.
library;

import 'creature.dart';

/// One frame: the face, the pose and how many seconds it's shown for.
typedef Frame = (Expression expression, Pose pose, double time);

/// How many times longer an Elder takes over each frame.
const elderSlowness = 1.5;

/// The animation of each look the game shows. They all loop.
const animations = <Expression, List<Frame>>{
  // Only breathes: a [Gesture] comes in between now and then.
  Expression.idle: [
    (Expression.idle, Pose.rest, 1.2),
    (Expression.idle, Pose.low, 1.2),
  ],
  // One hop with its wings open, then breathes for a few seconds. Its smiling eyes are closed
  // already, so it doesn't blink.
  Expression.happy: [
    (Expression.happy, Pose.crouch, 0.12),
    (Expression.happy, Pose.rising, 0.08),
    (Expression.happy, Pose.top, 0.16),
    (Expression.happy, Pose.rising, 0.08),
    (Expression.happy, Pose.crouch, 0.12),
    (Expression.happy, Pose.rest, 0.9),
    (Expression.happy, Pose.low, 0.9),
    (Expression.happy, Pose.rest, 0.9),
    (Expression.happy, Pose.low, 0.9),
    (Expression.happy, Pose.rest, 0.9),
  ],
  // Breathes more slowly than when awake.
  Expression.asleep: [
    (Expression.asleep, Pose.rest, 1.8),
    (Expression.asleep, Pose.low, 1.8),
  ],
  Expression.sad: [
    (Expression.sad, Pose.uprightFromRight, 0.5),
    (Expression.sad, Pose.leanLeft, 0.5),
    (Expression.sad, Pose.leanFarLeft, 0.9),
    (Expression.sad, Pose.backFromLeft, 0.5),
    (Expression.sad, Pose.uprightFromLeft, 0.5),
    (Expression.sad, Pose.leanRight, 0.5),
    (Expression.sad, Pose.leanFarRight, 0.9),
    (Expression.sad, Pose.backFromRight, 0.5),
  ],
  Expression.sick: [
    (Expression.sick, Pose.uprightFromRight, 0.5),
    (Expression.sick, Pose.leanLeft, 0.5),
    (Expression.sick, Pose.leanFarLeft, 0.9),
    (Expression.sick, Pose.backFromLeft, 0.5),
    (Expression.sick, Pose.uprightFromLeft, 0.5),
    (Expression.sick, Pose.leanRight, 0.5),
    (Expression.sick, Pose.leanFarRight, 0.9),
    (Expression.sick, Pose.backFromRight, 0.5),
  ],
};

/// What an idle creature does once in a while, between two breaths.
enum Gesture {
  blink([
    // Closed eyes are all that differs when asleep.
    (Expression.asleep, Pose.rest, 0.15),
  ]),
  lookAround([
    (Expression.lookLeft, Pose.rest, 0.8),
    (Expression.idle, Pose.rest, 0.2),
    (Expression.lookRight, Pose.rest, 0.8),
  ]),
  // Each way and back takes 0.4 seconds, which is under three a second.
  wingShuffle([
    (Expression.idle, Pose.wingsOut, 0.2),
    (Expression.idle, Pose.rest, 0.2),
    (Expression.idle, Pose.wingsOut, 0.2),
  ]),
  tailWag([
    (Expression.idle, Pose.tailUp, 0.2),
    (Expression.idle, Pose.tailDown, 0.2),
    (Expression.idle, Pose.tailUp, 0.2),
    (Expression.idle, Pose.tailDown, 0.2),
  ]),
  crestRuffle([
    (Expression.idle, Pose.crestLeft, 0.2),
    (Expression.idle, Pose.crestRight, 0.2),
    (Expression.idle, Pose.crestLeft, 0.2),
    (Expression.idle, Pose.crestRight, 0.2),
  ]);

  const Gesture(this.frames);

  /// Played once. It starts from and goes back to [Pose.rest].
  final List<Frame> frames;
}
