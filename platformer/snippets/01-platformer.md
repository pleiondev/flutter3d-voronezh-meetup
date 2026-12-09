<a id="step-01"></a>

## 01 · жанр платформера

Что появится: бегун-лягушка, модели реквизита, камера от третьего лица без рывков у стен, монеты, HUD.

Ветка `platformer/step-01-platformer` — это `platformer/step-00-flutter-app` плюс правки ниже. Догнать готовое: `tool/goto.sh 01`.

Код вехи: <https://github.com/pleiondev/flutter3d-voronezh-meetup/tree/platformer/step-01-platformer/platformer>

Сравнить с прошлой вехой: <https://github.com/pleiondev/flutter3d-voronezh-meetup/compare/platformer/step-00-flutter-app...platformer/step-01-platformer>

![01 · жанр платформера](docs/steps/01-platformer.png)

Счётчик из `flutter create` превращается в игру: движок flutter3d с pub.dev, готовый жанр `flutter3d_game_platformer` (бегун, прыжки, монеты, чекпойнты, выход), лягушка вместо коробки, реквизит моделями и камера, которая у стен приближается быстро, а отходит плавно.

Ассеты: одна команда. Готовый код: 5 файлов (вставить). Вживую: 4 вставки, 379 строк.

### Движок в pubspec

Пакеты flutter3d с pub.dev (и `flutter3d_build` — инструмент сборки движка — в `dev_dependencies`), ограничение `^1.0.0-rc.4` явно (иначе pub возьмёт 0.8.x; `flutter3d_game_ui` пока `^1.0.0-rc.3`); на macOS — Impeller и Flutter GPU.

#### Шаг 1. вставка в `pubspec.yaml`

В `pubspec.yaml` найдите строку `cupertino_icons: ^1.0.8` и вставьте после неё строки «+»:

```diff
   cupertino_icons: ^1.0.8
 
+  flutter3d: ^1.0.0-rc.4
+  flutter3d_game: ^1.0.0-rc.4
+  flutter3d_sim: ^1.0.0-rc.4
+
+  # What the genre is written against: a plugin with a manifest,
+  # installed into the view's loop.
+  flutter3d_plugin_api: ^1.0.0-rc.4
+
+  # The widgets over the game: the settings and rebinding screens, touch
+  # controls, the HUD, and the words they say in the player's language.
+  flutter3d_game_ui: ^1.0.0-rc.3
+
+  # The assembly layer under `Flutter3dView`: the backend chooser with its
+  # software fallback, the save file, the gamepad and the pointer capture.
+  flutter3d_app: ^1.0.0-rc.4
+
+  # Sound, placed where the view's camera is.
+  flutter3d_audio: ^1.0.0-rc.4
+
+  # The genre: a runner, its jumps, coins, hazards, checkpoints and exits.
+  flutter3d_game_platformer: ^1.0.0-rc.4
+
+  vector_math: ^2.2.0
+
 dev_dependencies:
   flutter_test:
     sdk: flutter
+
+  # The engine's build tool: `dart run flutter3d_build:init` writes
+  # hook/build.dart, and the build then writes lib/plugins.g.dart.
+  flutter3d_build: ^1.0.0-rc.4
 
```

Новый вариант:

```yaml
  cupertino_icons: ^1.0.8

  flutter3d: ^1.0.0-rc.4
  flutter3d_game: ^1.0.0-rc.4
  flutter3d_sim: ^1.0.0-rc.4

  # What the genre is written against: a plugin with a manifest,
  # installed into the view's loop.
  flutter3d_plugin_api: ^1.0.0-rc.4

  # The widgets over the game: the settings and rebinding screens, touch
  # controls, the HUD, and the words they say in the player's language.
  flutter3d_game_ui: ^1.0.0-rc.3

  # The assembly layer under `Flutter3dView`: the backend chooser with its
  # software fallback, the save file, the gamepad and the pointer capture.
  flutter3d_app: ^1.0.0-rc.4

  # Sound, placed where the view's camera is.
  flutter3d_audio: ^1.0.0-rc.4

  # The genre: a runner, its jumps, coins, hazards, checkpoints and exits.
  flutter3d_game_platformer: ^1.0.0-rc.4

  vector_math: ^2.2.0

dev_dependencies:
  flutter_test:
    sdk: flutter

  # The engine's build tool: `dart run flutter3d_build:init` writes
  # hook/build.dart, and the build then writes lib/plugins.g.dart.
  flutter3d_build: ^1.0.0-rc.4

```

