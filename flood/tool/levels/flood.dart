/// The Flood's tower: a shaft twelve metres square and 46 high, and a stair
/// of 33 pads spiralling up its walls, 1.2 m a pad. A coin on every fourth
/// pad, three fires to put out, crates for the water to lift, the way out
/// on the last pad and the water itself, rising from the floor.
///
///     dart run tool/levels/flood.dart
library;

import 'dart:math' as math;

import 'kit.dart';

void main() {
  final k = LevelKit(
    'Flood',
    ids: 'f',
    fog: [0.35, 0.45, 0.6],
    fogDensity: 0.006,
    materials: {
      'stone': ([0.56, 0.54, 0.5], 0.85),
      'moss': ([0.36, 0.5, 0.32], 0.9),
      'wall': ([0.42, 0.4, 0.38], 0.9),
      'wood': ([0.5, 0.34, 0.2], 0.8),
    },
  );

  // The floor, four walls and the wooden pad in the middle.
  k
    ..box([0, -0.5, 0], [12, 1, 12], 'stone')
    ..box([-6.5, 22, 0], [1, 46, 14], 'wall')
    ..box([6.5, 22, 0], [1, 46, 14], 'wall')
    ..box([0, 22, -6.5], [12, 46, 1], 'wall')
    ..box([0, 22, 6.5], [12, 46, 1], 'wall')
    ..box([0, 4.7, 0], [4, 0.6, 4], 'wood');

  // The stair: round the walls clockwise from the north side, eight pads a
  // turn. Pad i is at height 0.9 + 1.2 i.
  const ring = [(0, -4.5), (4.5, -4.5), (4.5, 0), (4.5, 4.5), (0, 4.5), (-4.5, 4.5), (-4.5, 0), (-4.5, -4.5)];
  for (var i = 0; i < 33; i++) {
    final (x, z) = ring[i % 8];
    final y = 0.9 + 1.2 * i;
    k.box([x, y, z], [3, 0.6, 3], i.isEven ? 'moss' : 'stone');
    if (i % 4 == 3) k.coin([x, y + 1.1, z]);
    if (i == 5 || i == 15 || i == 25) {
      // In the corner behind the pad.
      k.thing('campfire', [x / 4.5 * 5.5, y + 0.3, z / 4.5 * 5.5], name: 'fire $i');
    }
    if (i == 32) k.exit([x, y + 1.8, z], [3, 3, 3], name: 'the top');
  }

  k
    ..sun([-0.3, -0.9, 0.3], intensity: 15055.5173028)
    // Facing the middle of the shaft, so the camera starts on the tower and
    // the stair round its walls, not on the corner behind the spawn.
    ..spawn([-4.5, 0, -2], yaw: math.atan2(4.5, 2))
    ..thing('floater', [-1, 5.5, -1], props: {'size': [0.8, 0.8, 0.8]})
    ..thing('floater', [1, 5.5, 0.8], props: {'size': [0.8, 0.8, 0.8]})
    ..thing('floater', [0.6, 0.6, -0.8], props: {'size': [0.8, 0.8, 0.8]})
    // The water: the whole shaft, starting 0.2 m up.
    ..thing('pond', [0, 0, 0], name: 'the flood', props: {'size': [12, 44, 12], 'level': 0.2});
  for (final y in [4, 14, 24, 34, 42]) {
    k.bulb([0, y, 0], color: [0.85, 0.9, 1], intensity: 90000, range: 22);
  }

  k.save('assets/levels/flood.json');
}
