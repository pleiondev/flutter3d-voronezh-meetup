/// Levels written as code: one call per box, light and thing, saved as the
/// f3d.level JSON the game reads from assets/levels/.
///
/// Plain Dart with no packages, so a level's file runs as it is:
///
///     dart run tool/levels/first.dart
library;

import 'dart:convert';
import 'dart:io';

/// A point or a size: x, y, z in metres; y is up.
typedef Xyz = List<num>;

/// A level being written, its parts in the order they were added.
final class LevelKit {
  /// The level [name]: fog of [fog] at [fogDensity], [materials] by name
  /// as (colour, roughness), and ids that start with [ids].
  LevelKit(
    this.name, {
    required this.ids,
    required this.fog,
    required this.fogDensity,
    required this.materials,
  });

  /// What the level is called.
  final String name;

  /// The first letter of every id.
  final String ids;

  /// The colour of the fog, and how thick it is.
  final Xyz fog;
  final num fogDensity;

  /// The surfaces: a colour and a roughness each.
  final Map<String, (Xyz, num)> materials;

  final List<Map<String, Object?>> _brushes = <Map<String, Object?>>[];
  final List<Map<String, Object?>> _lights = <Map<String, Object?>>[];
  final List<Map<String, Object?>> _entities = <Map<String, Object?>>[];
  int _count = 0;

  String _id() => ids + (++_count).toRadixString(16).padLeft(3, '0');

  /// A solid box centred [at], [size] across, made of [material].
  void box(Xyz at, Xyz size, String material) => _brushes.add(
    <String, Object?>{'at': at, 'size': size, 'material': material, 'id': _id()},
  );

  /// A thing of [type] at [at]: a coin, a spring, a fire and the like.
  void thing(
    String type,
    Xyz at, {
    String? name,
    num? yaw,
    Map<String, Object?>? props,
  }) => _entities.add(<String, Object?>{
    'type': type,
    'name': ?name,
    'at': at,
    'yaw': ?yaw,
    'props': ?props,
    'id': _id(),
  });

  /// Where the runner starts, facing [yaw] (0 is along +z).
  void spawn(Xyz at, {num yaw = 0}) => thing('player_spawn', at, yaw: yaw);

  /// A coin.
  void coin(Xyz at) => thing('collectible', at, props: {'what': 'coin'});

  /// A standing lamp, the prop and not the light.
  void lamp(Xyz at) =>
      thing('lamp', at, yaw: 0, props: {'size': <num>[0.4, 1.6, 0.4]});

  /// A checkpoint flag at [at]: crossing it moves the respawn to [respawn];
  /// [order] is which one it is along the course.
  void checkpoint(String name, Xyz at, {required int order, required Xyz respawn}) =>
      thing('checkpoint', at, name: name, props: {
        'order': order,
        'respawn': respawn,
        'size': <num>[6, 2.5, 1.5],
      });

  /// The way out: reaching the box [size] across at [at] ends the run.
  void exit(Xyz at, Xyz size, {String? name}) =>
      thing('exit', at, name: name, yaw: 0, props: {'size': size});

  /// A light bulb at [at], [range] metres; with [shadow] it casts one.
  void bulb(
    Xyz at, {
    required Xyz color,
    required num intensity,
    required num range,
    bool shadow = false,
  }) => _lights.add(<String, Object?>{
    'type': 'point',
    'at': at,
    'color': color,
    'intensity': intensity,
    'range': range,
    if (shadow) 'castsShadow': true,
    'id': _id(),
  });

  /// A spotlight at [at], shining along [direction] in a quarter-turn cone,
  /// with a shadow.
  void spot(Xyz at, Xyz direction, {required Xyz color, required num intensity, required num range}) =>
      _lights.add(<String, Object?>{
        'type': 'spot',
        'at': at,
        'direction': direction,
        'color': color,
        'intensity': intensity,
        'range': range,
        'castsShadow': true,
        'id': _id(),
      });

  /// A glowing panel at [at], facing along [direction]: an area light, soft
  /// as a window.
  void panel(Xyz at, Xyz direction, {required Xyz color, required num intensity}) =>
      _lights.add(<String, Object?>{
        'type': 'area',
        'at': at,
        'direction': direction,
        'color': color,
        'intensity': intensity,
        'id': _id(),
      });

  /// The sun, shining along [direction], with shadows.
  void sun(Xyz direction, {required num intensity}) => _lights.add(
    <String, Object?>{
      'type': 'directional',
      'direction': direction,
      'color': <num>[1, 0.96, 0.88],
      'intensity': intensity,
      'castsShadow': true,
      'id': _id(),
    },
  );

  /// Writes the level to [path] as the game reads it.
  void save(String path) {
    final level = <String, Object?>{
      'format': 'f3d.level',
      'version': 5,
      'requires': <Object?>[],
      'generator': 'flutter3d',
      'name': name,
      'editor': {'template': 'platformer'},
      'fogColor': fog,
      'fogDensity': fogDensity,
      'materials': {
        for (final MapEntry(key: name, value: (color, roughness)) in materials.entries)
          name: {'baseColor': <num>[...color, 1], 'roughness': roughness},
      },
      'brushes': _brushes,
      'lights': _lights,
      'entities': _entities,
    };
    File(path).writeAsStringSync('${const JsonEncoder.withIndent('  ').convert(level)}\n');
    stdout.writeln('$path: ${_brushes.length} boxes, ${_lights.length} lights, ${_entities.length} things');
  }
}
