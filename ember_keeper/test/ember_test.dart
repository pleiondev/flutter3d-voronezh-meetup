import 'package:ember_keeper/ember.dart';
import 'package:ember_keeper/game.dart';
import 'package:flutter3d/flutter3d.dart';
import 'package:flutter3d_cpu/testing.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  test('one seed lays the embers in the same places', () async {
    Future<List<Vector2>> laid() async {
      final game = await openGame(seed: 7);
      runSteps(game, 600);
      return <Vector2>[for (final e in game.embers.embers) e.position.clone()];
    }

    final first = await laid();
    final second = await laid();
    expect(first, isNotEmpty);
    expect(first.length, lessThanOrEqualTo(EmberField.most));
    expect(second, first);
  });

  test('a keeper carrying two picks up a third', () async {
    final game = await openGame();
    game.keeper.carried = 2;
    final ember = game.embers.spawn(game.keeper.position + Vector2(0.3, 0));
    runSteps(game, 3);
    expect(game.keeper.carried, 3);
    expect(game.embers.embers, isNot(contains(ember)));
    expect(ember.isMounted, isFalse);
  });

  test('a keeper with full hands leaves the ember on the ground', () async {
    final game = await openGame();
    game.keeper.carried = 3;
    final ember = game.embers.spawn(game.keeper.position + Vector2(0.3, 0));
    runSteps(game, 3);
    expect(game.keeper.carried, 3);
    expect(game.embers.embers, contains(ember));
    expect(ember.isMounted, isTrue);
  });

  test('a hundred embers add at most two draw calls', () async {
    final kit = cpuTestDevice(width: 96, height: 72);
    final game = await initializeGame(EmberKeeperGame.new);
    game.open3d(kit.device);
    await game.ready();
    game.onGameResize(Vector2(96, 72));
    final renderer = Renderer.create(
      device: kit.device,
      fallbackAlbedo: kit.albedo,
      fallbackNormal: kit.normal,
    );
    game.attachRenderer(renderer);
    int draws() => renderer
        .render(
          width: 96,
          height: 72,
          scene: game.scene,
          views: <CameraView>[CameraView(camera: game.camera3d)],
          settings: const RenderSettings(),
        )
        .drawCalls;

    game.update(1 / 60);
    for (final e in List<Ember>.of(game.embers.embers)) {
      game.embers.take(e);
    }
    game.update(0);
    final empty = draws();
    for (var i = 0; i < 100; i++) {
      game.embers.spawn(Vector2((i % 10 - 4.5) * 1.2, (i ~/ 10 - 4.5) * 1.2));
    }
    game.update(0);
    expect(game.embers.embers, hasLength(100));
    expect(draws(), lessThanOrEqualTo(empty + 2));
  });
}
