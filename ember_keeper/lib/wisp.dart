import 'dart:math' as math;

import 'package:flame/collisions.dart' show CollisionCallbacks;
import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flame_flutter3d/flame_flutter3d.dart';
import 'package:flutter/animation.dart' show Curves;
import 'package:flutter3d/flutter3d.dart';
import 'package:flutter3d_game/flutter3d_game.dart'
    show Collider, ColliderKind, CollisionSphere;
import 'package:flutter3d_particles/flutter3d_particles.dart';

import 'brazier.dart';
import 'game.dart';
import 'keeper.dart';

/// Блуждающий огонёк: летит к хранителю, когда тот несёт угольки, и
/// отнимает один при касании. В круг света горящей жаровни не входит.
final class Wisp extends Object3dComponent
    with
        FixedStepUpdate,
        HasGameReference<EmberKeeperGame>,
        CollisionCallbacks {
  Wisp({
    required DeviceMesh mesh,
    required super.scene,
    required super.position,
  }) : super(
         node: SceneNode(name: 'wisp'),
         plane: EmberKeeperGame.plane,
         direction: SyncDirection.flameToScene,
         elevation: 1.1,
       ) {
    visual
      ..add(
        MeshNode(
          mesh,
          RenderMaterial(
            name: 'wisp',
            baseColor: LinearColor.fromSrgb(0.6, 0.9, 1.0),
            emissive: const LinearColor(1.5, 4.0, 6.0),
          ),
        )..castsShadow = false,
      )
      // Холодный свет вокруг: огонёк видно по траве, а не только в небе.
      ..add(
        LightNode(
          type: LightType.point,
          color: const LinearColor(0.5, 0.85, 1.0),
          intensity: 2.0 * LightNode.legacyUnit,
          range: 3.5,
          name: 'wisp light',
        ),
      );
  }

  /// Метров в секунду: хранитель (4 м/с) от огонька уходит.
  static const double speed = 2.6;

  /// Секунд после кражи, пока огонёк не охотится.
  static const double rest = 3.0;

  final Collider body = Collider(
    shape: CollisionSphere(0.45),
    position: Vector3.zero(),
    kind: ColliderKind.trigger,
  );

  double _resting = 0.0;
  int _steps = 0;

  bool get resting => _resting > 0.0;

  void placeBody() => body
    ..moveTo(plane.to3d(position, at: 0.5))
    ..refreshBounds();

  @override
  void fixedUpdate(double step) {
    _steps++;
    if (_steps % 4 == 0) game.trail(position);
    if (!game.playing) return;
    _resting = math.max(0.0, _resting - step);
    final keeper = game.keeper;
    final before = position.clone();
    if (!resting && keeper.carried > 0) {
      final toward = keeper.position - position;
      if (toward.length2 > 1e-6) {
        position.add(toward.normalized()..scale(speed * step));
      }
    } else {
      // Кружит на месте, пока хранитель с пустыми руками.
      position.add(
        Vector2(math.cos(_steps * 0.03), math.sin(_steps * 0.03))
          ..scale(0.8 * step),
      );
    }
    _keepOutOfLight(before);
  }

  /// Выталкивает из круга света каждой горящей жаровни, а если и так не
  /// вышло — оставляет там, где огонёк был до шага.
  void _keepOutOfLight(Vector2 before) {
    final lit = game.braziers3d.where((b) => b.lit).toList();
    for (final brazier in lit) {
      final away = position - brazier.position;
      if (away.length < Brazier.glow) {
        position.setFrom(
          brazier.position + (away.normalized()..scale(Brazier.glow)),
        );
      }
    }
    if (lit.any((b) => b.position.distanceTo(position) < Brazier.glow - 1e-6)) {
      position.setFrom(before);
    }
  }

  /// Кража: огонёк коснулся хранителя с угольками.
  @override
  void onCollisionStart(Set<Vector2> points, PositionComponent other) {
    super.onCollisionStart(points, other);
    if (other is! Keeper || resting || other.carried == 0 || !game.playing) {
      return;
    }
    other.carried--;
    _resting = rest;
    // Видно и слышно, что уголёк отняли: сноп искр у хранителя.
    game.wisps.stolenAt = game.elapsed;
    game.sparks(other.position);
    final away = (position - other.position)..normalize();
    // Отлёт — обычный MoveEffect Flame на трёхмерном огоньке.
    add(
      MoveEffect.by(
        away..scale(4.0),
        EffectController(duration: 0.7, curve: Curves.easeOutCubic),
      ),
    );
  }
}

/// Огоньки острова: с 30-й секунды по одному каждые восемь, до четырёх.
final class WispSwarm extends Component
    with FixedStepUpdate, HasGameReference<EmberKeeperGame> {
  WispSwarm(GraphicsDevice device)
    : mesh = DeviceMesh.upload(device, const SphereShape(radius: 0.3).build());

  static const double from = 30.0;
  static const int most = 4;

  final DeviceMesh mesh;
  final List<Wisp> wisps = <Wisp>[];

  /// Когда огонёк последний раз отнял уголёк, в секундах партии.
  double stolenAt = -10.0;

  /// Таймер Flame, но идущий шагами игры, а не кадрами.
  late final Timer _every = Timer(8.0, repeat: true, onTick: _spawnAtShore);

  @override
  void fixedUpdate(double step) {
    if (!game.playing || game.elapsed < from) return;
    if (wisps.isEmpty) _spawnAtShore();
    _every.update(step);
  }

  void _spawnAtShore() {
    if (wisps.length >= most) return;
    spawn(
      Vector2(EmberKeeperGame.islandRadius - 0.5, 0.0)
        ..rotate(game.random.nextDouble() * 2.0 * math.pi),
    );
  }

  Wisp spawn(Vector2 at) {
    final wisp = Wisp(mesh: mesh, scene: game.scene, position: at.clone());
    wisp.placeBody();
    game.colliders
      ..add(game.collisionWorld.add(wisp.body), wisp)
      ..bridge(collider: wisp.body, component: wisp);
    wisps.add(wisp);
    add(wisp);
    return wisp;
  }

  void placeBodies() {
    for (final wisp in wisps) {
      wisp.placeBody();
    }
  }

  /// Убирает всех: новая партия.
  void clear() {
    for (final wisp in wisps) {
      game.collisionWorld.removeLater(wisp.body);
      wisp.removeFromParent();
    }
    wisps.clear();
    stolenAt = -10.0;
    _every.reset();
  }
}

/// Хвост огонька: голубые искры в общем аддитивном пуле.
const ParticleEffect wispTrail = ParticleEffect(
  count: 1,
  emitter: SphereEmitter(speed: Range(0.1, 0.4)),
  lifetime: Range(0.5, 0.8),
  size: Range(0.18, 0.3),
  color: LinearColor(0.6, 1.6, 2.4, 1.0),
  affectors: <ParticleAffector>[ParticleSizeOverLife()],
);
