import 'package:ember_keeper/game.dart';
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
