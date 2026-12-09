<a id="step-03"></a>

## 03 · угольки

Что появится: тлеющие угольки по острову, подбор столкновениями моста, HUD Flame.

Ветка `ember/step-03-embers` — это `ember/step-02-island` плюс правки ниже. Догнать готовое: `tool/goto.sh 03`.

Код вехи: <https://github.com/pleiondev/flutter3d-voronezh-meetup/tree/ember/step-03-embers/ember_keeper>

Сравнить с прошлой вехой: <https://github.com/pleiondev/flutter3d-voronezh-meetup/compare/ember/step-02-island...ember/step-03-embers>

![03 · угольки](docs/steps/03-embers.png)

Ассетов нет. Готовый код: 4 файла (вставить). Вживую: 6 вставок, 44 строки кода игры.

Эффекты движка — что увидим:

- свечение: `emissive` угольков под bloom.

### Готовый код и код игры

В нём: угольки `lib/ember.dart` (один батч на все, свечение emissive), HUD `lib/hud.dart`, хранитель подбирает угольки (`lib/keeper.dart`), тест.

#### Шаг 1. готовый код `lib/ember.dart`

<details><summary>lib/ember.dart · готовый код, 108 строк — Уголёк: слот в общем [InstancedMeshNode] и датчик в мире столкновений</summary>

Создайте файл `lib/ember.dart` и вставьте в него готовый код:

```dart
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

  /// Забирает [ember] с земли. Из обработчика столкновения: тело уходит из
  /// мира после рассылки контактов.
  void take(Ember ember) {
    embers.remove(ember);
    game.collisionWorld.removeLater(ember.body);
    ember.removeFromParent();
  }
}
```

</details>

#### Шаг 2. готовый код `lib/hud.dart`

<details><summary>lib/hud.dart · готовый код, 41 строка — Надпись Flame: светлая, с тенью, чтобы читалась и на небе, и на траве</summary>

Создайте файл `lib/hud.dart` и вставьте в него готовый код:

```dart
import 'package:flame/components.dart';
import 'package:flutter/painting.dart' show Shadow, TextStyle;
import 'package:flutter/widgets.dart' show Color, FontWeight;

import 'game.dart';
import 'keeper.dart';

/// Надпись Flame: светлая, с тенью, чтобы читалась и на небе, и на траве.
TextPaint _paint(double size) => TextPaint(
  style: TextStyle(
    color: const Color(0xFFFFF3D6),
    fontSize: size,
    fontWeight: FontWeight.w700,
    shadows: const <Shadow>[Shadow(blurRadius: 6.0, color: Color(0xDD000000))],
  ),
);

/// Счётчики поверх 3D: их рисует Flame, в своём слое. На узком экране —
/// телефон в портрете — в столбик и мельче, иначе строка не влезает.
final class Hud extends TextComponent with HasGameReference<EmberKeeperGame> {
  Hud() : super(position: Vector2(16.0, 14.0), textRenderer: _wide);

  static final TextPaint _wide = _paint(22.0);
  static final TextPaint _small = _paint(18.0);

  @override
  void update(double dt) {
    super.update(dt);
    final left = (EmberKeeperGame.nightLength - game.elapsed).clamp(
      0.0,
      EmberKeeperGame.nightLength,
    );
    final narrow = game.size.x < 600.0;
    textRenderer = narrow ? _small : _wide;
    text = <String>[
      'Угольки ${game.keeper.carried}/${Keeper.hands}',
      'Жаровни ${game.litBraziers}/${EmberKeeperGame.braziers}',
      'До ночи ${left.ceil()} с',
    ].join(narrow ? '\n' : '    ');
  }
}
```

</details>

#### Шаг 3. готовый код `test/ember_test.dart`

<details><summary>test/ember_test.dart · готовый код, 80 строк — test/ember_test.dart</summary>

Создайте файл `test/ember_test.dart` и вставьте в него готовый код:

