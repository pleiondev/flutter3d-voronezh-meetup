import 'package:ember_keeper/brazier.dart';
import 'package:flame/effects.dart';
import 'package:flame_flutter3d/flame_flutter3d.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter3d/flutter3d.dart';
import 'package:flutter3d_cpu/testing.dart';
import 'package:ember_keeper/game.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  test('three embers light a brazier and empty the hands', () async {
    final game = await openGame();
    final brazier = game.braziers3d.first;
    game.keeper
      ..carried = 3
      ..position = brazier.position + Vector2(0.5, 0);
    runSteps(game, 3);
    expect(brazier.lit, isTrue);
    expect(game.keeper.carried, 0);
    expect(game.litBraziers, 1);
  });

  test(
    'one ember stays with the brazier, which then needs one fewer',
    () async {
      final game = await openGame();
      final brazier = game.braziers3d.first;
      game.keeper
        ..carried = 1
        ..position = brazier.position + Vector2(0.5, 0);
      runSteps(game, 3);
      expect(brazier.lit, isFalse);
      expect(game.keeper.carried, 0);
      expect(Brazier.needs - brazier.fed, 2);
      expect(game.litBraziers, 0);
    },
  );

  test(
    'lighting bounces and warms the brazier through Flame effects',
    () async {
      final game = await openGame();
      final brazier = game.braziers3d.first..feed(3);
      game.update(0);
      expect(brazier.children.whereType<ScaleEffect>(), hasLength(1));
      expect(brazier.children.whereType<TintEffect>(), hasLength(1));
      for (var i = 0; i < 90; i++) {
        game.update(1 / 60);
      }
      expect(brazier.children.whereType<Effect>(), isEmpty);
      expect(brazier.scale.x, closeTo(1.0, 1e-3));
      expect(brazier.scale.y, closeTo(1.0, 1e-3));
      expect(brazier.tint, isNot(LinearColor.white));
    },
  );

  test(
    'a lit brazier lights the ground round it, an unlit one does not',
    () async {
      final kit = cpuTestDevice(width: 64, height: 64);
      final game = await initializeGame(EmberKeeperGame.new);
      game.open3d(kit.device);
      await game.ready();
      final brazier = game.braziers3d.first;
      final eye = CameraNode()
        ..setPositionFrom(brazier.scenePosition + Vector3(0, 7, 0.01))
        ..lookAt(brazier.scenePosition);
      game.scene.add(eye);
      // Particles are not drawn here: the renderer is never handed to the game.
      final renderer = Renderer.create(
        device: kit.device,
        fallbackAlbedo: kit.albedo,
        fallbackNormal: kit.normal,
      );
      Future<double> brightness() async {
        final frame = renderer.render(
          width: 64,
          height: 64,
          scene: game.scene,
          views: <CameraView>[CameraView(camera: eye)],
          settings: const RenderSettings(),
        );
        final rgba = (await kit.device.readback(
          frame.frame,
        )).buffer.asUint8List();
        var sum = 0;
        for (var i = 0; i < rgba.length; i += 4) {
          sum += rgba[i] + rgba[i + 1] + rgba[i + 2];
        }
        return sum / (rgba.length / 4);
      }

      runSteps(game, 10);
      expect(brazier.light.intensity, 0.0);
      final dark = await brightness();
      brazier.feed(3);
      runSteps(game, 10);
      expect(brazier.light.intensity, greaterThan(0.0));
      final lit = await brightness();
      expect(lit, greaterThan(dark + 10), reason: 'dark $dark, lit $lit');
    },
  );
}
