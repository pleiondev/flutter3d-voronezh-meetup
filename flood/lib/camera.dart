/// The follow camera's distance from the runner, eased where the engine's
/// rig snaps: in quickly when a wall comes between them, back out slowly once
/// the way has been clear for a moment.
///
/// The rig pulls the camera in front of a wall afresh every frame and lets it
/// go just as abruptly, so a wall edge sliding across the line of sight moved
/// the picture by metres in one frame, and an edge the ray grazed made it
/// flicker between near and far. Here the rig's answer is a target the
/// distance eases towards, with two rates and a pause: the way in is fast,
/// the way out slow and only after [SteadyReach.hold] seconds without a wall,
/// so a grazing edge holds the camera in rather than bouncing it. Whatever
/// the easing says, the camera stays [SteadyReach.margin] short of the first
/// wall on the line from the runner: easing never goes through one. In the
/// open nothing changes: the rig's camera is used as it is.
library;

import 'dart:math' as math;

import 'package:flutter3d_game/flutter3d_game.dart';
import 'package:flutter3d_game_platformer/flutter3d_game_platformer.dart';
import 'package:flutter3d_sim/flutter3d_sim.dart' show easeFactor;

/// Where the follow camera is drawn: the rig's eye, its distance eased.
final class SteadyReach {
  /// A distance kept out of [world]'s walls.
  SteadyReach(
    this.world, {
    this.closing = 12.0,
    this.opening = 2.5,
    this.hold = 0.3,
    this.margin = 0.12,
  });

  /// Where the walls are: the same world the rig keeps out of.
  final CollisionWorld world;

  /// How much of the gap closes in a second when the wall comes nearer.
  final double closing;

  /// How much of the gap closes in a second on the way back out.
  final double opening;

  /// How long the way must stay clear before the camera starts back out,
  /// in seconds.
  final double hold;

  /// How close to a wall the camera may get while it eases in, in metres;
  /// less than the rig's own clearance, which is where it settles.
  final double margin;

  final RayHit _hit = RayHit();
  final Vector3 _eye = Vector3.zero();

  /// The eased distance, or null while the camera is the rig's own.
  double? _reach;

  /// The distance drawn last frame.
  double? _last;

  /// How long the way has been clear, in seconds.
  double _clear = 0.0;

  /// Where to draw [camera] this frame, [dt] seconds after the last. Call
  /// after FollowCamera.follow; the vector is reused.
  Vector3 place(FollowCamera camera, double dt) {
    final target = camera.target;
    final shown = camera.eye;
    final toEye = shown - target;
    final wanted = toEye.length;
    if (wanted <= 1e-4) return _settle(shown, wanted);
    toEye.scale(1.0 / wanted);
    final free = (camera.rig.freeEye - target).length;
    final reach = _reach ?? _last ?? wanted;
    final hits = world.rayCast(
      target,
      toEye,
      math.max(free, reach) + margin,
      _hit,
      mask: CollisionLayers.world,
    );
    // The rig pulled the camera in: a wall short of where it wants to be.
    final blocked = hits && _hit.distance <= free;
    if (_reach == null && !blocked) return _settle(shown, wanted);

    var next = reach;
    if (wanted < reach) {
      next += (wanted - reach) * easeFactor(closing, dt);
      _clear = 0.0;
    } else {
      _clear += dt;
      if (_clear >= hold) next += (wanted - reach) * easeFactor(opening, dt);
    }
    if (hits) {
      // Never past the wall, and never nearer than the rig gives up at.
      final floor = math.min(wanted, camera.rig.minDistance);
      next = math.min(next, math.max(_hit.distance - margin, floor));
    }
    if (!blocked && (wanted - next).abs() < 0.01) {
      _reach = null;
      return _settle(shown, wanted);
    }
    _reach = next;
    _last = next;
    return _eye
      ..setFrom(target)
      ..addScaled(toEye, next);
  }

  Vector3 _settle(Vector3 shown, double reach) {
    _last = reach;
    return _eye..setFrom(shown);
  }
}
