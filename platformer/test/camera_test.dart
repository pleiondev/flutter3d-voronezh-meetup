import 'package:flutter3d_game/flutter3d_game.dart';
import 'package:flutter3d_game_platformer/flutter3d_game_platformer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:platformer/camera.dart';

const double _dt = 1 / 60;

/// A camera settled behind a runner standing at the origin, in an open world.
({FollowCamera camera, SteadyReach steady, CollisionWorld world}) _settled() {
  final world = CollisionWorld()..update();
  final camera = FollowCamera(world: world);
  final steady = SteadyReach(world);
  for (var i = 0; i < 240; i++) {
    camera.follow(Vector3.zero(), _dt);
    steady.place(camera, _dt);
  }
  return (camera: camera, steady: steady, world: world);
}

/// A wall across the line from the target to the eye, [at] metres out.
Collider _wallAcross(FollowCamera camera, double at) {
  final along = camera.eye - camera.target;
  final reach = along.length;
  along.scale(1.0 / reach);
  final centre = camera.target + along * at;
  return camera.world.addBox(centre, Vector3.all(1.5));
}

double _reach(Vector3 eye, FollowCamera camera) => (eye - camera.target).length;

void main() {
  test('in the open the rig\'s camera is drawn as it is', () {
    final (:camera, :steady, world: _) = _settled();
    camera.follow(Vector3(0.3, 0.0, 0.1), _dt);
    expect(steady.place(camera, _dt), camera.eye);
  });

  test('a wall pulls the camera in fast, never through it', () {
    final (:camera, :steady, :world) = _settled();
    final full = _reach(camera.eye, camera);
    _wallAcross(camera, full * 0.5);
    world.update();
    var last = full;
    for (var i = 0; i < 60; i++) {
      camera.follow(Vector3.zero(), _dt);
      final reach = _reach(steady.place(camera, _dt), camera);
      final hit = RayHit();
      final toEye = (camera.eye - camera.target)..normalize();
      if (world.rayCast(camera.target, toEye, full, hit)) {
        expect(reach, lessThanOrEqualTo(hit.distance - steady.margin + 1e-6));
      }
      expect(reach, lessThanOrEqualTo(last + 1e-6));
      last = reach;
    }
    // Settled where the rig would have put it.
    expect(last, closeTo(_reach(camera.eye, camera), 0.02));
  });

  test('a wall that goes lets the camera out slowly, after a pause', () {
    final (:camera, :steady, :world) = _settled();
    final full = _reach(camera.eye, camera);
    final wall = _wallAcross(camera, full * 0.5);
    world.update();
    for (var i = 0; i < 60; i++) {
      camera.follow(Vector3.zero(), _dt);
      steady.place(camera, _dt);
    }
    final pulled = _reach(steady.place(camera, _dt), camera);
    world
      ..remove(wall)
      ..update();

    // The rig alone jumps straight back out.
    camera.follow(Vector3.zero(), _dt);
    expect(_reach(camera.eye, camera) - pulled, greaterThan(1.0));

    var last = _reach(steady.place(camera, _dt), camera);
    expect(last, closeTo(pulled, 1e-6), reason: 'held for a moment');
    var steps = 0;
    while ((full - last).abs() > 0.01 && steps < 600) {
      camera.follow(Vector3.zero(), _dt);
      final reach = _reach(steady.place(camera, _dt), camera);
      expect(reach - last, lessThan(0.25), reason: 'no jump on the way out');
      expect(reach, greaterThanOrEqualTo(last - 1e-6));
      last = reach;
      steps++;
    }
    expect(steps, greaterThan(30));
    expect(steps, lessThan(600));
  });
}
