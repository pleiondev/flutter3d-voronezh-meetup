/// Records the tapes the playthrough tests play, with no device: a route of
/// held keys is run on the level headless, and every half second the tape
/// writes down where the runner was.
///
///     flutter test test/tapes/record_tapes.dart
///
/// Not a _test.dart file, so a plain `flutter test` plays the tapes and does
/// not write them again.
library;

import 'dart:io';

import 'package:flutter3d_game_platformer/flutter3d_game_platformer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:platformer/tape.dart';
import 'package:vector_math/vector_math.dart';

import '../support/headless_run.dart';

/// Forward, and forward with jump held: bits of [tapeActions].
const int run = 1;
const int jump = 1 | 1 << 5;

/// The Parkour course is straight along +z: so many steps of each, yaw 0.
const List<(int, int)> parkourRoute = <(int, int)>[
  (137, run), (29, jump), (84, run), (22, jump), (174, run), (22, jump),
  (18, run), (22, jump), (18, run), (22, jump), (153, run), (22, jump),
  (1, run), (23, jump), (11, run),
];

/// Runs [steps] of input on [stage] and keeps them, with the checks, as a tape.
Tape _taped(StagedRun stage, List<TapeStep> steps) {
  final player = TapePlayer(
    Tape(level: stage.asset, steps: steps, checks: const <Vector3>[]),
    stage.input,
  );
  final checks = <Vector3>[];
  while (!player.done) {
    stage.play(player);
    if (player.at % tapeCheckEvery == 0) {
      checks.add(stage.run.runner.body.position.clone());
    }
  }
  return Tape(level: stage.asset, steps: steps, checks: checks);
}

void main() {
  test('parkour', () {
    final stage = StagedRun('assets/levels/parkour.json');
    final tape = _taped(stage, <TapeStep>[
      for (final (count, held) in parkourRoute)
        for (var i = 0; i < count; i++) (held: held, yaw: 0.0),
    ]);
    expect(stage.run.sim.state, RunState.finished);
    File('test/tapes/parkour.json').writeAsStringSync(tape.encode());
  });
}
