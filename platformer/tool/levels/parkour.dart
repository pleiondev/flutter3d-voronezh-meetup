/// The Parkour course, along +z: a basin to hop over, lava, a spring up to
/// the stone platforms, three stones with gaps, a ledge for the double jump
/// and sixteen coins on the way.
///
///     dart run tool/levels/parkour.dart
library;

import 'kit.dart';

void main() {
  final k = LevelKit(
    'Parkour',
    ids: 'p',
    fog: [0.55, 0.68, 0.85],
    fogDensity: 0.004,
    materials: {
      'grass': ([0.33, 0.52, 0.28], 0.9),
      'stone': ([0.56, 0.54, 0.5], 0.85),
      'wood': ([0.5, 0.34, 0.2], 0.8),
    },
  );

  // Three stretches of grass, each with a low wooden rail on both sides.
  for (final (z, length) in [(5.5, 17), (26, 16), (71, 22)]) {
    k
      ..box([0, -0.5, z], [6, 1, length], 'grass')
      ..box([-3.25, 0.4, z], [0.5, 0.8, length], 'wood')
      ..box([3.25, 0.4, z], [0.5, 0.8, length], 'wood');
  }
  k
    // The basin between the first two: a floor 1.5 m down and its sides.
    ..box([0, -2, 16], [6, 1, 4], 'stone')
    ..box([-3.25, -0.75, 16], [0.5, 1.5, 4], 'stone')
    ..box([3.25, -0.75, 16], [0.5, 1.5, 4], 'stone')
    // The platform the spring throws you onto, then three stones.
    ..box([0, 1.5, 39], [6, 5, 10], 'stone')
    ..box([0, 1.5, 47], [6, 5, 2], 'stone')
    ..box([0, 1.5, 51], [6, 5, 2], 'stone')
    ..box([0, 1.5, 57], [6, 5, 6], 'stone')
    // The ledge at the end, 2.4 m up, and the wall behind it.
    ..box([0, 1.2, 75], [6, 2.4, 6], 'stone')
    ..box([0, 2, 82.5], [6, 6, 1], 'stone');

  k
    ..sun([-0.35, -0.85, 0.4], intensity: 15055.5173028)
    ..spawn([0, 0, 0])
    ..checkpoint('after the basin', [2.2, 1, 20], order: 1, respawn: [0, 0, 20])
    ..thing('hazard', [0, 0.2, 26], name: 'lava', props: {'size': [6, 0.4, 2], 'instant': true})
    ..thing('spring', [0, 0.2, 31], name: 'the spring', props: {'size': [2, 0.4, 2], 'speed': 16})
    ..checkpoint('on the platform', [2.2, 5, 37], order: 2, respawn: [0, 4, 37])
    // Falling off needs no hazard of its own: the genre's kill plane, 20 m
    // down, sends the runner back to the checkpoint. A plane of lava under
    // the whole course read as a sea of it.
    ..exit([0, 3.9, 76], [5, 3, 3], name: 'the top');
  for (final at in [[-2.6, 0.8, 12], [-2.6, 4.8, 35], [-2.6, 3.2, 77]]) {
    k.lamp(at);
  }
  for (final at in [[0, 6, 10], [0, 9, 45], [0, 7, 72]]) {
    k.bulb(at, color: [1, 0.92, 0.78], intensity: 120000, range: 30);
  }

  // Sixteen coins: [y, z] each, all on the middle line.
  for (final (y, z) in [
    (0.8, 4), (0.8, 6), (0.8, 8), (1.6, 16), (0.8, 21), (0.8, 23), (1.6, 26),
    (4.8, 39), (4.8, 41), (4.8, 43), (5.4, 45), (5.4, 49), (5.4, 53),
    (0.8, 64), (0.8, 67), (3.2, 74),
  ]) {
    k.coin([0, y, z]);
  }

  // Water in the basin with two crates afloat, and a fire by the first flag.
  k
    ..thing('pond', [0, -1.5, 16], name: 'the pond', props: {'size': [6, 1.5, 4], 'level': -0.3})
    ..thing('campfire', [-2, 0, 21.5], name: 'by the checkpoint')
    ..thing('floater', [-1.2, -0.2, 15.4], props: {'size': [0.8, 0.8, 0.8]})
    ..thing('floater', [1.3, -0.2, 16.8], props: {'size': [0.8, 0.8, 0.8]})
    // A spotlight straight down into the pond: caustics on its floor and
    // the crates' shadows on the water.
    ..spot([0, 6, 16], [0, -1, 0], color: [1, 0.97, 0.9], intensity: 150000, range: 14)
    // The fire's warm light, with a shadow, and a cool panel over the way out.
    ..bulb([-2, 1.2, 21.5], color: [1, 0.55, 0.25], intensity: 40000, range: 8, shadow: true)
    ..panel([0, 5.5, 76], [0, -1, 0], color: [0.8, 0.9, 1], intensity: 60000);

  k.save('assets/levels/parkour.json');
}
