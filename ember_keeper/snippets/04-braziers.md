<a id="step-04"></a>

## 04 · жаровни

Что появится: пять жаровен; три уголька — и жаровня вспыхивает: огонь, искры, дым и свет.

Ветка `ember/step-04-braziers` — это `ember/step-03-embers` плюс правки ниже. Догнать готовое: `tool/goto.sh 04`.

Код вехи: <https://github.com/pleiondev/flutter3d-voronezh-meetup/tree/ember/step-04-braziers/ember_keeper>

Сравнить с прошлой вехой: <https://github.com/pleiondev/flutter3d-voronezh-meetup/compare/ember/step-03-embers...ember/step-04-braziers>

![04 · жаровни](docs/steps/04-braziers.png)

Ассетов нет. Готовый код: 3 файла (вставить). Вживую: 4 вставки, 33 строки кода игры.

Эффекты движка — что увидим:

- точечный свет огня с тенями (`castsShadow: true`);
- огонь, искры и дым частицами;
- свечение углей в чаше.

### Пакеты

Новые пакеты и ассеты в pubspec.

#### Шаг 1. вставка в `pubspec.yaml`

В `pubspec.yaml` найдите строку `flutter3d_game: ^1.0.0-rc.4` и вставьте после неё строки «+»:

```diff
   flutter3d_game: ^1.0.0-rc.4
+  flutter3d_particles: ^1.0.0-rc.4
 
```

Новый вариант:

```yaml
  flutter3d_game: ^1.0.0-rc.4
  flutter3d_particles: ^1.0.0-rc.4

```

#### Шаг 2. Команда: пакеты с pub.dev

Выполните в корне проекта:

```sh
flutter pub get
```

### Готовый код и код игры

В нём: жаровня `lib/brazier.dart` (камень, железо, чаша из `LatheShape`, частицы, точечный свет с тенями), хранитель кормит жаровню, тест.

#### Шаг 3. готовый код `lib/brazier.dart`

<details><summary>lib/brazier.dart · готовый код, 276 строк — Жаровня: принимает угольки, на третьем загорается и горит до конца</summary>

Создайте файл `lib/brazier.dart` и вставьте в него готовый код:

```dart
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
```

</details>

#### Шаг 4. готовый код `test/brazier_test.dart`

<details><summary>test/brazier_test.dart · готовый код, 105 строк — test/brazier_test.dart</summary>

Создайте файл `test/brazier_test.dart` и вставьте в него готовый код:

```dart
import 'package:ember_keeper/brazier.dart';
import 'package:flame/effects.dart';
import 'package:flame_flutter3d/flame_flutter3d.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter3d/flutter3d.dart';
import 'package:flutter3d_cpu/testing.dart';
import 'package:ember_keeper/game.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  test('three embers light a brazier and empty the hands', () async {
    final game = await openGame();
    final brazier = game.braziers3d.first;
    game.keeper
      ..carried = 3
      ..position = brazier.position + Vector2(0.5, 0);
    runSteps(game, 3);
    expect(brazier.lit, isTrue);
    expect(game.keeper.carried, 0);
    expect(game.litBraziers, 1);
  });

  test(
    'one ember stays with the brazier, which then needs one fewer',
    () async {
      final game = await openGame();
      final brazier = game.braziers3d.first;
      game.keeper
        ..carried = 1
        ..position = brazier.position + Vector2(0.5, 0);
      runSteps(game, 3);
      expect(brazier.lit, isFalse);
      expect(game.keeper.carried, 0);
      expect(Brazier.needs - brazier.fed, 2);
      expect(game.litBraziers, 0);
    },
  );

  test(
    'lighting bounces and warms the brazier through Flame effects',
    () async {
      final game = await openGame();
      final brazier = game.braziers3d.first..feed(3);
      game.update(0);
      expect(brazier.children.whereType<ScaleEffect>(), hasLength(1));
      expect(brazier.children.whereType<TintEffect>(), hasLength(1));
      for (var i = 0; i < 90; i++) {
        game.update(1 / 60);
      }
      expect(brazier.children.whereType<Effect>(), isEmpty);
      expect(brazier.scale.x, closeTo(1.0, 1e-3));
      expect(brazier.scale.y, closeTo(1.0, 1e-3));
      expect(brazier.tint, isNot(LinearColor.white));
    },
  );

  test(
    'a lit brazier lights the ground round it, an unlit one does not',
    () async {
      final kit = cpuTestDevice(width: 64, height: 64);
      final game = await initializeGame(EmberKeeperGame.new);
      game.open3d(kit.device);
      await game.ready();
      final brazier = game.braziers3d.first;
      final eye = CameraNode()
        ..setPositionFrom(brazier.scenePosition + Vector3(0, 7, 0.01))
        ..lookAt(brazier.scenePosition);
      game.scene.add(eye);
      // Particles are not drawn here: the renderer is never handed to the game.
      final renderer = Renderer.create(
        device: kit.device,
        fallbackAlbedo: kit.albedo,
        fallbackNormal: kit.normal,
      );
      Future<double> brightness() async {
        final frame = renderer.render(
          width: 64,
          height: 64,
          scene: game.scene,
          views: <CameraView>[CameraView(camera: eye)],
          settings: const RenderSettings(),
        );
        final rgba = (await kit.device.readback(
          frame.frame,
        )).buffer.asUint8List();
        var sum = 0;
        for (var i = 0; i < rgba.length; i += 4) {
          sum += rgba[i] + rgba[i + 1] + rgba[i + 2];
        }
        return sum / (rgba.length / 4);
      }

      runSteps(game, 10);
      expect(brazier.light.intensity, 0.0);
      final dark = await brightness();
      brazier.feed(3);
      runSteps(game, 10);
      expect(brazier.light.intensity, greaterThan(0.0));
      final lit = await brightness();
      expect(lit, greaterThan(dark + 10), reason: 'dark $dark, lit $lit');
    },
  );
}
```

