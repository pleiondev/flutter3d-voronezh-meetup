/// What this game's levels may contain: the platformer's kinds, and the
/// words the elements read — pond, campfire, floater — which the genre
/// takes without meaning anything by them.
library;

import 'package:flutter3d_game_platformer/flutter3d_game_platformer.dart';
import 'package:flutter3d_sim/flutter3d_sim.dart';

/// The entity types the elements read from a level.
abstract final class ElementEntities {
  /// Water in a pit: at the middle of its floor, size across, level the
  /// height of its surface.
  static const String pond = 'pond';

  /// A fire on the ground.
  static const String campfire = 'campfire';

  /// A wooden crate the water lifts.
  static const String floater = 'floater';
}

/// A kind that spawns nothing: the level may name it, and the game reads it.
final class _Read extends EntityKind {
  const _Read(super.type);
}

/// The platformer's registry with the element words added.
EntityRegistry gameRegistry() {
  final base = platformerRegistry();
  return EntityRegistry(<EntityKind>[
    for (final type in base.types) base[type]!,
    const _Read(ElementEntities.pond),
    const _Read(ElementEntities.campfire),
    const _Read(ElementEntities.floater),
  ]);
}
