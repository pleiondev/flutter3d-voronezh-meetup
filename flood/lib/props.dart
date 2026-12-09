/// The level's furniture as models: what each kind of fixture is drawn as,
/// written into the level as it is read, so every level of the game gets
/// coins, flags, springs and a gate without its file saying so.
///
/// The models are this project's own (tool/make_props.py, CC0).
library;

import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter3d_game/flutter3d_game.dart';

/// What each fixture type is drawn as.
const Map<String, String> propModels = <String, String>{
  'collectible': 'assets/models/coin.glb',
  'checkpoint': 'assets/models/flag.glb',
  'spring': 'assets/models/spring.glb',
  'exit': 'assets/models/gate.glb',
};

/// [json], a level, with [propModels] for the fixtures that name no model.
Map<String, Object?> withProps(Map<String, Object?> json) => <String, Object?>{
  ...json,
  'entities': <Object?>[
    for (final entity in json['entities'] as List<Object?>? ?? const <Object?>[])
      switch (entity) {
        {'type': final String type} && final Map<String, Object?> row
            when propModels.containsKey(type) =>
          <String, Object?>{
            ...row,
            'props': <String, Object?>{
              'model': propModels[type],
              ...?row['props'] as Map<String, Object?>?,
            },
          },
        _ => entity,
      },
  ],
};

/// Reads the level at [asset] with its furniture dressed as models.
Future<Level> loadDressedLevel(String asset) async => Level.fromJson(
  withProps(jsonDecode(await rootBundle.loadString(asset)) as Map<String, Object?>),
);
