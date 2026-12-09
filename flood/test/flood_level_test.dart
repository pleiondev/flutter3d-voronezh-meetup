/// The Flood's tower, read the way the game reads it: it loads with the
/// genre's rules, has one start at its foot, the way out at the top and
/// coins on the way up.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter3d_game_platformer/flutter3d_game_platformer.dart';
import 'package:flutter3d_sim/flutter3d_sim.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flood/game.dart' show floodRuleOf;
import 'package:flood/kinds.dart';

void main() {
  final level = Level.fromJson(
    jsonDecode(File('assets/levels/flood.json').readAsStringSync())
        as Map<String, Object?>,
  );
  Iterable<EntityDef> of(String type) =>
      level.entities.where((EntityDef it) => it.type == type);

  test('the tower loads with the genre rules and breaks none', () {
    final issues = LevelValidator(
      registry: gameRegistry(),
      rules: platformerRules(),
    ).validate(level);
    expect(issues.where((LevelIssue it) => it.isError), isEmpty);
  });

  test('three fires at three heights, crates, and water in the shaft', () {
    final heights = of(ElementEntities.campfire)
        .map((EntityDef it) => it.position.y)
        .toSet();
    expect(heights.length, greaterThanOrEqualTo(3));
    expect(of(ElementEntities.floater), isNotEmpty);
    expect(of(ElementEntities.pond), hasLength(1));
  });

  test('one start at the foot, the way out at the top', () {
    final spawn = of(EntityTypes.playerSpawn).single;
    final exit = of(EntityTypes.exit).single;
    expect(exit.position.y - spawn.position.y, greaterThan(30.0));
    expect(of(PlatformerEntities.collectible).length, greaterThanOrEqualTo(8));
  });

  test('the water stops under the exit', () {
    final rule = floodRuleOf(level, inRoom: false);
    final exit = of(EntityTypes.exit).single;
    expect(rule.top, lessThan(exit.position.y));
    expect(rule.top, greaterThan(30.0));
  });
}