</details>

#### Шаг 5. готовые правки `lib/keeper.dart`

<details><summary>lib/keeper.dart · 2 правки, 3 строки</summary>

В `lib/keeper.dart` найдите строку `import 'ember.dart';` и вставьте перед ней строки «+»:

```diff
 
+import 'brazier.dart';
 import 'ember.dart';
```

Новый вариант:

```dart

import 'brazier.dart';
import 'ember.dart';
```

В `lib/keeper.dart` найдите строку `game.embers.take(other);` и вставьте после неё строки «+»:

```diff
       game.embers.take(other);
+    } else if (other is Brazier && carried > 0) {
+      carried -= other.feed(carried);
     }
```

Новый вариант:

```dart
      game.embers.take(other);
    } else if (other is Brazier && carried > 0) {
      carried -= other.feed(carried);
    }
```

</details>

Игра ставит пять жаровен и отдаёт рендерер частицам огня.

#### Шаг 6. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `import 'ember.dart';` и вставьте перед ней строки «+»:

```diff
 
+import 'brazier.dart';
 import 'ember.dart';
```

Новый вариант:

```dart

import 'brazier.dart';
import 'ember.dart';
```

#### Шаг 7. замена в `lib/game.dart`

В `lib/game.dart` найдите строку `int get litBraziers => 0;` и замените строки «-» строками «+»:

```diff
   /// Сколько жаровен горит.
-  int get litBraziers => 0;
+  int get litBraziers => braziers3d.where((b) => b.lit).length;
+
+  /// Пять жаровен по кругу.
+  final List<Brazier> braziers3d = <Brazier>[];
+
+  /// Огонь и дым всех жаровен.
+  late final Fire fire;
 
```

Новый вариант:

```dart
  /// Сколько жаровен горит.
  int get litBraziers => braziers3d.where((b) => b.lit).length;

  /// Пять жаровен по кругу.
  final List<Brazier> braziers3d = <Brazier>[];

  /// Огонь и дым всех жаровен.
  late final Fire fire;

```

#### Шаг 8. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `camera.viewport.add(Hud());` и вставьте после неё строки «+»:

```diff
     camera.viewport.add(Hud());
+    fire = Fire(device);
+    for (var i = 0; i < braziers; i++) {
+      final at = Vector2(0.0, -5.6)..rotate(i * 2.0 * math.pi / braziers);
+      final brazier = Brazier(device: device, scene: scene, position: at);
+      colliders.add(collisionWorld.add(brazier.body), brazier);
+      braziers3d.add(brazier);
+    }
+    addAll(<Component>[...braziers3d, fire.flames, fire.soot]);
     // Камера едет за хранителем, каким его видно между шагами, — без рывков.
```

Новый вариант:

```dart
    camera.viewport.add(Hud());
    fire = Fire(device);
    for (var i = 0; i < braziers; i++) {
      final at = Vector2(0.0, -5.6)..rotate(i * 2.0 * math.pi / braziers);
      final brazier = Brazier(device: device, scene: scene, position: at);
      colliders.add(collisionWorld.add(brazier.body), brazier);
      braziers3d.add(brazier);
    }
    addAll(<Component>[...braziers3d, fire.flames, fire.soot]);
    // Камера едет за хранителем, каким его видно между шагами, — без рывков.
```

#### Шаг 9. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `);` и вставьте после неё строки «+»:

```diff
   );
 
+  @override
+  void onRenderer3d(Renderer renderer) => fire.drawWith(renderer);
+
+  /// Язычки пламени над чашей жаровни в [at].
+  void burn(Vector2 at) => fire.flames.burstAt(Fire.flame, at, elevation: 1.0);
+
+  /// Клуб дыма над жаровней в [at].
+  void smoke(Vector2 at) => fire.soot.burstAt(Fire.puff, at, elevation: 1.6);
+
+  /// Искра, улетающая из горящей чаши в [at].
+  void cinders(Vector2 at) =>
+      fire.flames.burstAt(Fire.cinder, at, elevation: 1.1);
+
+  /// Сноп искр при розжиге.
+  void sparks(Vector2 at) =>
+      fire.flames.burstAt(Fire.spark, at, elevation: 1.0);
+
   @override
   void fixedUpdate(double step) {
```

Новый вариант:

```dart
  );

  @override
  void onRenderer3d(Renderer renderer) => fire.drawWith(renderer);

  /// Язычки пламени над чашей жаровни в [at].
  void burn(Vector2 at) => fire.flames.burstAt(Fire.flame, at, elevation: 1.0);

  /// Клуб дыма над жаровней в [at].
  void smoke(Vector2 at) => fire.soot.burstAt(Fire.puff, at, elevation: 1.6);

  /// Искра, улетающая из горящей чаши в [at].
  void cinders(Vector2 at) =>
      fire.flames.burstAt(Fire.cinder, at, elevation: 1.1);

  /// Сноп искр при розжиге.
  void sparks(Vector2 at) =>
      fire.flames.burstAt(Fire.spark, at, elevation: 1.0);

  @override
  void fixedUpdate(double step) {
```

Запуск:

```sh
flutter run -d macos
```

Проверить глазами: с каждым угольком угли в чаше тлеют ярче; на третьем жаровня подпрыгивает и вспыхивает, летят искры, огонь дымит, трава вокруг освещена, тень хранителя ложится от огня.
