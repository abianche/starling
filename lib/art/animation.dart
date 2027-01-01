/// The creature's animations: which drawings follow each other, and for how
/// long.
library;

import 'creature.dart';

/// One frame: the face, the pose and how many seconds it's shown for.
typedef Frame = (Expression expression, Pose pose, double time);

/// How many times longer an Elder takes over each frame.
const elderSlowness = 1.5;

/// The animation of each look the game shows. They all loop.
const animations = <Expression, List<Frame>>{
  // Breathes, and blinks once in a while.
  Expression.idle: [
    (Expression.idle, Pose.rest, 1.2),
    (Expression.idle, Pose.low, 1.2),
    (Expression.idle, Pose.rest, 0.6),
    // A blink: closed eyes are all that differs when asleep.
    (Expression.asleep, Pose.rest, 0.15),
    (Expression.idle, Pose.rest, 0.45),
    (Expression.idle, Pose.low, 1.2),
  ],
  // One hop, then breathes for a few seconds. Its smiling eyes are closed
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
    (Expression.sad, Pose.rest, 0.5),
    (Expression.sad, Pose.leanLeft, 0.5),
    (Expression.sad, Pose.leanFarLeft, 0.9),
    (Expression.sad, Pose.leanLeft, 0.5),
    (Expression.sad, Pose.rest, 0.5),
    (Expression.sad, Pose.leanRight, 0.5),
    (Expression.sad, Pose.leanFarRight, 0.9),
    (Expression.sad, Pose.leanRight, 0.5),
  ],
  Expression.sick: [
    (Expression.sick, Pose.rest, 0.5),
    (Expression.sick, Pose.leanLeft, 0.5),
    (Expression.sick, Pose.leanFarLeft, 0.9),
    (Expression.sick, Pose.leanLeft, 0.5),
    (Expression.sick, Pose.rest, 0.5),
    (Expression.sick, Pose.leanRight, 0.5),
    (Expression.sick, Pose.leanFarRight, 0.9),
    (Expression.sick, Pose.leanRight, 0.5),
  ],
};