#### Шаг 2. вставка в `pubspec.yaml`

В `pubspec.yaml` найдите строку `uses-material-design: true` и вставьте после неё строки «+»:

```diff
   uses-material-design: true
 
+  assets:
+    - assets/levels/
+    - assets/models/
+
   # To add assets to your application, add an assets section, like this:
   # assets:
```

Новый вариант:

```yaml
  uses-material-design: true

  assets:
    - assets/levels/
    - assets/models/

  # To add assets to your application, add an assets section, like this:
  # assets:
```

#### Шаг 3. Команда: пакеты движка

Выполните в корне проекта:

```sh
flutter pub get
```

#### Шаг 4. Команда: сборочный хук движка

Выполните в корне проекта:

```sh
dart run flutter3d_build:init
```

Она пишет `hook/build.dart` и строки `flutter3d_generated/` в `assets:` у `pubspec.yaml`: при каждой сборке хук складывает туда готовые шейдеры движка, и страница берёт их, а не просит файлы, которых нет (404 в консоли).

#### Шаг 5. вставка в `macos/Runner/Info.plist`

В `macos/Runner/Info.plist` найдите строку `<dict>` и вставьте после неё строки «+»:

```diff
 <plist version="1.0">
 <dict>
+	<key>FLTEnableFlutterGPU</key>
+	<true/>
+	<key>FLTEnableImpeller</key>
+	<true/>
 	<key>CFBundleDevelopmentRegion</key>
 	<string>$(DEVELOPMENT_LANGUAGE)</string>
```

Новый вариант:

```xml
<plist version="1.0">
<dict>
	<key>FLTEnableFlutterGPU</key>
	<true/>
	<key>FLTEnableImpeller</key>
	<true/>
	<key>CFBundleDevelopmentRegion</key>
	<string>$(DEVELOPMENT_LANGUAGE)</string>
```

### Ассеты: модели и комната

#### Шаг 6. ассеты из ветки вехи (6 файлов)

Выполните в корне проекта:

```sh
git checkout platformer/step-01-platformer -- \
  assets/models \
  assets/levels/first.json
```

### Готовый код: внешний вид, лягушка, камера

Дальше `lib/main.dart` на жанре платформера заменяет счётчик.

#### Шаг 7. готовый код `lib/looks.dart`

Создайте файл `lib/looks.dart` и вставьте в него готовый код:

<details><summary>lib/looks.dart · готовый код, 200 строк — внешний вид монет, флажков и ламп</summary>

