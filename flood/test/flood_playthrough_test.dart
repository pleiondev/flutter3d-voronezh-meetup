/// The tower climbed from a tape with the water rising by the rule: the
/// runner reaches the exit without drowning.
library;

import 'package:flutter3d_game_platformer/flutter3d_game_platformer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flood/flood.dart';
import 'package:flood/game.dart' show floodRuleOf;
import 'package:flood/tape.dart';

import 'support/headless_run.dart';

void main() {
  test('the tower is climbed before the water gets there', () {
    final tape = readTape('test/tapes/flood.json');
    final run = StagedRun(tape.level);
    final rule = floodRuleOf(run.level, inRoom: false);
    final watch = FloodWatch();
    final player = TapePlayer(tape, run.input);
    var seconds = 0.0;
    while (!player.done && run.run.sim.state != RunState.finished) {
      run.play(player);
      seconds += 1.0 / 60.0;
      final body = run.run.runner.body;
      final y = body.position.y;
      final half = body.halfExtents.y;
      final water = rule.levelAt(seconds);
      final drowned = watch.watch(
        feet: y - half,
        head: y + half,
        water: water,
        dt: 1.0 / 60.0,
      );
      expect(
        drowned,
        isFalse,
        reason: 'drowned at step ${player.at}, ${y.toStringAsFixed(1)} m up',
      );
    }
    expect(run.run.sim.state, RunState.finished);
    expect(
      rule.levelAt(seconds),
      lessThan(watch.highest),
      reason: 'the water was still below the runner at the exit',
    );
  });
}
