/// What each of the genre's events looks like, asked with no device: the
/// table is the decision, and a coin that shows nothing fails here.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter3d_game/flutter3d_game.dart';
import 'package:flutter3d_game_kit/reactions.dart';
import 'package:flutter3d_game_platformer/flutter3d_game_platformer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:platformer/juice.dart';

void main() {
  final at = Vector3(1.0, 2.0, 3.0);
  var landing = 12.0;
  final table = juiceTable(runnerAt: () => at, landingSpeed: () => landing);
  Collider box(Vector3 where) =>
      Collider(shape: CollisionBox(Vector3.all(0.5)), position: where);

  test('a coin bursts where it lay and sends a ring', () {
    final coin = Collectible(
      collider: box(Vector3(4.0, 1.0, 0.0)),
      what: 'coin',
      worth: 1.0,
    );
    final reaction = table.react(<BusEvent>[CollectibleTaken(coin, 1.0)]);
    expect(reaction.bursts.single.effect, same(Bursts.coin));
    expect(reaction.bursts.single.at, Vector3(4.0, 1.0, 0.0));
    expect(reaction.flash, isTrue, reason: 'the flash is the shockwave');
  });

  test('a spring puffs upwards and kicks the camera', () {
    final reaction = table.react(<BusEvent>[SpringFired(Vector3(0, 0, 31))]);
    expect(reaction.bursts.single.effect, same(Bursts.spring));
    expect(reaction.jolts.single.jolt, Jolt.kick);
  });

  test('a checkpoint flares at its own place', () {
    final checkpoint = Checkpoint(
      collider: box(Vector3(0, 1, 20)),
      order: 1,
      at: Vector3(0, 0, 20),
    );
    final reaction = table.react(<BusEvent>[CheckpointReached(checkpoint)]);
    expect(reaction.bursts.single.effect, same(Bursts.checkpoint));
    expect(reaction.bursts.single.at, Vector3(0, 0, 20));
  });

  test('a hard landing raises dust and dips the camera, a hop does not', () {
    landing = 12.0;
    final hard = table.react(<BusEvent>[const Landed(pounded: false)]);
    expect(hard.bursts.single.effect, same(Bursts.dust));
    expect(hard.jolts.single.jolt, Jolt.kick);
    landing = 3.0;
    expect(table.react(<BusEvent>[const Landed(pounded: false)]).isEmpty, isTrue);
  });

  test('a death bursts at the runner and shakes the camera', () {
    final reaction = table.react(<BusEvent>[const RunnerDied()]);
    expect(reaction.bursts.single.effect, same(Bursts.death));
    expect(reaction.bursts.single.at, at);
    expect(reaction.jolts.single.jolt, Jolt.shake);
  });

  testWidgets('with reduced motion: particles, no shake, no ring', (
    WidgetTester tester,
  ) async {
    final juice = Juice(runnerAt: () => at, landingSpeed: () => 0.0);
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: Builder(
          builder: (BuildContext context) {
            juice.readMotion(context);
            return const SizedBox();
          },
        ),
      ),
    );
    expect(juice.reducedMotion, isTrue);

    final camera = FollowCamera(world: CollisionWorld());
    final coin = Collectible(collider: box(at), what: 'coin', worth: 1.0);
    juice.perform(
      table.react(<BusEvent>[const RunnerDied(), CollectibleTaken(coin, 1.0)]),
      camera,
    );

    expect(camera.motion, 0.0, reason: 'the rig shakes by motion, now nought');
    expect(juice.shockwaves.alive, 0, reason: 'no ring');
    expect(juice.particles.aliveCount, greaterThan(0), reason: 'sparks stay');
  });

  testWidgets('and without it the ring goes out', (WidgetTester tester) async {
    final juice = Juice(runnerAt: () => at, landingSpeed: () => 0.0);
    final coin = Collectible(collider: box(at), what: 'coin', worth: 1.0);
    final camera = FollowCamera(world: CollisionWorld());
    juice.perform(table.react(<BusEvent>[CollectibleTaken(coin, 1.0)]), camera);
    expect(camera.motion, 1.0);
    expect(juice.shockwaves.alive, 1);
  });
}
