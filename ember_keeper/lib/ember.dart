import 'dart:math' as math;

import 'package:flame/collisions.dart' show CollisionCallbacks;
import 'package:flame/components.dart';
import 'package:flame_flutter3d/flame_flutter3d.dart';
import 'package:flutter3d/flutter3d.dart';
import 'package:flutter3d_game/flutter3d_game.dart'
    show Collider, ColliderKind, CollisionSphere;

import 'game.dart';

/// Уголёк: слот в общем [InstancedMeshNode] и датчик в мире столкновений
/// моста. Сто угольков — один вызов отрисовки.
final class Ember extends InstancedObject3dComponent with CollisionCallbacks {
  Ember({required super.batch, required super.position, required this.body})
    : super(plane: EmberKeeperGame.plane, elevation: 0.25);

  /// Тело уголька в мире столкновений: его касается датчик хранителя.
  final Collider body;
}

/// Все угольки острова: появляются по одному, с места, которое решает
/// зерно игры, и не больше [most] сразу.
final class EmberField extends Component
    with FixedStepUpdate, HasGameReference<EmberKeeperGame> {
  EmberField(GraphicsDevice device)
    : batch = InstancedMeshNode(
        // Гранёный камешек, а не шар: семь граней по кругу, четыре пояса.
        DeviceMesh.upload(
          device,
          const SphereShape(radius: 0.2, segments: 7, rings: 4).build(),
        ),
        RenderMaterial(
          name: 'ember',
          baseColor: LinearColor.fromSrgb(0.2, 0.05, 0.02),
          // Ярче единицы: такое свечение подхватывает bloom.
          emissive: _glow,
          roughness: 0.8,
        ),
        capacity: 128,
        name: 'embers',
        // Светятся сами: тень от угольков только множила бы проходы.
      )..castsShadow = false;

  static const LinearColor _glow = LinearColor(1.4, 0.3, 0.02);

  double _time = 0.0;

  /// Угольки тлеют: свечение дышит, медленно и все вместе.
  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;
    final breath = 0.75 + 0.25 * math.sin(_time * 2.6);
    batch.material.emissive = _glow.scaled(breath);
  }

  /// Сколько угольков лежит на острове сразу.
  static const int most = 20;

  /// Секунд между угольками.
  static const double every = 1.2;

  final InstancedMeshNode batch;
  final List<Ember> embers = <Ember>[];
  double _untilNext = 0.0;

  @override
  void fixedUpdate(double step) {
    if (!game.playing) return;
    _untilNext -= step;
    if (_untilNext > 0.0 || embers.length >= most) return;
    _untilNext = every;
    spawn(randomSpot());
  }

  /// Место на острове из генератора игры, не под ногами у хранителя.
  Vector2 randomSpot() {
    final random = game.random;
    final reach = EmberKeeperGame.islandRadius - 1.2;
    final at = Vector2(math.sqrt(random.nextDouble()) * reach, 0.0)
      ..rotate(random.nextDouble() * 2.0 * math.pi);
    return at.distanceTo(game.keeper.position) < 1.5 ? -at : at;
  }

  /// Кладёт уголёк в [at] на плоскости Flame.
  Ember spawn(Vector2 at) {
    final body = game.collisionWorld.add(
      Collider(
        shape: CollisionSphere(0.3),
        position: EmberKeeperGame.plane.to3d(at, at: 0.25),
        kind: ColliderKind.trigger,
      ),
    );
    final ember = Ember(batch: batch, position: at.clone(), body: body);
    game.colliders.add(body, ember);
    embers.add(ember);
    add(ember);
    return ember;
  }

  /// Убирает все угольки: новая партия.
  void clear() {
    List<Ember>.of(embers).forEach(take);
    _untilNext = 0.0;
  }

  /// Забирает [ember] с земли. Из обработчика столкновения: тело уходит из
  /// мира после рассылки контактов.
  void take(Ember ember) {
    embers.remove(ember);
    game.collisionWorld.removeLater(ember.body);
    ember.removeFromParent();
  }
}