```dart
import 'package:flutter3d_game/flutter3d_game.dart';
import 'package:flutter3d_game_platformer/flutter3d_game_platformer.dart';

/// What this game's furniture looks like.
///
/// The bridge places every fixture, keeps its node on its collider and drives
/// the lights; what a coin looks like, whether it spins and whether a collected
/// one is still there are decided here, because they are decisions about a
/// platformer rather than about drawing.
final class PlatformerLooks with FixtureAppearance {
  /// The game's fixture looks, reading the guards' state from [published]
  /// when it is given.
  const PlatformerLooks({this.published});

  /// What the simulation last published — `() => loop.published` — which a
  /// guard's fixture reads whether the guard still lives from, rather than
  /// asking the actor: the view's side of the boundary. Null asks the actor,
  /// as a test with no loop does.
  final PublishedState Function()? published;

  /// A lamp: a glowing globe on a post, with a flame the game feeds.
  ///
  /// It used to return null for everything, on the grounds that a level lit by
  /// its own lights needs no fixtures — true, and it left `LightFixture`,
  /// `FlameFlicker` and the whole particle path unused. A maze with five
  /// hundred metres of corridor in it is exactly where a light you can see the
  /// source of earns its place.
  @override
  TorchFire? buildLightFixture(LightFixtureBuild build) {
    final size = build.fixture.size;
    build.holder
      ..add(
        MeshNode(
          build.meshes.shape(
            'globe${size.x}',
            () => SphereShape(radius: size.x * 0.5),
          ),
          build.glow,
          name: 'globe',
        ),
      )
      ..add(
        MeshNode(
          build.meshes.box(Vector3(size.x * 0.28, size.y, size.z * 0.28)),
          LevelLoader.materialFrom(
            LevelMaterial(
              baseColor: LinearColor.fromSrgb(0.22, 0.20, 0.18),
              roughness: 0.6,
              metallic: 0.7,
            ),
            const <String, TextureHandle?>{},
            name: 'lamp post',
          ),
          name: 'post',
        )..setPosition(0.0, -size.y * 0.5, 0.0),
      );
    // Just clear of the globe, so the flame is not inside its own glass.
    return TorchFire(build.holder, rise: size.y * 0.25);
  }

  @override
  LevelMaterial fallbackFor(Fixture fixture) {
    final mechanism = fixture.mechanism;
    if (mechanism is Collectible) {
      return LevelMaterial(
        baseColor: LinearColor.fromSrgb(0.98, 0.80, 0.22),
        roughness: 0.25,
        metallic: 0.8,
        emissiveStrength: 0.35,
      );
    }
    if (mechanism is Hazard) {
      // Red, and lit from inside: a hazard the player cannot see coming is a
      // hazard that reads as the game cheating.
      return LevelMaterial(
        baseColor: LinearColor.fromSrgb(0.75, 0.13, 0.10),
        roughness: 0.6,
        emissiveStrength: 0.5,
      );
    }
    if (mechanism is Checkpoint) {
      return LevelMaterial(
        baseColor: mechanism.isReached
            ? LinearColor.fromSrgb(0.35, 0.85, 0.45)
            : LinearColor.fromSrgb(0.35, 0.45, 0.85),
        roughness: 0.4,
        emissiveStrength: 0.3,
      );
    }
    if (mechanism is Exit) {
      return LevelMaterial(
        baseColor: LinearColor.fromSrgb(0.95, 0.95, 0.85),
        roughness: 0.3,
        emissiveStrength: 0.7,
      );
    }
    return LevelMaterial(baseColor: LinearColor.fromSrgb(0.55, 0.52, 0.48));
  }

  /// How long a collected coin takes to shrink away.
  ///
  /// Three hundred milliseconds. A second read as the coin dawdling: by the
  /// time it had gone the player was two coins further on, and a trail of
  /// half-sized coins behind them looked like the pickup had not registered.
  static const double _vanish = 0.3;

  /// A collected coin is gone **once it has finished shrinking**, not the
  /// instant it was taken — see [scaleOf].
  ///
  /// The `isTaken` half is not redundant, whatever it looks like: a coin that
  /// has never been picked up has `sinceTaken` of infinity, which is how it
  /// says *never*. Testing the clock alone made every uncollected coin in the
  /// level spent on the first frame, and a level with two hundred coins in it
  /// drew none of them.
  @override
  bool isSpent(Fixture fixture) {
    // A dead guard leaves the screen. `ActorSystem` turns a corpse's collider
    // into a trigger so it stops being an obstacle, and nothing was watching
    // that from the drawing side — so an enemy killed by a stomp stayed
    // standing there, and the player kept trying to jump on it.
    final who = fixture.collider?.userData;
    if (who is Actor) {
      final read = published;
      if (read == null) return !who.isAlive;
      // A guard with no row this step — between levels — stays drawn.
      return !(PublishedActor.read(read(), who.entity)?.isAlive ?? true);
    }

    final mechanism = fixture.mechanism;

    // **Geometry that has given way stops being drawn.** Five crumbling
    // shelves and three breakable caps in the big level kept their meshes after
    // their colliders left, so a player falls through a shelf that still looks
    // solid — the same shape of defect as the guard who stayed standing, and
    // the third time this question has been answered one type at a time.
    //
    // `isSpent` is the right question for both even though a crumbling shelf
    // comes *back*: the bridge answers it every frame and only sets `visible`,
    // so a shelf that returns is drawn again on the frame it returns.
    if (mechanism is Crumbling) return mechanism.hasFallen;
    if (mechanism is Breakable) return mechanism.isBroken;

    return mechanism is Collectible &&
        mechanism.isTaken &&
        mechanism.sinceTaken >= _vanish;
  }

  /// A taken coin shrinks to nothing over [_vanish] and then leaves.
  ///
  /// Eased rather than linear: a coin that shrinks at a constant rate looks
  /// like it is being deleted, and one that starts slowly and finishes fast
  /// looks like it went somewhere.
  @override
  double scaleOf(Fixture fixture) {
    final mechanism = fixture.mechanism;
    if (mechanism is! Collectible || !mechanism.isTaken) return 1.0;
    final t = (mechanism.sinceTaken / _vanish).clamp(0.0, 1.0);
    return (1.0 - t) * (1.0 - t);
  }

  /// Coins turn. Nothing else does.
  @override
  bool spins(Fixture fixture) => fixture.mechanism is Collectible;

  /// A checkpoint is blue until it is yours, and green after.
  ///
  /// Asked every frame rather than once at spawn, because the whole job of the
  /// thing is to answer a question that changes. Built once, it stayed blue for
  /// ever and a player reasonably asked what the purple post was for.
  @override
  void refresh(FixtureRefreshContext context) {
    final fixture = context.fixture;
    final material = context.material;
    final mechanism = fixture.mechanism;
    if (mechanism is! Checkpoint) return;
    final reached = mechanism.isReached;
    material.baseColor = LinearColor.fromSrgb(
      reached ? 0.30 : 0.45,
      reached ? 0.85 : 0.35,
      reached ? 0.45 : 0.95,
      1.0,
    );
    // Brighter once it is yours, so it reads across a room and not only up
    // close, where a colour change is easy to miss mid-jump.
    //
    // **The strength, not the factor**, since a level material's `emissive`
    // began arriving as a strength over the base colour rather than being
    // dropped on the floor. Setting the factor here and leaving the 0.3 that
    // `fallbackFor` asks for standing multiplies the two, and the post got
    // dimmer the brighter it was told to be. The factor follows the colour
    // that was just written, so a green checkpoint glows green.
    material.emissive = LinearColor(
      material.baseColor.toSrgb().r,
      material.baseColor.toSrgb().g,
      material.baseColor.toSrgb().b,
    );
    material.emissiveStrength =
        (reached ? 0.85 : 0.30) * RenderMaterial.defaultEmissiveStrength;
  }
}
```

