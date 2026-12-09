/// The Parkour course played to its exit from a tape, with nothing drawn:
/// the tape was recorded on the course, and a course that changes under it is
/// caught at the step where the run went another way.
library;

import 'package:flutter3d_game/flutter3d_game.dart';
import 'package:flutter3d_game_platformer/flutter3d_game_platformer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:platformer/tape.dart';

import 'support/headless_run.dart';

/// Plays [tape] on [run]; answers the step it parted from the tape at, or
/// null if it never did.
int? playOut(StagedRun run, Tape tape) {
  final player = TapePlayer(tape, run.input);
  while (!player.done && run.run.sim.state != RunState.finished) {
    final expected = run.play(player);
    if (expected == null) continue;
    final got = run.run.runner.position;
    if (got.distanceTo(expected) > 0.5) return player.at;
  }
  return null;
}

void main() {
  final tape = readTape('test/tapes/parkour.json');

  test('the tape runs the course to the exit inside ninety seconds', () {
    final run = StagedRun(tape.level);
    final parted = playOut(run, tape);
    expect(
      parted,
      isNull,
      reason: 'the run went another way at step $parted, at '
          '${run.run.runner.position}',
    );
    expect(run.run.sim.state, RunState.finished);
    expect(run.run.sim.elapsedSeconds, lessThan(90.0));
  });

  test('a course without its spring is caught at the step it goes wrong', () {
    final level = StagedRun(tape.level).level;
    final springless = Level.fromJson(
      level.toJson()..update(
        'entities',
        (Object? all) => <Object?>[
          for (final e in all! as List<Object?>)
            if ((e! as Map<String, Object?>)['type'] != 'spring') e,
        ],
      ),
    );
    final run = StagedRun(tape.level, level: springless);
    final parted = playOut(run, tape);
    expect(parted, isNotNull, reason: 'a missing spring went unnoticed');
    // The spring is about five seconds in: the step says so.
    expect(parted, inInclusiveRange(240, 420));
    expect(run.run.sim.state, isNot(RunState.finished));
  });
}
