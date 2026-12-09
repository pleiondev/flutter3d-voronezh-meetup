import 'dart:async';
import 'dart:math' as math;

import 'package:flame/collisions.dart' show CollisionCallbacks;
import 'package:flame/components.dart';
import 'package:flame_flutter3d/flame_flutter3d.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter3d/flutter3d.dart';
import 'package:flutter3d_game/flutter3d_game.dart'
    show Collider, ColliderKind, CollisionSphere;

import 'brazier.dart';
import 'ember.dart';

import 'game.dart';
import 'island.dart';

/// Хранитель: компонент Flame, нарисованный в 3D. Flame пишет его место в
/// сцену (`SyncDirection.flameToScene`), а движение считается в шагах.
/// Рисуется он моделью со скелетом: бег, пока идёт, и покой, когда стоит.
final class Keeper extends Object3dComponent
    with
        FixedStepUpdate,
        HasGameReference<EmberKeeperGame>,
        CollisionCallbacks,
        StepFollower {
  Keeper({required this.device, required super.scene})
    : super(
        node: SceneNode(name: 'keeper'),
        plane: EmberKeeperGame.plane,
        direction: SyncDirection.flameToScene,
      ) {
    node.add(lantern);
  }

  final GraphicsDevice device;

  /// Хранитель, каким его видно: между прошлым шагом и этим, на долю
  /// `alpha` кадра. Шаги идут 60 раз в секунду, кадры — как получится;
  /// нарисованный по шагам, он дёргался бы, а камера за ним.
  late final Object3dComponent shown = Object3dComponent(
    node: SceneNode(name: 'keeper shown'),
    scene: scene,
    plane: plane,
    direction: SyncDirection.flameToScene,
  );

  static const String _idle = 'CharacterArmature|Idle';
  static const String _run = 'CharacterArmature|Run';

  final Vector2 _before = Vector2.zero();
  Registration? _following;
  ModelAnimationComponent? _animation;
  double _facing = 0.0;

  @override
  void onLoad() {
    add(shown);
    // Модель догружается сама: до неё хранитель невидим, но уже ходит.
    unawaited(_dress());
  }

  Future<void> _dress() async {
    final ModelAsset model;
    try {
      model = await loadModel(device, 'keeper');
    } on Object catch (error) {
      debugPrint('keeper: модели нет: ${'$error'.split('\n').first}');
      return;
    }
    final drawn = model.instantiate(
      scene,
      parent: shown.visual,
      name: 'keeper model',
    );
    // Синюю куртку модели — в рыжую шубку: хранитель огня.
    for (final mesh in drawn.meshes) {
      switch (mesh.material.name) {
        case 'Main':
          mesh.material.baseColor = LinearColor.fromSrgb(0.9, 0.4, 0.12);
        case 'Main2':
          mesh.material.baseColor = LinearColor.fromSrgb(0.28, 0.18, 0.12);
      }
    }
    if (drawn.player case final player?) {
      add(_animation = ModelAnimationComponent(player, start: _idle));
    }
  }

  @override
  void onMount() {
    super.onMount();
    _following = game.follow(this);
  }

  @override
  void onRemove() {
    _following?.cancel();
    super.onRemove();
  }

  /// Перед каждым шагом: где хранитель был.
  @override
  void rememberPlace() => _before.setFrom(position);

  /// Метров в секунду.
  static const double speed = 4.0;

  /// Дальше от центра хранитель не заходит: там берег.
  static const double reach = EmberKeeperGame.islandRadius - 0.6;

  /// Сколько угольков хранитель несёт сразу.
  static const int hands = 3;

  /// Сколько несёт сейчас.
  int carried = 0;

  /// Датчик в мире столкновений моста, идёт за хранителем каждый шаг.
  final Collider sensor = Collider(
    shape: CollisionSphere(0.6),
    position: Vector3(0.0, 0.5, 0.0),
    kind: ColliderKind.trigger,
  );

  /// Ставит [sensor] туда, где хранитель: между шагом и рассылкой контактов.
  void placeSensor() => sensor
    ..moveTo(plane.to3d(position, at: 0.5))
    ..refreshBounds();

  /// Контакт из мира движка, пришедший как столкновение Flame.
  @override
  void onCollisionStart(Set<Vector2> points, PositionComponent other) {
    super.onCollisionStart(points, other);
    if (other is Ember && carried < hands) {
      carried++;
      game.embers.take(other);
    } else if (other is Brazier && carried > 0) {
      carried -= other.feed(carried);
    }
  }

  /// Фонарь: разгорается, пока темнеет.
  final LightNode lantern = LightNode(
    type: LightType.point,
    color: const LinearColor(1.0, 0.8, 0.55),
    intensity: 0.0,
    range: 5.0,
    name: 'lantern',
  )..setPosition(0.0, 2.2, 0.0);

  /// В центр острова, с пустыми руками: новая партия.
  void reset() {
    position.setZero();
    _before.setZero();
    carried = 0;
    heading = 0.0;
  }

  /// Куда хранитель смотрит, в радианах вокруг вертикали.
  double heading = 0.0;

  @override
  void fixedUpdate(double step) {
    if (!game.playing) return;
    final axis = game.input.moveAxis;
    // Вперёд — вверх по экрану, а это минус y Flame.
    final move = Vector2(axis.x, -axis.y)..scale(speed * step);
    if (move.length2 > 0.0) heading = math.atan2(move.x, move.y);
    position.add(move);
    if (position.length > reach) position.scaleTo(reach);
  }

  @override
  void update(double dt) {
    super.update(dt);
    lantern.intensity = 2.5 * LightNode.legacyUnit * game.dusk;
    final a = game.alpha;
    shown.position.setValues(
      (_before.x - position.x) * (1.0 - a),
      (_before.y - position.y) * (1.0 - a),
    );
    // Поворот догоняет курс за доли секунды, а не рывком.
    final turn = _wrap(heading - _facing);
    _facing += turn * math.min(1.0, 14.0 * dt);
    shown.visual.setRotation(
      Quaternion.axisAngle(Vector3(0.0, 1.0, 0.0), _facing),
    );
    _animation?.play(position == _before ? _idle : _run);
  }

  static double _wrap(double angle) =>
      (angle + math.pi) % (2.0 * math.pi) - math.pi;
}