</details>

#### Шаг 8. готовый код `lib/props.dart`

Создайте файл `lib/props.dart` и вставьте в него готовый код:

<details><summary>lib/props.dart · готовый код, 44 строки — модели реквизита вместо коробок</summary>

```dart
/// The level's furniture as models: what each kind of fixture is drawn as,
/// written into the level as it is read, so every level of the game gets
/// coins, flags, springs and a gate without its file saying so.
///
/// The models are this project's own (tool/make_props.py, CC0).
library;

import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter3d_game/flutter3d_game.dart';

/// What each fixture type is drawn as.
const Map<String, String> propModels = <String, String>{
  'collectible': 'assets/models/coin.glb',
  'checkpoint': 'assets/models/flag.glb',
  'spring': 'assets/models/spring.glb',
  'exit': 'assets/models/gate.glb',
};

/// [json], a level, with [propModels] for the fixtures that name no model.
Map<String, Object?> withProps(Map<String, Object?> json) => <String, Object?>{
  ...json,
  'entities': <Object?>[
    for (final entity in json['entities'] as List<Object?>? ?? const <Object?>[])
      switch (entity) {
        {'type': final String type} && final Map<String, Object?> row
            when propModels.containsKey(type) =>
          <String, Object?>{
            ...row,
            'props': <String, Object?>{
              'model': propModels[type],
              ...?row['props'] as Map<String, Object?>?,
            },
          },
        _ => entity,
      },
  ],
};

/// Reads the level at [asset] with its furniture dressed as models.
Future<Level> loadDressedLevel(String asset) async => Level.fromJson(
  withProps(jsonDecode(await rootBundle.loadString(asset)) as Map<String, Object?>),
);
```

</details>

#### Шаг 9. готовый код `lib/frog.dart`

Создайте файл `lib/frog.dart` и вставьте в него готовый код:

<details><summary>lib/frog.dart · готовый код, 101 строка — лягушка: модель и клипы по состоянию бегуна</summary>

```dart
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
```

</details>

#### Шаг 10. готовый код `lib/camera.dart`

Создайте файл `lib/camera.dart` и вставьте в него готовый код:

