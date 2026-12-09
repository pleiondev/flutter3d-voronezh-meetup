import 'package:ember_keeper/brazier.dart';
import 'package:ember_keeper/game.dart';
import 'package:ember_keeper/hud.dart';
import 'package:ember_keeper/wisp.dart';
import 'package:flame/effects.dart';
import 'package:flame_flutter3d/flame_flutter3d.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter3d/flutter3d.dart' show Vector2;
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  test('halfway through the day the island is darker, 45 s to go', () async {
    final game = await openGame();
    final noon = game.sun.intensity;
    runSteps(game, 45 * 60);
    expect(game.elapsed, closeTo(45.0, 1e-6));
    expect(game.sun.intensity, lessThan(noon * 0.7));
    expect(game.scene.ambientIntensity, lessThan(0.6 * 5790.583578 * 0.7));
    final hud = game.camera.viewport.children.whereType<Hud>().single;
    expect(hud.text, contains('До ночи 45 с'));
  });

  testWidgets('the night timer stands still while the game is paused', (
    WidgetTester tester,
  ) async {
    // Маленький кадр: тест про таймер, а каждый кадр рисует программный
    // растеризатор со всеми эффектами сцены.
    tester.view
      ..physicalSize = const Size(64, 48)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final game = EmberKeeperGame();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Flutter3dFlameWidget(game: game),
      ),
    );
    for (var i = 0; i < 100 && !(game.has3d && game.isLoaded); i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 16));
    }
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(game.elapsed, greaterThan(0.0));

    game.lifecycleStateChange(AppLifecycleState.inactive);
    final before = game.elapsed;
    for (var i = 0; i < 120; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(game.paused, isTrue);
    expect(game.elapsed, before);

    game.lifecycleStateChange(AppLifecycleState.resumed);
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(game.elapsed, greaterThan(before));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test(
    'a wisp touching a keeper with two embers takes one and flies off',
    () async {
      final game = await openGame();
      game.keeper.carried = 2;
      final wisp = game.wisps.spawn(game.keeper.position + Vector2(0.3, 0));
      runSteps(game, 3);
      expect(game.keeper.carried, 1);
      expect(wisp.children.whereType<MoveEffect>(), hasLength(1));
      final at = wisp.position.clone();
      for (var i = 0; i < 40; i++) {
        game.update(1 / 60);
      }
      expect(
        wisp.position.distanceTo(game.keeper.position),
        greaterThan(at.distanceTo(game.keeper.position) + 2),
      );
      expect(game.keeper.carried, 1, reason: 'one theft per touch');
    },
  );

  test('wisps keep out of a lit brazier\'s circle of light', () async {
    final game = await openGame();
    final brazier = game.braziers3d.first..feed(3);
    game.keeper
      ..carried = 2
      ..position = brazier.position * 0.9;
    final wisps = <Wisp>[
      for (final at in <Vector2>[
        Vector2(8, 0),
        Vector2(-8, 0),
        Vector2(0, 8),
        Vector2(8.4, -3),
      ])
        game.wisps.spawn(at),
    ];
    for (var i = 0; i < 20 * 60; i++) {
      runSteps(game, 1);
      for (final wisp in wisps) {
        expect(
          wisp.position.distanceTo(brazier.position),
          greaterThanOrEqualTo(Brazier.glow - 1e-3),
          reason: 'step $i',
        );
      }
    }
    expect(game.keeper.carried, 2);
  });

  test(
    'the fifth brazier lit: the island glows, with the time taken',
    () async {
      final game = await openGame();
      runSteps(game, 600);
      for (final brazier in game.braziers3d) {
        brazier.feed(3);
      }
      runSteps(game, 2);
      expect(game.phase, Phase.won);
      expect(ResultBanner.say(game), 'Остров светится · 10 с');
    },
  );

  test('night falls with three of five lit', () async {
    final game = await openGame();
    for (final brazier in game.braziers3d.take(3)) {
      brazier.feed(3);
    }
    runSteps(game, 90 * 60 + 5);
    expect(game.phase, Phase.lost);
    expect(ResultBanner.say(game), 'Ночь наступила: 3 из 5');
  });

  test('again after the end starts over from the same seed', () async {
    final fresh = await openGame(seed: 3);
    runSteps(fresh, 300);
    final laid = [for (final e in fresh.embers.embers) e.position.clone()];

    final game = await openGame(seed: 3);
    runSteps(game, 90 * 60 + 5);
    expect(game.phase, Phase.lost);
    // Сразу после конца итог не сбросить: случайное касание его не сотрёт.
    game.again();
    runSteps(game, 1);
    expect(game.phase, Phase.lost);
    runSteps(game, (EmberKeeperGame.againAfter * 60).round());
    game.again();
    runSteps(game, 1);
    expect(game.phase, Phase.playing);
    expect(game.elapsed, closeTo(1 / 60, 1e-9));
    expect(game.litBraziers, 0);
    expect(game.wisps.wisps, isEmpty);
    runSteps(game, 299);
    expect([for (final e in game.embers.embers) e.position], laid);
  });
}