```dart
import 'package:ember_keeper/ember.dart';
import 'package:ember_keeper/game.dart';
import 'package:flutter3d/flutter3d.dart';
import 'package:flutter3d_cpu/testing.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  test('one seed lays the embers in the same places', () async {
    Future<List<Vector2>> laid() async {
      final game = await openGame(seed: 7);
      runSteps(game, 600);
      return <Vector2>[for (final e in game.embers.embers) e.position.clone()];
    }

    final first = await laid();
    final second = await laid();
    expect(first, isNotEmpty);
    expect(first.length, lessThanOrEqualTo(EmberField.most));
    expect(second, first);
  });

  test('a keeper carrying two picks up a third', () async {
    final game = await openGame();
    game.keeper.carried = 2;
    final ember = game.embers.spawn(game.keeper.position + Vector2(0.3, 0));
    runSteps(game, 3);
    expect(game.keeper.carried, 3);
    expect(game.embers.embers, isNot(contains(ember)));
    expect(ember.isMounted, isFalse);
  });

  test('a keeper with full hands leaves the ember on the ground', () async {
    final game = await openGame();
    game.keeper.carried = 3;
    final ember = game.embers.spawn(game.keeper.position + Vector2(0.3, 0));
    runSteps(game, 3);
    expect(game.keeper.carried, 3);
    expect(game.embers.embers, contains(ember));
    expect(ember.isMounted, isTrue);
  });

  test('a hundred embers add at most two draw calls', () async {
    final kit = cpuTestDevice(width: 96, height: 72);
    final game = await initializeGame(EmberKeeperGame.new);
    game.open3d(kit.device);
    await game.ready();
    game.onGameResize(Vector2(96, 72));
    final renderer = Renderer.create(
      device: kit.device,
      fallbackAlbedo: kit.albedo,
      fallbackNormal: kit.normal,
    );
    game.attachRenderer(renderer);
    int draws() => renderer
        .render(
          width: 96,
          height: 72,
          scene: game.scene,
          views: <CameraView>[CameraView(camera: game.camera3d)],
          settings: const RenderSettings(),
        )
        .drawCalls;

    game.update(1 / 60);
    for (final e in List<Ember>.of(game.embers.embers)) {
      game.embers.take(e);
    }
    game.update(0);
    final empty = draws();
    for (var i = 0; i < 100; i++) {
      game.embers.spawn(Vector2((i % 10 - 4.5) * 1.2, (i ~/ 10 - 4.5) * 1.2));
    }
    game.update(0);
    expect(game.embers.embers, hasLength(100));
    expect(draws(), lessThanOrEqualTo(empty + 2));
  });
}
```

</details>

#### Шаг 4. готовые правки `lib/keeper.dart`

<details><summary>lib/keeper.dart · 4 правки, 38 строк</summary>

В `lib/keeper.dart` найдите строку `import 'package:flame/components.dart';` и вставьте перед ней строки «+»:

```diff
 
+import 'package:flame/collisions.dart' show CollisionCallbacks;
 import 'package:flame/components.dart';
```

Новый вариант:

```dart

import 'package:flame/collisions.dart' show CollisionCallbacks;
import 'package:flame/components.dart';
```

В `lib/keeper.dart` найдите строку `import 'package:flutter3d/flutter3d.dart';` и вставьте после неё строки «+»:

```diff
 import 'package:flutter3d/flutter3d.dart';
+import 'package:flutter3d_game/flutter3d_game.dart'
+    show Collider, ColliderKind, CollisionSphere;
+
+import 'ember.dart';
 
```

Новый вариант:

```dart
import 'package:flutter3d/flutter3d.dart';
import 'package:flutter3d_game/flutter3d_game.dart'
    show Collider, ColliderKind, CollisionSphere;

import 'ember.dart';

```

В `lib/keeper.dart` найдите строку `with FixedStepUpdate, HasGameReference<EmberKeeperGame>, StepFollower {` и замените строки «-» строками «+»:

```diff
 final class Keeper extends Object3dComponent
-    with FixedStepUpdate, HasGameReference<EmberKeeperGame>, StepFollower {
+    with
+        FixedStepUpdate,
+        HasGameReference<EmberKeeperGame>,
+        CollisionCallbacks,
+        StepFollower {
   Keeper({required this.device, required super.scene})
```

Новый вариант:

```dart
final class Keeper extends Object3dComponent
    with
        FixedStepUpdate,
        HasGameReference<EmberKeeperGame>,
        CollisionCallbacks,
        StepFollower {
  Keeper({required this.device, required super.scene})
```

В `lib/keeper.dart` найдите строку `/// Куда хранитель смотрит, в радианах вокруг вертикали.` и вставьте перед ней строки «+»:

```diff
 
+  /// Сколько угольков хранитель несёт сразу.
+  static const int hands = 3;
+
+  /// Сколько несёт сейчас.
+  int carried = 0;
+
+  /// Датчик в мире столкновений моста, идёт за хранителем каждый шаг.
+  final Collider sensor = Collider(
+    shape: CollisionSphere(0.6),
+    position: Vector3(0.0, 0.5, 0.0),
+    kind: ColliderKind.trigger,
+  );
+
+  /// Ставит [sensor] туда, где хранитель: между шагом и рассылкой контактов.
+  void placeSensor() => sensor
+    ..moveTo(plane.to3d(position, at: 0.5))
+    ..refreshBounds();
+
+  /// Контакт из мира движка, пришедший как столкновение Flame.
+  @override
+  void onCollisionStart(Set<Vector2> points, PositionComponent other) {
+    super.onCollisionStart(points, other);
+    if (other is Ember && carried < hands) {
+      carried++;
+      game.embers.take(other);
+    }
+  }
+
   /// Куда хранитель смотрит, в радианах вокруг вертикали.
```

Новый вариант:

```dart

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
    }
  }

  /// Куда хранитель смотрит, в радианах вокруг вертикали.
```

</details>

Игра раскладывает угольки, считает их и рисует HUD Flame.

#### Шаг 5. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `CatchUp,` и вставьте после неё строки «+»:

