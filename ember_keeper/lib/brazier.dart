import 'dart:math' as math;

import 'package:flame/effects.dart';
import 'package:flame/components.dart';
import 'package:flame_flutter3d/flame_flutter3d.dart';
import 'package:flutter/animation.dart' show Curves;
import 'package:flutter3d/flutter3d.dart';
import 'package:flutter3d_game/flutter3d_game.dart'
    show Collider, ColliderKind, CollisionSphere;
import 'package:flutter3d_particles/flutter3d_particles.dart';

import 'game.dart';

/// Жаровня: принимает угольки, на третьем загорается и горит до конца
/// партии. Огонь — частицы, свет — точечный источник с мерцанием от шага.
final class Brazier extends Object3dComponent
    with FixedStepUpdate, HasGameReference<EmberKeeperGame> {
  Brazier({
    required GraphicsDevice device,
    required super.scene,
    required super.position,
  }) : body = Collider(
         shape: CollisionSphere(0.8),
         position: EmberKeeperGame.plane.to3d(position!, at: 0.5),
         kind: ColliderKind.trigger,
       ),
       super(
         node: SceneNode(name: 'brazier'),
         plane: EmberKeeperGame.plane,
         direction: SyncDirection.flameToScene,
       ) {
    node.add(light);
    visual
      ..add(
        _part(
          device,
          const CylinderShape(
            radiusTop: 0.42,
            radiusBottom: 0.55,
            height: 0.22,
            segments: 8,
          ),
          _stone,
        )..setPosition(0.0, 0.11, 0.0),
      )
      ..add(
        _part(
          device,
          const CylinderShape(
            radiusTop: 0.08,
            radiusBottom: 0.13,
            height: 0.6,
            segments: 8,
          ),
          _iron,
        )..setPosition(0.0, 0.5, 0.0),
      )
      ..add(_part(device, _bowl, _iron))
      ..add(
        _part(
          device,
          const CylinderShape(
            radiusTop: 0.46,
            radiusBottom: 0.3,
            height: 0.12,
            segments: 12,
          ),
          coals,
        )..setPosition(0.0, 1.0, 0.0),
      );
  }

  /// Чаша: профиль снаружи вверх и внутрь, повёрнутый вокруг оси.
  static final LatheShape _bowl = LatheShape(
    profile: <Vector2>[
      Vector2(0.0, 0.78),
      Vector2(0.16, 0.8),
      Vector2(0.48, 0.96),
      Vector2(0.64, 1.12),
      Vector2(0.58, 1.14),
      Vector2(0.44, 1.02),
      Vector2(0.0, 0.98),
    ],
    segments: 12,
  );

  static final RenderMaterial _stone = RenderMaterial(
    name: 'stone',
    baseColor: LinearColor.fromSrgb(0.5, 0.48, 0.45),
    roughness: 0.9,
  );

  static final RenderMaterial _iron = RenderMaterial(
    name: 'iron',
    baseColor: LinearColor.fromSrgb(0.2, 0.18, 0.17),
    metallic: 0.5,
    roughness: 0.6,
  );

  /// Угли в чаше: свои у каждой жаровни, тёмные, пока она не горит.
  final RenderMaterial coals = RenderMaterial(
    name: 'coals',
    baseColor: LinearColor.fromSrgb(0.09, 0.07, 0.06),
    roughness: 0.95,
  );

  /// Сколько угольков нужно, чтобы загорелась.
  static const int needs = 3;

  /// Радиус круга света, в метрах: дальше огоньки не боятся.
  static const double glow = 4.0;

  static final double _bright = 7.0 * LightNode.legacyUnit;

  /// Тело в мире столкновений моста: его касается датчик хранителя.
  final Collider body;

  /// Свет над чашей: тёмный, пока жаровня не горит.
  final LightNode light = LightNode(
    type: LightType.point,
    color: const LinearColor(1.0, 0.62, 0.3),
    intensity: 0.0,
    range: glow + 2.0,
    // Огонь отбрасывает тени: хранитель, ножка и камни — от каждой жаровни.
    castsShadow: true,
    name: 'brazier light',
  )..setPosition(0.0, 2.1, 0.0);

  /// Сколько угольков уже принесено.
  int fed = 0;
  int _steps = 0;

  bool get lit => fed >= needs;

  static MeshNode _part(
    GraphicsDevice device,
    Shape shape,
    RenderMaterial material,
  ) => MeshNode(DeviceMesh.upload(device, shape.build()), material);

  /// Берёт из [carried] сколько нужно; отвечает, сколько взяла.
  int feed(int carried) {
    if (lit) return 0;
    final taken = math.min(carried, needs - fed);
    fed += taken;
    // Каждый уголёк разжигает угли в чаше чуть сильнее: видно, сколько ещё.
    if (!lit) coals.emissive = LinearColor(0.35 * fed, 0.08 * fed, 0.0);
    if (lit) ignite();
    return taken;
  }

  /// Снова холодная: новая партия.
  void reset() {
    fed = 0;
    _steps = 0;
    light.intensity = 0.0;
    coals.emissive = LinearColor.black;
    tint = LinearColor.white;
    scale.setValues(1.0, 1.0);
    children.whereType<Effect>().toList().forEach(remove);
  }

  /// Розжиг: эффекты Flame на трёхмерной жаровне.
  void ignite() {
    addAll(<Component>[
      ScaleEffect.by(
        Vector2.all(1.4),
        EffectController(
          duration: 0.15,
          reverseDuration: 0.35,
          curve: Curves.easeOut,
        ),
      ),
      TintEffect(
        const LinearColor(1.35, 1.0, 0.8),
        EffectController(duration: 0.6),
      ),
    ]);
    game.sparks(position);
  }

  @override
  void fixedUpdate(double step) {
    if (!lit) return;
    _steps++;
    // Мерцание от номера шага, а не от часов: одна партия — один свет.
    final flicker =
        1.0 + 0.18 * math.sin(_steps * 0.37) + 0.09 * math.sin(_steps * 1.31);
    light.intensity = _bright * flicker;
    coals.emissive = LinearColor(1.8 * flicker, 0.42 * flicker, 0.03);
    if (_steps % 3 == 0) game.burn(position);
    if (_steps % 9 == 0) game.smoke(position);
    if (_steps % 7 == 0) game.cinders(position);
  }
}