<details><summary>lib/camera.dart · готовый код, 113 строк — камера у стен: приближается быстро, отходит плавно</summary>

```dart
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
```

</details>

#### Шаг 11. Команда: тест счётчика больше не нужен

Выполните в корне проекта:

```sh
rm test/widget_test.dart
```

### Код игры: `lib/main.dart`

Сцена, жанр платформера, загрузка уровня, бегун-лягушка, камера и HUD: `openLevel` строит уровень с правилами жанра, в цикле — системы прицела, камеры, сцены и HUD.

#### Шаг 12. файл заново `lib/main.dart`

Сотрите всё в `lib/main.dart` и вставьте:

```dart
/// Parkour: the counter app, turned into a platformer.
///
/// One [Flutter3dView] with the platformer genre in its loop, a follow camera,
/// a box for the runner and the level's fixtures drawn.
library;

import 'package:flutter/material.dart';
import 'package:flutter3d_game/flutter3d_game.dart';
import 'package:flutter3d_game_platformer/flutter3d_game_platformer.dart';
import 'package:flutter3d_game_ui/theme.dart';
import 'package:flutter3d_sim/flutter3d_sim.dart';

import 'camera.dart';
import 'frog.dart';
import 'looks.dart';
import 'props.dart';

/// The level this project opens with.
const String levelAsset = String.fromEnvironment(
  'level',
  defaultValue: 'assets/levels/first.json',
);

void main() => runApp(const PlatformerApp());

/// The application: [GameScreen] in a [MaterialApp].
class PlatformerApp extends StatelessWidget {
  /// The application; it opens [levelAsset].
  const PlatformerApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Паркур',
    debugShowCheckedModeBanner: false,
    localizationsDelegates: const <LocalizationsDelegate<Object>>[
      Flutter3dGameLocalizations.delegate,
      DefaultMaterialLocalizations.delegate,
      DefaultWidgetsLocalizations.delegate,
    ],
    home: const GameScreen(),
  );
}

/// A level that is up: what was loaded, the run through it and its fixtures.
final class StagedLevel {
  /// A level up as [loaded], run as [run], its fixtures drawn by [fixtures].
  const StagedLevel(this.loaded, this.run, this.fixtures);

  /// The level as the loader built it.
  final LoadedLevel loaded;

  /// The runner, the simulation and what the level spawned.
  final PlatformerStaged run;

  /// Coins, checkpoints, hazards and lamps, as nodes in the scene.
  final FixtureVisuals fixtures;
}

/// Reads [asset] and stages a platformer run in it on [device].
Future<RunStatus<StagedLevel>> openLevel(
  GraphicsDevice device, {
  required InputState input,
  String asset = levelAsset,
}) async {
  try {
    final level = await loadDressedLevel(asset);
    final kinds = platformerRegistry();
    final loaded = await LevelLoader().build(
      level,
      device: device,
      registry: kinds,
      rules: platformerRules(),
    );
    final fixtures = FixtureVisuals(
      loaded.scene,
      loaded,
      appearance: const PlatformerLooks(),
      device: device,
    )..bindLights();
    final run = stagePlatformer(
      level,
      loaded.collision,
      input: input,
      registry: kinds,
      onFixture: fixtures.add,
    );
    return RunPlaying<StagedLevel>(asset, StagedLevel(loaded, run, fixtures));
  } on Object catch (error) {
    return RunFailed<StagedLevel>(asset, error);
  }
}

/// The game's one screen.
class GameScreen extends StatefulWidget {
  /// The screen; it loads [asset] itself.
  const GameScreen({super.key, this.asset = levelAsset});

  /// The level to play.
  final String asset;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  final InputState _input = InputState();

  late final DesktopInput _keys = DesktopInput(
    state: _input,
    actions: DesktopInput.defaultActionMap(),
  );

  final PlatformerPlugin _platformer = PlatformerPlugin();
  final CameraNode _eye = CameraNode(name: 'eye');

  final ValueNotifier<RunStatus<StagedLevel>> _status =
      ValueNotifier<RunStatus<StagedLevel>>(
        const RunLoading<StagedLevel>(asset: levelAsset),
      );

  /// What the HUD says: coins, the clock and how the run stands.
  final ValueNotifier<String> _hud = ValueNotifier<String>('');

  StagedLevel? _level;
  FollowCamera? _follow;
  SteadyReach? _steady;
  MeshNode? _runnerNode;
  final InterpolatedVector3 _drawnAt = InterpolatedVector3();
  final Vector3 _scratch = Vector3.zero();
  final Vector3 _aim = Vector3.zero();
  final Vector3 _lead = Vector3.zero();
  double? _ground;
  double? _aimY;
  double _aimRise = 0.0;
  final Vector2 _dragLook = Vector2.zero();
  double _elapsed = 0.0;
  Offset? _dragged;

  Future<void> _created(Flutter3dEngine engine) async {
    final status = await openLevel(
      engine.device,
      input: _input,
      asset: widget.asset,
    );
    if (!mounted) return;
    if (status case RunPlaying<StagedLevel>(:final level)) {
      final runner = level.run.runner;
      final node = MeshNode(
        SharedMeshes(engine.device).box(runner.body.halfExtents * 2.0),
        RenderMaterial(
          name: 'runner',
          baseColor: const LinearColor(0.90, 0.42, 0.28),
          roughness: 0.5,
        ),
        name: 'runner',
      );
      level.loaded.scene.add(node);
      _runnerNode = node;
      dressAsFrog(engine, level.loaded.scene, node, runner).ignore();
      _drawnAt.jumpTo(runner.body.position);
      // The runner and the camera face the way the level's spawn does: up
      // the course, or at the tower rather than the corner behind it.
      final facing = level.loaded.level.entities
          .firstWhere((EntityDef it) => it.type == EntityTypes.playerSpawn)
          .yaw;
      runner.yaw = facing;
      _follow = FollowCamera(world: level.loaded.collision, yaw: facing);
      _steady = SteadyReach(level.loaded.collision);
      _level = level;

      engine.scene = level.loaded.scene;
      _platformer.simulation = level.run.sim;
      engine.loop
        ..onStepEnd((_) => _drawnAt.push(runner.body.position))
        // The camera owns "forward", and the simulation takes it as a number.
        ..addSystem(
          'parkour.aim',
          LoopPhase.input,
          (LoopContext _) => level.run.sim.cameraYaw = _follow!.yaw,
        )
        ..addSystem('parkour.camera', LoopPhase.camera, _frameCamera)
        ..addSystem('parkour.scene', LoopPhase.render, _frameScene)
        ..addSystem('parkour.hud', LoopPhase.ui, _frameHud);
    }
    _status.value = status;
  }

  void _frameCamera(LoopContext frame) {
    final level = _level;
    final camera = _follow;
    final node = _runnerNode;
    if (level == null || camera == null || node == null) return;
    final runner = level.run.runner;

    camera.look(_dragLook);
    _dragLook.setZero();
    _drawnAt.read(frame.alpha, _scratch);
    // The camera follows the ground the runner stands on, not every jump:
    // the height it aims at moves on landing, or when a fall or a spring
    // takes the runner well past it, and gets there eased. A long frame
    // eases no further than one of a thirtieth of a second would.
    final dt = frame.dt < 1.0 / 30.0 ? frame.dt : 1.0 / 30.0;
    final ground = _ground ??= _scratch.y;
    if (runner.isGrounded || (_scratch.y - ground).abs() > 1.5) {
      _ground = _scratch.y;
    }
    // A critically damped spring: the height arrives without overshoot and
    // starts moving without a jolt.
    final y = _aimY ?? _ground!;
    _aimRise += (36.0 * (_ground! - y) - 12.0 * _aimRise) * dt;
    _aimY = y + _aimRise * dt;
    _aim
      ..setFrom(_scratch)
      ..y = _aimY!;
    // Where the runner is heading, eased too: the lead swings, it does not jump.
    final v = runner.body.velocity;
    _lead
      ..x += (v.x - _lead.x) * easeFactor(4.0, dt)
      ..z += (v.z - _lead.z) * easeFactor(4.0, dt);
    camera.follow(_aim, dt, traveling: _lead);

    node
      ..setPosition(_scratch.x, _scratch.y, _scratch.z)
      ..setRotation(Quaternion.axisAngle(Vector3(0.0, 1.0, 0.0), runner.yaw));
    _eye
      ..setPositionFrom(_steady?.place(camera, dt) ?? camera.eye)
      ..lookAt(camera.target);
  }

  void _frameScene(LoopContext frame) {
    _elapsed += frame.dt;
    _level?.fixtures.sync(_elapsed);
  }

  void _frameHud(LoopContext _) {
    final run = _level?.run;
    if (run == null) return;
    final coins = run.runner.purse['coin'];
    final seconds = run.sim.elapsedSeconds.toStringAsFixed(1);
    final state = run.sim.state == RunState.finished ? ' · finished!' : '';
    _hud.value = 'coins $coins · $seconds s$state';
  }

  @override
  void dispose() {
    _keys.close().ignore();
    _level?.fixtures.dispose();
    _status.dispose();
    _hud.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF14161A),
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Listener(
            onPointerDown: (PointerDownEvent event) =>
                _dragged = event.localPosition,
            onPointerMove: (PointerMoveEvent event) {
              final from = _dragged;
              if (from == null) return;
              final by = event.localPosition - from;
              _dragged = event.localPosition;
              _dragLook.add(Vector2(by.dx, by.dy));
            },
            onPointerUp: (_) => _dragged = null,
            child: Flutter3dView(
              camera: _eye,
              loop: LoopSettings(input: _input),
              plugins: PluginSettings(
                plugins: <Flutter3dPlugin>[_platformer],
                registries: <PluginRegistry>[EntityKinds()],
              ),
              autofocus: true,
              onKeyEvent: _keys.handleKeyEvent,
              onCreated: (Flutter3dEngine engine) => _created(engine).ignore(),
              view: ViewSettings(
                placeholder: const Center(child: CircularProgressIndicator()),
                errorBuilder: (_, Flutter3dViewFailure failure) => DidNotStart(
                  // What to do, not the exception: a player cannot use it.
                  'Этот браузер не дал странице ни WebGPU, ни WebGL2, и 3D не '
                  'запускается. Откройте игру в свежем Chrome, Edge или '
                  'Safari; в Chrome страница chrome://gpu покажет, включено '
                  'ли аппаратное ускорение.',
                  background: const Color(0xFF14161A),
                  foreground: const Color(0xFFFF8A80),
                ),
              ),
            ),
          ),
          ValueListenableBuilder<RunStatus<StagedLevel>>(
            valueListenable: _status,
            builder: (BuildContext context, RunStatus<StagedLevel> status, _) =>
                switch (status) {
                  RunFailed(:final error) => DidNotStart(
                    error,
                    background: const Color(0xFF14161A),
                    foreground: const Color(0xFFFF8A80),
                  ),
                  RunPlaying() => Align(
                    alignment: Alignment.topCenter,
                    child: Padding(
                      // Under the engine's one-line banner, when WebGL2
                      // draws instead of WebGPU.
                      padding: const EdgeInsets.fromLTRB(12, 40, 12, 12),
                      child: ValueListenableBuilder<String>(
                        valueListenable: _hud,
                        builder: (_, String text, _) => DecoratedBox(
                          // A backing and a shadow: cream on the sky or a
                          // sunlit wall was not readable.
                          decoration: BoxDecoration(
                            color: const Color(0x80101216),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            child: Text(
                              text,
                              style: const TextStyle(
                                color: Color(0xFFF2E9D0),
                                fontSize: 20,
                                fontWeight: FontWeight.w600,
                                shadows: <Shadow>[
                                  Shadow(blurRadius: 6, color: Color(0xCC000000)),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  _ => const SizedBox.shrink(),
                },
          ),
        ],
      ),
    );
  }
}
```

### Готовые тесты

#### Шаг 13. готовый код `test/camera_test.dart`

Создайте файл `test/camera_test.dart` и вставьте в него готовый код:

<details><summary>test/camera_test.dart · готовый код, 91 строка — тест камеры у стены</summary>

```dart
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
```

</details>

Запуск:

```sh
mise exec flutter@3.50.2 -- flutter test test/camera_test.dart
mise exec flutter@3.50.2 -- flutter run -d macos
```

Проверить глазами: лягушка бегает по комнате, камера следует сзади; прижаться к стене и развернуться — камера подъезжает к лягушке без скачка и отъезжает обратно плавно, сверху «coins N · T s».
