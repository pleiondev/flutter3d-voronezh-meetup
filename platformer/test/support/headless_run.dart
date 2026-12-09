/// A level staged the way the game stages it, with nothing that draws: what
/// the playthrough tests play their tapes into.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter3d_game/flutter3d_game.dart';
import 'package:flutter3d_game_platformer/flutter3d_game_platformer.dart';
import 'package:platformer/kinds.dart';
import 'package:platformer/tape.dart';

/// [asset] read from disk and staged, ready to step.
final class StagedRun {
  /// The level at [asset], or [level] when given — a test that changes the
  /// document hands it in.
  StagedRun(this.asset, {Level? level})
    : level =
          level ??
          Level.fromJson(
            jsonDecode(File(asset).readAsStringSync()) as Map<String, Object?>,
          ) {
    final world = CollisionWorld(properties: platformerWorld);
    this.level.addTo(world);
    run = stagePlatformer(
      this.level,
      world,
      input: input,
      registry: gameRegistry(),
    );
  }

  /// Where the level came from.
  final String asset;

  /// The document.
  final Level level;

  /// What the runner reads.
  final InputState input = InputState();

  /// The genre's staging of it.
  late final PlatformerStaged run;

  /// One step of [tape] through [player]; answers the check due, if any.
  Vector3? play(TapePlayer player) {
    run.sim.cameraYaw = player.begin();
    run.sim.step(1.0 / 60.0);
    return player.end();
  }
}

/// The tape at [path].
Tape readTape(String path) => Tape.decode(File(path).readAsStringSync());
