/// The first room: a floor, four walls and a ceiling, one bulb, a lamp, two
/// coins and the way out.
///
///     dart run tool/levels/first.dart
library;

import 'kit.dart';

void main() {
  final k = LevelKit(
    'platformer start',
    ids: 'f',
    fog: [0.06, 0.07, 0.1],
    fogDensity: 0,
    materials: {
      'floor': ([0.35, 0.45, 0.32], 0.9),
      'wall': ([0.52, 0.44, 0.36], 0.85),
      'ceiling': ([0.3, 0.34, 0.42], 0.9),
    },
  );
  k
    ..box([0, -0.5, 0], [16, 1, 16], 'floor')
    ..box([0, 4.5, 0], [16, 1, 16], 'ceiling')
    ..box([0, 2, -8.5], [16, 4, 1], 'wall')
    ..box([0, 2, 8.5], [16, 4, 1], 'wall')
    ..box([-8.5, 2, 0], [1, 4, 18], 'wall')
    ..box([8.5, 2, 0], [1, 4, 18], 'wall')
    ..bulb([0, 3.2, 0], color: [1, 0.92, 0.78], intensity: 52115.252202, range: 16)
    ..spawn([0, 0, 5])
    ..lamp([-6, 0.8, -6])
    ..coin([2, 0.8, 0])
    ..coin([3.5, 0.8, 0])
    ..exit([0, 1.5, -6], [5, 3, 5])
    ..save('assets/levels/first.json');
}