```diff
         CatchUp,
+        CollisionWorld,
+        Dynamics,
         EngineLoop,
```

Новый вариант:

```dart
        CatchUp,
        CollisionWorld,
        Dynamics,
        EngineLoop,
```

#### Шаг 6. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `import 'island.dart';` и вставьте перед ней строки «+»:

```diff
 
+import 'ember.dart';
+import 'hud.dart';
 import 'island.dart';
```

Новый вариант:

```dart

import 'ember.dart';
import 'hud.dart';
import 'island.dart';
```

#### Шаг 7. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `/// Что читает каждый шаг: клавиши и джойстик пишут сюда.` и вставьте перед ней строки «+»:

```diff
 
+  /// Секунд игры до ночи.
+  static const double nightLength = 90.0;
+
+  /// Сколько жаровен на острове.
+  static const int braziers = 5;
+
+  /// Секунды игры, прошедшие с начала партии: счёт шагов, не часы.
+  double elapsed = 0.0;
+
+  /// Сколько жаровен горит.
+  int get litBraziers => 0;
+
+  /// Общий мир столкновений моста: датчики хранителя и угольков.
+  final CollisionWorld collisionWorld = CollisionWorld();
+
+  /// Какой компонент Flame стоит за каким телом.
+  final ColliderRegistry colliders = ColliderRegistry();
+
+  late final EmberField embers;
+
   /// Что читает каждый шаг: клавиши и джойстик пишут сюда.
```

Новый вариант:

```dart

  /// Секунд игры до ночи.
  static const double nightLength = 90.0;

  /// Сколько жаровен на острове.
  static const int braziers = 5;

  /// Секунды игры, прошедшие с начала партии: счёт шагов, не часы.
  double elapsed = 0.0;

  /// Сколько жаровен горит.
  int get litBraziers => 0;

  /// Общий мир столкновений моста: датчики хранителя и угольков.
  final CollisionWorld collisionWorld = CollisionWorld();

  /// Какой компонент Flame стоит за каким телом.
  final ColliderRegistry colliders = ColliderRegistry();

  late final EmberField embers;

  /// Что читает каждый шаг: клавиши и джойстик пишут сюда.
```

#### Шаг 8. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `keeper = Keeper(device: device, scene: scene);` и вставьте после неё строки «+»:

```diff
     keeper = Keeper(device: device, scene: scene);
+    embers = EmberField(device);
+    scene.add(embers.batch);
+    // Тела стоят в мире моста; контакты приходят в onCollisionStart.
+    colliders
+      ..add(keeper.sensor, keeper)
+      ..bridge(collider: collisionWorld.add(keeper.sensor), component: keeper);
+    add(
+      PhysicsStepComponent(
+        dynamics: Dynamics(world: collisionWorld),
+        world: collisionWorld,
+        afterStep: keeper.placeSensor,
+      ),
+    );
+    camera.viewport.add(Hud());
     // Камера едет за хранителем, каким его видно между шагами, — без рывков.
```

Новый вариант:

```dart
    keeper = Keeper(device: device, scene: scene);
    embers = EmberField(device);
    scene.add(embers.batch);
    // Тела стоят в мире моста; контакты приходят в onCollisionStart.
    colliders
      ..add(keeper.sensor, keeper)
      ..bridge(collider: collisionWorld.add(keeper.sensor), component: keeper);
    add(
      PhysicsStepComponent(
        dynamics: Dynamics(world: collisionWorld),
        world: collisionWorld,
        afterStep: keeper.placeSensor,
      ),
    );
    camera.viewport.add(Hud());
    // Камера едет за хранителем, каким его видно между шагами, — без рывков.
```

#### Шаг 9. замена в `lib/game.dart`

В `lib/game.dart` найдите строку `addAll(<Component>[keeper, FlameChaseCameraComponent(chase)]);` и замените строки «-» строками «+»:

```diff
     )..update(0.0);
-    addAll(<Component>[keeper, FlameChaseCameraComponent(chase)]);
+    addAll(<Component>[keeper, embers, FlameChaseCameraComponent(chase)]);
   }
```

Новый вариант:

```dart
    )..update(0.0);
    addAll(<Component>[keeper, embers, FlameChaseCameraComponent(chase)]);
  }
```

#### Шаг 10. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `/// Ставит джойстик Flame в левый нижний угол: на телефоне клавиш нет.` и вставьте перед ней строки «+»:

```diff
 
+  @override
+  void fixedUpdate(double step) {
+    elapsed += step;
+  }
+
   /// Ставит джойстик Flame в левый нижний угол: на телефоне клавиш нет.
```

Новый вариант:

```dart

  @override
  void fixedUpdate(double step) {
    elapsed += step;
  }

  /// Ставит джойстик Flame в левый нижний угол: на телефоне клавиш нет.
```

Запуск:

```sh
flutter run -d macos
```

Проверить глазами: угольки светятся оранжевым; хранитель наступает на уголёк — тот исчезает, счётчик растёт до трёх; в узком окне счётчики встают в столбик.
