/// Records the tape the playthrough test plays, with no device: a bot climbs
/// the tower headless, and every half second the tape writes down where the
/// runner was.
///
///     flutter test test/tapes/record_tapes.dart
///
/// Not a _test.dart file, so a plain `flutter test` plays the tapes and does
/// not write them again.
library;

import 'dart:io';
import 'dart:math' as math;

import 'package:flutter3d_game_platformer/flutter3d_game_platformer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flood/tape.dart';
import 'package:vector_math/vector_math.dart';

import '../support/headless_run.dart';

/// Forward, and forward with jump held: bits of [tapeActions].
const int run = 1;
const int jump = 1 | 1 << 5;

/// The Flood's stair, pad by pad: the centre of pad i, as tool/levels/flood.dart
/// lays them out, and the height of its top.
const List<(double, double)> _ring = <(double, double)>[
  (0, -4.5), (4.5, -4.5), (4.5, 0), (4.5, 4.5),
  (0, 4.5), (-4.5, 4.5), (-4.5, 0), (-4.5, -4.5),
];

/// The climb, decided step by step: face the next pad, run, and jump when
/// its edge is close; a pad is reached when the runner stands on it.
Tape _climb(StagedRun stage) {
  final steps = <TapeStep>[];
  final player = TapePlayer(
    Tape(level: stage.asset, steps: steps, checks: const <Vector3>[]),
    stage.input,
  );
  final checks = <Vector3>[];
  var pad = 0;
  var jumping = 0;
  while (stage.run.sim.state != RunState.finished && steps.length < 60 * 90) {
    final runner = stage.run.runner;
    final at = runner.body.position;
    final (x, z) = _ring[pad % 8];
    final top = 0.9 + 1.2 * pad + 0.3;
    final feet = at.y - runner.body.halfExtents.y;
    final dx = x - at.x;
    final dz = z - at.z;
    final far = math.sqrt(dx * dx + dz * dz);
    if (runner.isGrounded && far < 1.2 && (feet - top).abs() < 0.3 && pad < 32) {
      pad++;
      continue;
    }
    if (runner.isGrounded && jumping == 0 && feet < top - 0.2 && far < 3.4) {
      jumping = 22;
    }
    final held = jumping > 0 ? jump : run;
    if (jumping > 0) jumping--;
    final yaw = (math.atan2(dx, dz) * 10000).roundToDouble() / 10000;
    steps.add((held: held, yaw: yaw));
    stage.play(player);
    if (player.at % tapeCheckEvery == 0) checks.add(at.clone());
  }
  return Tape(level: stage.asset, steps: steps, checks: checks);
}

void main() {
  test('flood', () {
    final stage = StagedRun('assets/levels/flood.json');
    final tape = _climb(stage);
    expect(stage.run.sim.state, RunState.finished);
    File('test/tapes/flood.json').writeAsStringSync(tape.encode());
  });
}
