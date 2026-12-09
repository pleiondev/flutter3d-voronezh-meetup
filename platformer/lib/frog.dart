/// The runner as a frog: a rigged glTF from the engine's own CC0 assets
/// (Quaternius, "Ultimate Monsters"), its clips switched by what the genre's
/// runner is doing.
///
/// The box the screen made for the runner stays the thing the camera code
/// places; the frog copies its place every frame and the box is hidden once
/// the frog is in, so a model that fails to load leaves a playable box.
library;

import 'dart:math' as math;

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter3d_game/flutter3d_game.dart';
import 'package:flutter3d_game_platformer/flutter3d_game_platformer.dart';

/// The frog's file.
const String frogModel = 'assets/models/frog.glb';

final Vector3 _at = Vector3.zero();
final Quaternion _turn = Quaternion.identity();

/// Which clip the frog plays for what the runner is doing: dead beats
/// everything, the air beats the ground, speed picks between the grounded
/// ones.
String frogClipFor(Runner runner) {
  if (!runner.health.isAlive) return 'Death';
  if (!runner.isGrounded) {
    return runner.body.velocity.y > 0.5 ? 'Jump' : 'Jump_Idle';
  }
  final v = runner.body.velocity;
  final speed = math.sqrt(v.x * v.x + v.z * v.z);
  if (speed > 3.5) return 'Run';
  if (speed > 0.4) return 'Walk';
  return 'Idle';
}

/// The model's Idle leaves the upper arms where the rig has them, straight
/// out to the sides; standing, they take Walk's first frame instead, as a
/// layer over the upper arms alone that fades in on Idle and out after it.
AnimationLayer? armsDown(ModelInstance frog, AnimationPlayer clips) {
  final walk = clips.clipNames.indexOf('Walk');
  final arms = <int>[
    for (final node in frog.nodes)
      if (node.name?.startsWith('UpperArm') ?? false) ?frog.indexOf(node),
  ];
  if (walk < 0 || arms.isEmpty) return null;
  return clips.playLayer(
    walk,
    mask: AnimationMask(arms),
    wrap: AnimationWrap.loop,
    speed: 0.0,
  )..weight = 0.0;
}

/// Puts the frog where [box] is, once it has loaded, and plays its clips.
///
/// [box] is the runner's node, placed and turned by the screen; it is hidden
/// when the frog arrives.
Future<void> dressAsFrog(
  Flutter3dEngine engine,
  Scene scene,
  SceneNode box,
  Runner runner,
) async {
  try {
    final asset = await ModelAsset.fromDocument(
      await loadModelByPath(frogModel),
      device: engine.device,
      name: frogModel,
    );
    final frog = asset.instantiate(scene, name: 'frog');
    final feet = asset.localBounds.min.y;
    final AnimationPlayer? clips = frog.player;
    final arms = clips == null ? null : armsDown(frog, clips);
    String? playing;
    box.isVisible = false;
    engine.loop.addSystem('parkour.frog', LoopPhase.render, (LoopContext frame) {
      final at = box.readPosition(_at);
      frog.root
        ..setPosition(at.x, at.y - runner.standingHalfHeight - feet, at.z)
        ..setRotation(box.readRotation(_turn));
      if (clips == null) return;
      final wanted = frogClipFor(runner);
      if (wanted != playing) {
        clips.crossFadeToNamed(
          wanted,
          fade: Duration(milliseconds: wanted == 'Jump' ? 60 : 140),
        );
        playing = wanted;
        arms?.fadeTo(wanted == 'Idle' ? 1.0 : 0.0);
      }
      final v = runner.body.velocity;
      final speed = math.sqrt(v.x * v.x + v.z * v.z);
      clips
        ..speed = wanted == 'Run' ? (speed / 6.0).clamp(0.7, 1.8) : 1.0
        ..advance(frame.dt);
    });
  } on Object catch (error) {
    debugPrint('frog: could not load $frogModel, staying a box ($error)');
  }
}
