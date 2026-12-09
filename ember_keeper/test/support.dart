import 'package:ember_keeper/game.dart';
import 'package:ember_keeper/tape.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter3d_cpu/testing.dart';

/// Игра на программном устройстве, без окна и GPU, загруженная и с
/// открытым 3D-миром.
Future<EmberKeeperGame> openGame({int seed = 1}) async {
  final kit = cpuTestDevice(width: 64, height: 48);
  final game = await initializeGame(() => EmberKeeperGame(seed: seed));
  game.open3d(kit.device);
  await game.ready();
  return game;
}

/// Шагает игру кадрами по шестидесятой, пока не наберётся [steps] шагов.
int runSteps(EmberKeeperGame game, int steps) {
  var done = 0;
  while (done < steps) {
    game.update(1 / 60);
    done += game.stepsThisFrame;
  }
  return done;
}

/// Проигрывает [tape] с её зерна, шаг за шагом, пока партия не кончится или
/// лента не выйдет на минуту за свой конец.
Future<EmberKeeperGame> play(Tape tape) async {
  final game = await openGame(seed: tape.seed);
  var step = 0;
  while (game.playing && step < tape.steps + 3600) {
    final axis = tape.at(step++);
    game.input.setStickAxis(axis.x, axis.y);
    runSteps(game, 1);
  }
  return game;
}