/// Огонь и дым: два пула частиц, два вызова на все жаровни. Пламя —
/// мягкие светящиеся диски, которые складываются в огонь и уходят в bloom;
/// дым — тёмные клубы, которые затемняют то, что за ними.
final class Fire {
  Fire(GraphicsDevice device)
    : mesh = DeviceMesh.upload(
        device,
        const SphereShape(radius: 0.5, segments: 8).build(),
      );

  final DeviceMesh mesh;

  final Particles3dComponent flames = Particles3dComponent(
    system: ParticleSystem(capacity: 512),
    plane: EmberKeeperGame.plane,
  );

  final Particles3dComponent soot = Particles3dComponent(
    system: ParticleSystem(capacity: 256),
    plane: EmberKeeperGame.plane,
  );

  void drawWith(Renderer renderer) {
    renderer.renderSteps.addContributor(
      ParticleContributor(flames.system, softness: 0.25),
    );
    soot.drawWith(renderer, mesh, blend: MeshParticleContributor.darkening);
  }

  static const LinearColor _core = LinearColor(6.0, 3.2, 1.0, 1.0);
  static const LinearColor _hot = LinearColor(4.0, 1.5, 0.3, 1.0);
  static const LinearColor _cool = LinearColor(0.9, 0.12, 0.02, 0.0);
  static const LinearColor _sootThick = LinearColor(0.16, 0.16, 0.18, 1.0);
  static const LinearColor _sootThin = LinearColor(0.03, 0.03, 0.04, 1.0);

  static const ParticleEffect flame = ParticleEffect(
    count: 4,
    emitter: ConeEmitter(speed: Range(0.6, 1.3), halfAngle: 0.3),
    lifetime: Range(0.45, 0.75),
    size: Range(0.55, 0.85),
    color: _core,
    affectors: <ParticleAffector>[
      ParticleGravity(acceleration: 2.0),
      ParticleTurbulence(strength: 1.2, scale: 0.8),
      ParticleColorOverLife(_hot, _cool),
      ParticleSizeOverLife(from: 1.0, to: 0.2),
    ],
  );

  static const ParticleEffect puff = ParticleEffect(
    count: 1,
    emitter: ConeEmitter(speed: Range(0.5, 0.9), halfAngle: 0.25),
    lifetime: Range(1.8, 2.6),
    size: Range(0.3, 0.45),
    color: _sootThick,
    affectors: <ParticleAffector>[
      ParticleGravity(acceleration: 0.4),
      ParticleTurbulence(strength: 0.6, scale: 0.5),
      ParticleColorOverLife(_sootThick, _sootThin),
      ParticleSizeOverLife(from: 0.6, to: 2.6),
      ParticleFade(startsAt: 0.3),
    ],
  );

  /// Искры, что всё время летят вверх из горящей чаши.
  static const ParticleEffect cinder = ParticleEffect(
    count: 1,
    emitter: ConeEmitter(speed: Range(1.5, 3.0), halfAngle: 0.4),
    lifetime: Range(0.9, 1.5),
    size: Range(0.08, 0.14),
    color: _core,
    affectors: <ParticleAffector>[
      ParticleDrag(0.6),
      ParticleTurbulence(strength: 2.0, scale: 0.7),
      ParticleColorOverLife(_hot, _cool),
    ],
  );

  static const ParticleEffect spark = ParticleEffect(
    count: 32,
    emitter: SphereEmitter(speed: Range(2.5, 5.0)),
    lifetime: Range(0.5, 0.9),
    size: Range(0.12, 0.22),
    color: _core,
    affectors: <ParticleAffector>[
      ParticleGravity.world(),
      ParticleColorOverLife(_core, _cool),
      ParticleSizeOverLife(),
    ],
  );
}
