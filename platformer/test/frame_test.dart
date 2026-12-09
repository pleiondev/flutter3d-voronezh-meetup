/// One frame of the course drawn on the software device, with no GPU: the
/// level builds, draws, and the physics core this machine has loads.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter3d_cpu/testing.dart';
import 'package:flutter3d_game/flutter3d_game.dart';
import 'package:flutter3d_game_platformer/flutter3d_game_platformer.dart';
import 'package:flutter3d_physics_native/flutter3d_physics_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:platformer/kinds.dart';

void main() {
  test('a frame of the course draws', () async {
    final it = cpuTestDevice(width: 160, height: 90);
    final renderer = Renderer.create(
      device: it.device,
      fallbackAlbedo: it.albedo,
      fallbackNormal: it.normal,
    );
    final level = Level.fromJson(
      jsonDecode(File('assets/levels/parkour.json').readAsStringSync())
          as Map<String, Object?>,
    );
    final loaded = await LevelLoader().build(
      level,
      device: it.device,
      registry: gameRegistry(),
      rules: platformerRules(),
    );
    final eye = CameraNode(name: 'eye')
      ..setPosition(0.0, 4.0, -6.0)
      ..lookAt(Vector3(0.0, 1.0, 8.0));
    loaded.scene.add(eye);

    final frame = renderer.render(
      width: 160,
      height: 90,
      scene: loaded.scene,
      views: <CameraView>[CameraView(camera: eye)],
    );

    expect(frame.drawCalls, greaterThan(0));
  });

  test('the physics core the elements need loads here', () async {
    final start = await preparePhysics();
    expect(start.fallbackBecause, isNull);
  });
}
