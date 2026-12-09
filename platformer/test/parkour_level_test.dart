/// The Parkour course, read the way the game reads it and held to what the
/// mode promises: one start, an exit, ten coins or more, two checkpoints, an
/// instant hazard, a spring and a ledge only a double jump reaches.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter3d_game_platformer/flutter3d_game_platformer.dart';
import 'package:flutter3d_sim/flutter3d_sim.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:platformer/kinds.dart';

void main() {
  final level = Level.fromJson(
    jsonDecode(File('assets/levels/parkour.json').readAsStringSync())
        as Map<String, Object?>,
  );
  Iterable<EntityDef> of(String type) =>
      level.entities.where((EntityDef it) => it.type == type);

  test('the course loads with the genre rules and breaks none', () {
    final issues = LevelValidator(
      registry: gameRegistry(),
      rules: platformerRules(),
    ).validate(level);
    expect(issues.where((LevelIssue it) => it.isError), isEmpty);
  });

  test('it has everything the mode asks of it', () {
    expect(of(EntityTypes.playerSpawn), hasLength(1));
    expect(of(EntityTypes.exit), isNotEmpty);
    expect(of(PlatformerEntities.collectible).length, greaterThanOrEqualTo(10));
    final checkpoints = of(PlatformerEntities.checkpoint).toList();
    expect(checkpoints.length, greaterThanOrEqualTo(2));
    expect(
      checkpoints.map((EntityDef it) => it.integer('order')),
      everyElement(isNotNull),
      reason: 'a checkpoint without an order does not validate',
    );
    expect(
      of(PlatformerEntities.hazard).where((EntityDef it) => it.flag('instant')),
      isNotEmpty,
    );
    expect(of(PlatformerEntities.spring), hasLength(1));
  });

  test('the last ledge is above one jump and under two', () {
    // A jump from flat ground tops out at 1.88 m, two at a little over 3.
    final exit = of(EntityTypes.exit).single;
    final ledgeTop = exit.position.y - 1.5;
    expect(ledgeTop, greaterThan(1.9));
    expect(ledgeTop, lessThan(3.0));
  });
}
