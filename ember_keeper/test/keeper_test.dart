import 'package:ember_keeper/game.dart';
import 'package:ember_keeper/island.dart';
import 'package:ember_keeper/keeper.dart';
import 'package:flame/components.dart';
import 'package:flutter3d_game/flutter3d_game.dart' show GameAction;
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  test('sixty steps holding right move the keeper one second right', () async {
    final game = await openGame();
    game.input.press(GameAction.moveRight);
    final steps = runSteps(game, 60);
    expect(game.keeper.position.x, closeTo(Keeper.speed * steps / 60, 1e-4));
    expect(game.keeper.position.y, closeTo(0.0, 1e-9));
  });

  test('the keeper stops at the shore', () async {
    final game = await openGame();
    game.input.press(GameAction.moveRight);
    runSteps(game, 600);
    expect(game.keeper.position.length, lessThanOrEqualTo(Keeper.reach + 1e-4));
    expect(game.keeper.position.x, closeTo(Keeper.reach, 1e-4));
    expect(Keeper.reach, lessThan(EmberKeeperGame.islandRadius));
  });

  test('the chase camera keeps the keeper in frame round the island', () async {
    final game = await openGame();
    game.onGameResize(Vector2(800, 600));
    for (var i = 0; i < 72; i++) {
      final turn = i / 72 * 2 * 3.141592653589793;
      game.keeper.position = Vector2(Keeper.reach, 0)..rotate(turn);
      // Long enough for the springy camera to settle at each point.
      for (var f = 0; f < 90; f++) {
        game.update(1 / 60);
      }
      final screen = game.projector.toScreen(game.keeper.scenePosition);
      expect(screen, isNotNull, reason: 'behind the camera at step $i');
      expect(screen!.x, inInclusiveRange(0, 800), reason: 'x at step $i');
      expect(screen.y, inInclusiveRange(0, 600), reason: 'y at step $i');
    }
  });

  test('the keeper walks only on the flat of the island', () {
    for (var i = 0; i < 360; i++) {
      final turn = i / 360 * 2 * 3.141592653589793;
      final at = Vector2(Keeper.reach, 0)..rotate(turn);
      expect(Island.height(at.x, at.y), 0.0, reason: 'ground at $i°');
      expect(Island.coast(turn), greaterThan(Keeper.reach), reason: '$i°');
    }
  });
}
