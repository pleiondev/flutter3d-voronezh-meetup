# Паркур: шаги живого кодинга

Игра «Паркур» на flutter3d, написанная со сцены за восемь вех: лягушка бежит по трассе к выходу на время — одна или вместе с комнатой через relay. Каждая веха — ветка `platformer/step-NN-имя` (на каждой лежат все три игры репозитория, меняется только папка `platformer/`); первая, `platformer/step-00-flutter-app`, — это просто `flutter create`, а каждая следующая получается из предыдущей правками из этого README, сверху вниз.

Код: <https://github.com/pleiondev/flutter3d-voronezh-meetup/tree/main/platformer>

Разбор кода игры — почему он устроен так и что делает каждая часть, по вехам: [docs/WALKTHROUGH.md](docs/WALKTHROUGH.md).

Каждая веха — из трёх частей; шапка говорит, сколько чего:

- «Ассеты» — бинарные модели и записанные ленты: одна команда `git checkout platformer/step-NN-… -- …` из ветки вехи. Исходники так не берутся никогда.
- «Готовый код» — объёмное и не про движок (уровни, внешний вид, вспомогательный код, тесты): «Создайте файл `X` и вставьте в него готовый код» (или «Сотрите всё в `X` и вставьте готовый код»), сам код свёрнут под «готовый код, N строк» — раскрыть и скопировать целиком.
- «Вживую» — до ~60 строк, то, что показывает API движка, диффами. Перед каждым блоком написано, какой файл и куда: «В `X` найдите строку `…` и вставьте после неё / замените / удалите» с блоком `diff` (строки с пробелом — то, что уже есть в файле, вместе ровно один раз; «-» удалить, «+» вставить) и «Новым вариантом» того же места; «Выполните в корне проекта» — команды.

После каждого подшага (### …) проект собирается: `tool/check.sh` применяет README и после каждого подшага запускает `flutter analyze`, в конце вехи — тесты.

Команды README выполняются в папке `platformer/`. Догнать любую веху: `tool/goto.sh NN` (несохранённое уходит в ветку `live/platformer-<время>`; после `git clone` скрипт сам заводит местные ветки вех). Flutter здесь — `mise exec flutter@3.50.2 -- flutter` (в README просто `flutter`).

Проверка: `tool/check.sh` — анализ и тесты каждой ветки и главное: `dart tool/apply_steps.dart` применяет правки этого README к ветке шага N−1 так, как это сделал бы человек, и сравнивает дерево с веткой шага N — ни одного расхождения. Быстро, без анализа и тестов: `QUICK=1 tool/check.sh`. README собирается из `snippets/NN-имя.md`: `dart tool/readme.dart`. Расписание и запасные фразы — в `CHEATSHEET.md`.

## Оглавление

<!-- toc -->
- [00 · Flutter-приложение](#step-00) — стандартный счётчик Flutter
- [01 · жанр платформера](#step-01) — бегун-лягушка, модели реквизита, камера от третьего лица без рывков у стен, монеты, HUD
- [02 · трасса «Паркур»](#step-02) — яма, лава, пружина, камни, уступ под двойной прыжок, 16 монет; R — заново
- [03 · эффекты и свет](#step-03) — вспышки монет, ударная волна, пыль, тряска камеры; небо, туман, мягкие тени, AO, bloom; гало и блики линзы, контактные тени, сглаженные края
- [04 · вход и телефон](#step-04) — экран входа с именем, подсказка цели и управления, стик и кнопки на телефоне, карточка финиша
- [05 · мультиплеер: комната](#step-05) — другие игроки комнаты — лягушки своего цвета с именами, общий старт с отсчётом, таблица
- [06 · вода, огонь, свет](#step-06) — пруд с ящиками в яме (прозрачная бирюзовая вода, небо в ней по Френелю, рябь), костёр у чекпойнта, брызги; каустика на дне пруда, прожектор с тенью, свет костра, светящаяся панель
- [07 · проверки без GPU](#step-07) — тесты: прохождение трассы по ленте, кадр на CPU
<!-- /toc -->

<a id="step-00"></a>

## 00 · Flutter-приложение

Что появится: стандартный счётчик Flutter.

Ветка `platformer/step-00-flutter-app` — ровно то, что пишет `flutter create` (первый коммит ветки, который трогает папку `platformer/`), и второй коммит с этим README, `snippets/`, `tool/` и `docs/`. Догнать готовое: `tool/goto.sh 00`.

Код вехи: <https://github.com/pleiondev/flutter3d-voronezh-meetup/tree/platformer/step-00-flutter-app/platformer>

![00 · Flutter-приложение](docs/steps/00-flutter-app.png)

Создать проект с нуля — так сделана ветка:

```sh
mise exec flutter@3.50.2 -- flutter create --platforms=macos,web --org dev.pleion platformer
cd platformer
```

Запуск:

```sh
mise exec flutter@3.50.2 -- flutter test
mise exec flutter@3.50.2 -- flutter run -d macos   # или -d chrome
```

Проверить глазами: «You have pushed the button this many times», «+» прибавляет единицу.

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

<a id="step-02"></a>

## 02 · трасса «Паркур»

Что появится: яма, лава, пружина, камни, уступ под двойной прыжок, 16 монет; R — заново.

Ветка `platformer/step-02-parkour-level` — это `platformer/step-01-platformer` плюс правки ниже. Догнать готовое: `tool/goto.sh 02`.

Код вехи: <https://github.com/pleiondev/flutter3d-voronezh-meetup/tree/platformer/step-02-parkour-level/platformer>

Сравнить с прошлой вехой: <https://github.com/pleiondev/flutter3d-voronezh-meetup/compare/platformer/step-01-platformer...platformer/step-02-parkour-level>

![02 · трасса «Паркур»](docs/steps/02-parkour-level.png)

Трасса — ассет `assets/levels/parkour.json`; вживую — то, как игра её открывает и начинает заново.

Ассеты: одна команда. Готовый код: 1 файл (вставить). Вживую: 6 вставок, 41 строка.

### Ассеты: трасса

#### Шаг 1. ассеты из ветки вехи (1 файл)

Выполните в корне проекта:

```sh
git checkout platformer/step-02-parkour-level -- \
  assets/levels/parkour.json
```

### Трасса по умолчанию и R — заново

Новый ключ виджета — новое состояние: уровень, бегун и часы начинаются сначала.

#### Шаг 2. вставка в `lib/main.dart`

В `lib/main.dart` найдите строку `import 'package:flutter/material.dart';` и вставьте после неё строки «+»:

```diff
 
 import 'package:flutter/material.dart';
+import 'package:flutter/services.dart';
 import 'package:flutter3d_game/flutter3d_game.dart';
 import 'package:flutter3d_game_platformer/flutter3d_game_platformer.dart';
```

Новый вариант:

```dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter3d_game/flutter3d_game.dart';
import 'package:flutter3d_game_platformer/flutter3d_game_platformer.dart';
```

#### Шаг 3. замена в `lib/main.dart`

В `lib/main.dart` найдите строку `'level',` и ниже замените строки «-» строками «+»:

```diff
 const String levelAsset = String.fromEnvironment(
   'level',
-  defaultValue: 'assets/levels/first.json',
+  defaultValue: 'assets/levels/parkour.json',
 );
 
```

Новый вариант:

```dart
const String levelAsset = String.fromEnvironment(
  'level',
  defaultValue: 'assets/levels/parkour.json',
);

```

#### Шаг 4. замена в `lib/main.dart`

В `lib/main.dart` найдите строку `DefaultWidgetsLocalizations.delegate,` и ниже замените строки «-» строками «+»:

```diff
       DefaultWidgetsLocalizations.delegate,
     ],
-    home: const GameScreen(),
+    home: const RestartableGame(),
+  );
+}
+
+/// [GameScreen], started again from nothing whenever it asks: a new key is a
+/// new state, so the level, the runner, the coins and the clock are all new.
+class RestartableGame extends StatefulWidget {
+  /// The game playing [asset], restartable.
+  const RestartableGame({super.key, this.asset = levelAsset});
+
+  /// The level to play.
+  final String asset;
+
+  @override
+  State<RestartableGame> createState() => _RestartableGameState();
+}
+
+class _RestartableGameState extends State<RestartableGame> {
+  int _round = 0;
+
+  @override
+  Widget build(BuildContext context) => GameScreen(
+    key: ValueKey<int>(_round),
+    asset: widget.asset,
+    onRestart: () => setState(() => _round++),
   );
 }
```

Новый вариант:

```dart
      DefaultWidgetsLocalizations.delegate,
    ],
    home: const RestartableGame(),
  );
}

/// [GameScreen], started again from nothing whenever it asks: a new key is a
/// new state, so the level, the runner, the coins and the clock are all new.
class RestartableGame extends StatefulWidget {
  /// The game playing [asset], restartable.
  const RestartableGame({super.key, this.asset = levelAsset});

  /// The level to play.
  final String asset;

  @override
  State<RestartableGame> createState() => _RestartableGameState();
}

class _RestartableGameState extends State<RestartableGame> {
  int _round = 0;

  @override
  Widget build(BuildContext context) => GameScreen(
    key: ValueKey<int>(_round),
    asset: widget.asset,
    onRestart: () => setState(() => _round++),
  );
}
```

#### Шаг 5. замена в `lib/main.dart`

В `lib/main.dart` найдите строку `/// The screen; it loads [asset] itself.` и ниже замените строки «-» строками «+»:

```diff
 class GameScreen extends StatefulWidget {
   /// The screen; it loads [asset] itself.
-  const GameScreen({super.key, this.asset = levelAsset});
+  const GameScreen({super.key, this.asset = levelAsset, this.onRestart});
 
   /// The level to play.
   final String asset;
 
+  /// Called for R: the run starts again from the start.
+  final VoidCallback? onRestart;
+
   @override
   State<GameScreen> createState() => _GameScreenState();
```

Новый вариант:

```dart
class GameScreen extends StatefulWidget {
  /// The screen; it loads [asset] itself.
  const GameScreen({super.key, this.asset = levelAsset, this.onRestart});

  /// The level to play.
  final String asset;

  /// Called for R: the run starts again from the start.
  final VoidCallback? onRestart;

  @override
  State<GameScreen> createState() => _GameScreenState();
```

#### Шаг 6. вставка в `lib/main.dart`

В `lib/main.dart` найдите строку `void dispose() {` и вставьте перед ней строки «+»:

```diff
   }
 
+  /// R starts the run again; everything else is the keyboard's.
+  KeyEventResult _onKey(KeyEvent event) {
+    if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.keyR) {
+      widget.onRestart?.call();
+      return KeyEventResult.handled;
+    }
+    return _keys.handleKeyEvent(event);
+  }
+
   @override
   void dispose() {
```

Новый вариант:

```dart
  }

  /// R starts the run again; everything else is the keyboard's.
  KeyEventResult _onKey(KeyEvent event) {
    if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.keyR) {
      widget.onRestart?.call();
      return KeyEventResult.handled;
    }
    return _keys.handleKeyEvent(event);
  }

  @override
  void dispose() {
```

#### Шаг 7. замена в `lib/main.dart`

В `lib/main.dart` найдите строку `autofocus: true,` и ниже замените строки «-» строками «+»:

```diff
               ),
               autofocus: true,
-              onKeyEvent: _keys.handleKeyEvent,
+              onKeyEvent: _onKey,
               onCreated: (Flutter3dEngine engine) => _created(engine).ignore(),
               view: ViewSettings(
```

Новый вариант:

```dart
              ),
              autofocus: true,
              onKeyEvent: _onKey,
              onCreated: (Flutter3dEngine engine) => _created(engine).ignore(),
              view: ViewSettings(
```

### Готовые тесты

#### Шаг 8. готовый код `test/parkour_level_test.dart`

Создайте файл `test/parkour_level_test.dart` и вставьте в него готовый код:

<details><summary>test/parkour_level_test.dart · готовый код, 54 строки — тест трассы</summary>

```dart
/// The Parkour course, read the way the game reads it and held to what the
/// mode promises: one start, an exit, ten coins or more, two checkpoints, an
/// instant hazard, a spring and a ledge only a double jump reaches.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter3d_game_platformer/flutter3d_game_platformer.dart';
import 'package:flutter3d_sim/flutter3d_sim.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final level = Level.fromJson(
    jsonDecode(File('assets/levels/parkour.json').readAsStringSync())
        as Map<String, Object?>,
  );
  Iterable<EntityDef> of(String type) =>
      level.entities.where((EntityDef it) => it.type == type);

  test('the course loads with the genre rules and breaks none', () {
    final issues = LevelValidator(
      registry: platformerRegistry(),
      rules: platformerRules(),
    ).validate(level);
    expect(issues.where((LevelIssue it) => it.isError), isEmpty);
  });

  test('it has everything the mode asks of it', () {
    expect(of(EntityTypes.playerSpawn), hasLength(1));
    expect(of(EntityTypes.exit), isNotEmpty);
    expect(of(PlatformerEntities.collectible).length, greaterThanOrEqualTo(10));
    final checkpoints = of(PlatformerEntities.checkpoint).toList();
    expect(checkpoints.length, greaterThanOrEqualTo(2));
    expect(
      checkpoints.map((EntityDef it) => it.integer('order')),
      everyElement(isNotNull),
      reason: 'a checkpoint without an order does not validate',
    );
    expect(
      of(PlatformerEntities.hazard).where((EntityDef it) => it.flag('instant')),
      isNotEmpty,
    );
    expect(of(PlatformerEntities.spring), hasLength(1));
  });

  test('the last ledge is above one jump and under two', () {
    // A jump from flat ground tops out at 1.88 m, two at a little over 3.
    final exit = of(EntityTypes.exit).single;
    final ledgeTop = exit.position.y - 1.5;
    expect(ledgeTop, greaterThan(1.9));
    expect(ledgeTop, lessThan(3.0));
  });
}
```

</details>

Запуск:

```sh
mise exec flutter@3.50.2 -- flutter test test/parkour_level_test.dart
mise exec flutter@3.50.2 -- flutter run -d macos
```

Проверить глазами: бегаем по трассе, R начинает заново.

<a id="step-03"></a>

## 03 · эффекты и свет

Что появится: вспышки монет, ударная волна, пыль, тряска камеры; небо, туман, мягкие тени, AO, bloom; гало и блики линзы, контактные тени, сглаженные края.

Ветка `platformer/step-03-juice` — это `platformer/step-02-parkour-level` плюс правки ниже. Догнать готовое: `tool/goto.sh 03`.

Код вехи: <https://github.com/pleiondev/flutter3d-voronezh-meetup/tree/platformer/step-03-juice/platformer>

Сравнить с прошлой вехой: <https://github.com/pleiondev/flutter3d-voronezh-meetup/compare/platformer/step-02-parkour-level...platformer/step-03-juice>

![03 · эффекты и свет](docs/steps/03-juice.png)

Сначала «сочность»: события жанра (монета, приземление, лава) → частицы и движение камеры, таблицей. Потом свет: небо с солнцем, туман, мягкие тени (радиус солнца в радианах: 0.04), AO и bloom, а затем то, что видно с проектора лучше всего: гало и блики линзы, контактные тени и сглаженные края.

Ассеты: нет. Готовый код: 2 файла (вставить). Вживую: 9 вставок, 84 строки.

### Пакеты эффектов

#### Шаг 1. вставка в `pubspec.yaml`

В `pubspec.yaml` найдите строку `flutter3d_game_platformer: ^1.0.0-rc.4` и вставьте после неё строки «+»:

```diff
   flutter3d_game_platformer: ^1.0.0-rc.4
 
+  # Effects: particles, reactions to the genre's events, the shockwave.
+  flutter3d_particles: ^1.0.0-rc.4
+  flutter3d_game_kit: ^1.0.0-rc.4
+  flutter3d_post: ^1.0.0-rc.4
+
   vector_math: ^2.2.0
```

Новый вариант:

```yaml
  flutter3d_game_platformer: ^1.0.0-rc.4

  # Effects: particles, reactions to the genre's events, the shockwave.
  flutter3d_particles: ^1.0.0-rc.4
  flutter3d_game_kit: ^1.0.0-rc.4
  flutter3d_post: ^1.0.0-rc.4

  vector_math: ^2.2.0
```

#### Шаг 2. Команда: пакеты эффектов

Выполните в корне проекта:

```sh
flutter pub get
```

### Свет и кино-свет

Что увидим: небо с солнцем, туман, мягкие тени (радиус солнца 0.04 рад), AO, bloom; гало и блики линзы вокруг солнца, тонкая тень у лап, края без «лесенки» (FXAA). Объёмный туман с лучами и временное сглаживание (TAA) движок тоже умеет, но здесь они выключены: TAA ронял каждый четвёртый кадр на бегу, туман с лучами съедал треть кадра на Retina.

#### Шаг 3. новый файл `lib/scenery.dart`

Создайте файл `lib/scenery.dart` и вставьте в него:

```dart
/// How the run is lit and what surrounds it: a sky with a sun where the
/// level's sun is, fog that thickens with distance and thins with height,
/// soft shadows, ambient occlusion in the corners and bloom on what glows;
/// then light as a film has it: a halo and lens ghosts round the sun,
/// contact shadows and smoothed edges.
library;

import 'package:flutter3d_game/flutter3d_game.dart';

/// The picture settings of every level in this game.
final RenderSettings scenery = RenderSettings(
  sky: SkySettings(
    enabled: true,
    zenith: const LinearColor(0.12, 0.30, 0.70),
    horizon: const LinearColor(0.62, 0.74, 0.90),
    nadir: const LinearColor(0.30, 0.34, 0.40),
    directionToSun: Vector3(0.35, 0.85, -0.40)..normalize(),
    sunIntensity: 4.0,
    glowStrength: 0.45,
  ),
  fog: const FogSettings(
    color: LinearColor(0.60, 0.71, 0.86),
    density: 0.005,
    heightFalloff: 0.12,
    skyBlend: 0.4,
    sunInScatter: 0.15,
  ),
  // The sun's apparent radius is in radians: 0.04 is about eight suns wide,
  // a penumbra of 8 cm a metre off the ground. Far more (0.8 was here) hits
  // the shader's cap of 16 texels, which is 15 cm in the near cascade and
  // 38 cm in the next, and the shadow broke off in a straight line where
  // one cascade meets the other.
  shadows: const ShadowSettings(
    resolution: 2048,
    directionalLightRadius: 0.04,
  ),
  ambientOcclusion: const AmbientOcclusionSettings(
    enabled: true,
    radius: 0.6,
    strength: 0.5,
  ),
  // A thin dark line where the frog's feet touch the ground.
  contactShadows: const ContactShadowSettings(enabled: true),
  // Glow on what is brighter than white, and two faint lens ghosts when the
  // sun is in view: with six at full strength and the ring round it, every
  // bright edge threw a chain of rings across the screen.
  bloom: const BloomSettings(
    intensity: 0.08,
    threshold: 0.9,
    halation: 0.6,
    lensFlare: LensFlareSettings(
      enabled: true,
      intensity: 0.3,
      ghosts: 2,
      halo: 0.0,
    ),
  ),
  // Edges smoothed in the frame itself: no crawling stairs on the rails.
  // Not the temporal resolve: it cost a dropped frame in four while running,
  // and the volumetric fog with its rays a third of the frame on a Retina
  // screen, so neither is on here.
  antiAlias: const AntiAliasSettings(enabled: true),
);
```

### Готовый код: таблица эффектов

Частицы в проходе сцены, система эффектов в цикле, плагины реакций и `settings: scenery` во `ViewSettings`.

#### Шаг 4. готовый код `lib/juice.dart`

Создайте файл `lib/juice.dart` и вставьте в него готовый код:

<details><summary>lib/juice.dart · готовый код, 210 строк — таблица эффектов: событие жанра → частицы, волна, камера</summary>

```dart
/// What the run looks like when something happens in it: a burst of
/// particles where a coin was, dust under a landing, the camera kicked by a
/// spring and shaken by a death, and a ring across the picture for a coin.
///
/// Deciding is a table ([juiceTable]) a test can ask with no device; showing
/// is [Juice.perform], once a frame, from what the view's [ReactionsPlugin]
/// heard on the bus.
library;

import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter3d_game/flutter3d_game.dart'
    show Flutter3dEngine, Flutter3dPlugin, LinearColor;
import 'package:flutter3d_game_kit/reactions.dart';
import 'package:flutter3d_game_platformer/flutter3d_game_platformer.dart';
import 'package:flutter3d_particles/flutter3d_particles.dart';
import 'package:flutter3d_post/distortion.dart';
import 'package:vector_math/vector_math.dart';

/// The particle recipes this game throws. Colours are linear and go above one
/// on purpose: the bloom picks up what is brighter than white.
abstract final class Bursts {
  /// The puff a landing raises.
  static final ParticleEffect dust = ParticleEffect(
    count: 14,
    lifetime: const Range(0.25, 0.55),
    size: const Range(0.14, 0.34),
    color: LinearColor(0.72, 0.68, 0.60, 0.9),
    emitter: const SphereEmitter(
      radius: Range(0.15, 0.35),
      speed: Range(1.2, 2.6),
    ),
    affectors: <ParticleAffector>[
      const ParticleGravity(acceleration: -2.2),
      const ParticleDrag(3.4),
      const ParticleSizeOverLife(from: 0.7, to: 1.6),
      const ParticleFade(startsAt: 0.35),
    ],
  );

  /// The flash a coin leaves where it was.
  static final ParticleEffect coin = ParticleEffect(
    count: 18,
    lifetime: const Range(0.25, 0.5),
    size: const Range(0.08, 0.2),
    color: LinearColor(2.4, 1.8, 0.45, 1.0),
    emitter: const SphereEmitter(
      radius: Range(0.05, 0.15),
      speed: Range(1.6, 3.4),
    ),
    affectors: <ParticleAffector>[
      const ParticleGravity(acceleration: -3.5),
      const ParticleDrag(2.2),
      const ParticleFade(),
    ],
  );

  /// The puff a spring makes when it throws somebody.
  static final ParticleEffect spring = ParticleEffect(
    count: 24,
    lifetime: const Range(0.2, 0.45),
    size: const Range(0.12, 0.26),
    color: LinearColor(1.4, 1.1, 0.5, 1.0),
    emitter: const ConeEmitter(
      halfAngle: 26.0 * math.pi / 180.0,
      speed: Range(3.0, 6.0),
    ),
    affectors: <ParticleAffector>[
      const ParticleGravity(acceleration: -4.0),
      const ParticleDrag(2.0),
      const ParticleFade(),
    ],
  );

  /// The flare a checkpoint gives when it becomes yours.
  static final ParticleEffect checkpoint = ParticleEffect(
    count: 30,
    lifetime: const Range(0.5, 1.0),
    size: const Range(0.10, 0.22),
    color: LinearColor(0.45, 1.8, 0.75, 1.0),
    emitter: const ConeEmitter(
      halfAngle: 16.0 * math.pi / 180.0,
      speed: Range(2.0, 4.5),
    ),
    affectors: <ParticleAffector>[
      const ParticleGravity(acceleration: -1.2),
      const ParticleDrag(1.6),
      const ParticleFade(),
    ],
  );

  /// What a death throws out.
  static final ParticleEffect death = ParticleEffect(
    count: 40,
    lifetime: const Range(0.4, 0.9),
    size: const Range(0.14, 0.30),
    color: LinearColor(1.6, 0.5, 0.35, 1.0),
    emitter: const SphereEmitter(
      radius: Range(0.15, 0.4),
      speed: Range(2.5, 7.0),
    ),
    affectors: <ParticleAffector>[
      const ParticleGravity(acceleration: -6.0),
      const ParticleDrag(1.4),
      const ParticleFade(),
    ],
  );
}

final Vector3 _up = Vector3(0.0, 1.0, 0.0);

/// What each event of the genre looks like. [runnerAt] is where the runner
/// is, for the events that do not say where they happened; [landingSpeed]
/// how hard the last landing was, in metres a second.
///
/// A coin sets [Reaction.flash], which this game shows as a shockwave.
ReactionTable juiceTable({
  required Vector3 Function() runnerAt,
  required double Function() landingSpeed,
}) => ReactionTable()
  ..on<CollectibleTaken>((rule) {
    rule.out.bursts.add(Shown(Bursts.coin, rule.event.collectible.origin));
    rule.out.flash = true;
  })
  ..on<SpringFired>((rule) {
    rule.out.bursts.add(Shown(Bursts.spring, rule.event.at, direction: _up));
    rule.out.jolts.add(Felt.kick(Vector3(0.0, 0.10, 0.0)));
  })
  ..on<CheckpointReached>(
    (rule) => rule.out.bursts.add(
      Shown(Bursts.checkpoint, rule.event.checkpoint.at, direction: _up),
    ),
  )
  ..on<Landed>((rule) {
    final speed = landingSpeed();
    // A step off a kerb shows nothing: a camera that dips at every hop is a
    // camera nobody can look at.
    if (speed < 6.0) return;
    rule.out.bursts.add(Shown(Bursts.dust, runnerAt()));
    final hardness = (speed / 20.0).clamp(0.0, 1.0);
    rule.out.jolts.add(Felt.kick(Vector3(0.0, -0.18 * hardness, 0.0)));
  })
  ..on<RunnerDied>((rule) {
    rule.out.bursts.add(Shown(Bursts.death, runnerAt()));
    rule.out.jolts.add(const Felt.shake(0.5, seconds: 0.4));
  });

/// The game's effects: one particle pool, the reactions heard from the bus,
/// the shockwave, and whether motion is wanted at all.
final class Juice {
  /// Effects for the runner [runnerAt] says, landing as hard as
  /// [landingSpeed] says.
  Juice({
    required Vector3 Function() runnerAt,
    required double Function() landingSpeed,
  }) : table = juiceTable(runnerAt: runnerAt, landingSpeed: landingSpeed);

  /// What each event looks like.
  final ReactionTable table;

  /// Every particle this game draws: one pool, one draw call.
  final ParticleSystem particles = ParticleSystem(capacity: 2000);

  /// The table, heard on the bus's frame channel.
  late final ReactionsPlugin reactions = ReactionsPlugin(
    table,
    id: 'parkour.juice',
  );

  /// The rings a coin sends across the picture.
  final ShockwaveAddon shockwaves = ShockwaveAddon();

  /// Off when the system asks for less motion: no shake, no kick, no ring.
  /// The particles stay.
  bool reducedMotion = false;

  /// What goes into the view's plugins.
  List<Flutter3dPlugin> get plugins => <Flutter3dPlugin>[
    reactions,
    shockwaves,
  ];

  /// Puts [particles] into [engine]'s scene pass, where the bloom sees them.
  void attach(Flutter3dEngine engine) => engine.renderer.renderSteps
      .addContributor(ParticleContributor(particles));

  /// Reads the system's "reduce motion" from [context].
  void readMotion(BuildContext context) =>
      reducedMotion = MediaQuery.disableAnimationsOf(context);

  /// Shows [reaction]: bursts always; jolts and the ring unless
  /// [reducedMotion].
  void perform(Reaction reaction, FollowCamera? camera) {
    reaction.showIn(particles);
    camera?.motion = reducedMotion ? 0.0 : 1.0;
    if (reducedMotion) return;
    reaction.feel(camera?.rig, haptic: false);
    if (reaction.flash) {
      shockwaves.spawn(const Shockwave(x: 0.5, y: 0.55, strength: 0.025));
    }
  }

  /// Once a frame, in the animate phase: what the steps decided, shown, and
  /// the particles moved on by [dt].
  void frame(double dt, FollowCamera? camera) {
    perform(reactions.drain(), camera);
    particles.update(dt);
  }
}
```

</details>

### Код игры: `lib/main.dart`

Частицы в проходе сцены, система эффектов в цикле, плагины реакций и ударной волны, `settings: scenery` во `ViewSettings`.

#### Шаг 5. вставка в `lib/main.dart`

В `lib/main.dart` найдите строку `import 'frog.dart';` и вставьте после неё строки «+»:

```diff
 import 'camera.dart';
 import 'frog.dart';
+import 'juice.dart';
 import 'looks.dart';
 import 'props.dart';
+import 'scenery.dart';
 
 /// The level this project opens with.
```

Новый вариант:

```dart
import 'camera.dart';
import 'frog.dart';
import 'juice.dart';
import 'looks.dart';
import 'props.dart';
import 'scenery.dart';

/// The level this project opens with.
```

#### Шаг 6. вставка в `lib/main.dart`

В `lib/main.dart` найдите строку `final CameraNode _eye = CameraNode(name: 'eye');` и вставьте после неё строки «+»:

```diff
   final CameraNode _eye = CameraNode(name: 'eye');
 
+  late final Juice _juice = Juice(
+    runnerAt: () => _level?.run.runner.position ?? Vector3.zero(),
+    landingSpeed: () => _level?.run.runner.landingSpeed ?? 0.0,
+  );
+
   final ValueNotifier<RunStatus<StagedLevel>> _status =
       ValueNotifier<RunStatus<StagedLevel>>(
```

Новый вариант:

```dart
  final CameraNode _eye = CameraNode(name: 'eye');

  late final Juice _juice = Juice(
    runnerAt: () => _level?.run.runner.position ?? Vector3.zero(),
    landingSpeed: () => _level?.run.runner.landingSpeed ?? 0.0,
  );

  final ValueNotifier<RunStatus<StagedLevel>> _status =
      ValueNotifier<RunStatus<StagedLevel>>(
```

#### Шаг 7. вставка в `lib/main.dart`

В `lib/main.dart` найдите строку `Future<void> _created(Flutter3dEngine engine) async {` и вставьте после неё строки «+»:

```diff
 
   Future<void> _created(Flutter3dEngine engine) async {
+    _juice.attach(engine);
     final status = await openLevel(
       engine.device,
```

Новый вариант:

```dart

  Future<void> _created(Flutter3dEngine engine) async {
    _juice.attach(engine);
    final status = await openLevel(
      engine.device,
```

#### Шаг 8. вставка в `lib/main.dart`

В `lib/main.dart` найдите строку `..addSystem('parkour.camera', LoopPhase.camera, _frameCamera)` и вставьте после неё строки «+»:

```diff
         )
         ..addSystem('parkour.camera', LoopPhase.camera, _frameCamera)
+        ..addSystem(
+          'parkour.juice',
+          LoopPhase.animate,
+          (LoopContext frame) => _juice.frame(frame.dt, _follow),
+        )
         ..addSystem('parkour.scene', LoopPhase.render, _frameScene)
         ..addSystem('parkour.hud', LoopPhase.ui, _frameHud);
```

Новый вариант:

```dart
        )
        ..addSystem('parkour.camera', LoopPhase.camera, _frameCamera)
        ..addSystem(
          'parkour.juice',
          LoopPhase.animate,
          (LoopContext frame) => _juice.frame(frame.dt, _follow),
        )
        ..addSystem('parkour.scene', LoopPhase.render, _frameScene)
        ..addSystem('parkour.hud', LoopPhase.ui, _frameHud);
```

#### Шаг 9. вставка в `lib/main.dart`

В `lib/main.dart` найдите строку `Widget build(BuildContext context) {` и вставьте после неё строки «+»:

```diff
   @override
   Widget build(BuildContext context) {
+    _juice.readMotion(context);
     return Scaffold(
       backgroundColor: const Color(0xFF14161A),
```

Новый вариант:

```dart
  @override
  Widget build(BuildContext context) {
    _juice.readMotion(context);
    return Scaffold(
      backgroundColor: const Color(0xFF14161A),
```

#### Шаг 10. замена в `lib/main.dart`

В `lib/main.dart` найдите строку `plugins: PluginSettings(` и ниже замените строки «-» строками «+»:

```diff
               loop: LoopSettings(input: _input),
               plugins: PluginSettings(
-                plugins: <Flutter3dPlugin>[_platformer],
+                plugins: <Flutter3dPlugin>[_platformer, ..._juice.plugins],
                 registries: <PluginRegistry>[EntityKinds()],
               ),
```

Новый вариант:

```dart
              loop: LoopSettings(input: _input),
              plugins: PluginSettings(
                plugins: <Flutter3dPlugin>[_platformer, ..._juice.plugins],
                registries: <PluginRegistry>[EntityKinds()],
              ),
```

#### Шаг 11. вставка в `lib/main.dart`

В `lib/main.dart` найдите строку `view: ViewSettings(` и вставьте после неё строки «+»:

```diff
               onCreated: (Flutter3dEngine engine) => _created(engine).ignore(),
               view: ViewSettings(
+                settings: scenery,
                 placeholder: const Center(child: CircularProgressIndicator()),
                 errorBuilder: (_, Flutter3dViewFailure failure) => DidNotStart(
```

Новый вариант:

```dart
              onCreated: (Flutter3dEngine engine) => _created(engine).ignore(),
              view: ViewSettings(
                settings: scenery,
                placeholder: const Center(child: CircularProgressIndicator()),
                errorBuilder: (_, Flutter3dViewFailure failure) => DidNotStart(
```

### Готовые тесты

#### Шаг 12. готовый код `test/juice_test.dart`

Создайте файл `test/juice_test.dart` и вставьте в него готовый код:

<details><summary>test/juice_test.dart · готовый код, 101 строка — тест таблицы эффектов</summary>

```dart
/// What each of the genre's events looks like, asked with no device: the
/// table is the decision, and a coin that shows nothing fails here.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter3d_game/flutter3d_game.dart';
import 'package:flutter3d_game_kit/reactions.dart';
import 'package:flutter3d_game_platformer/flutter3d_game_platformer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:platformer/juice.dart';

void main() {
  final at = Vector3(1.0, 2.0, 3.0);
  var landing = 12.0;
  final table = juiceTable(runnerAt: () => at, landingSpeed: () => landing);
  Collider box(Vector3 where) =>
      Collider(shape: CollisionBox(Vector3.all(0.5)), position: where);

  test('a coin bursts where it lay and sends a ring', () {
    final coin = Collectible(
      collider: box(Vector3(4.0, 1.0, 0.0)),
      what: 'coin',
      worth: 1.0,
    );
    final reaction = table.react(<BusEvent>[CollectibleTaken(coin, 1.0)]);
    expect(reaction.bursts.single.effect, same(Bursts.coin));
    expect(reaction.bursts.single.at, Vector3(4.0, 1.0, 0.0));
    expect(reaction.flash, isTrue, reason: 'the flash is the shockwave');
  });

  test('a spring puffs upwards and kicks the camera', () {
    final reaction = table.react(<BusEvent>[SpringFired(Vector3(0, 0, 31))]);
    expect(reaction.bursts.single.effect, same(Bursts.spring));
    expect(reaction.jolts.single.jolt, Jolt.kick);
  });

  test('a checkpoint flares at its own place', () {
    final checkpoint = Checkpoint(
      collider: box(Vector3(0, 1, 20)),
      order: 1,
      at: Vector3(0, 0, 20),
    );
    final reaction = table.react(<BusEvent>[CheckpointReached(checkpoint)]);
    expect(reaction.bursts.single.effect, same(Bursts.checkpoint));
    expect(reaction.bursts.single.at, Vector3(0, 0, 20));
  });

  test('a hard landing raises dust and dips the camera, a hop does not', () {
    landing = 12.0;
    final hard = table.react(<BusEvent>[const Landed(pounded: false)]);
    expect(hard.bursts.single.effect, same(Bursts.dust));
    expect(hard.jolts.single.jolt, Jolt.kick);
    landing = 3.0;
    expect(table.react(<BusEvent>[const Landed(pounded: false)]).isEmpty, isTrue);
  });

  test('a death bursts at the runner and shakes the camera', () {
    final reaction = table.react(<BusEvent>[const RunnerDied()]);
    expect(reaction.bursts.single.effect, same(Bursts.death));
    expect(reaction.bursts.single.at, at);
    expect(reaction.jolts.single.jolt, Jolt.shake);
  });

  testWidgets('with reduced motion: particles, no shake, no ring', (
    WidgetTester tester,
  ) async {
    final juice = Juice(runnerAt: () => at, landingSpeed: () => 0.0);
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: Builder(
          builder: (BuildContext context) {
            juice.readMotion(context);
            return const SizedBox();
          },
        ),
      ),
    );
    expect(juice.reducedMotion, isTrue);

    final camera = FollowCamera(world: CollisionWorld());
    final coin = Collectible(collider: box(at), what: 'coin', worth: 1.0);
    juice.perform(
      table.react(<BusEvent>[const RunnerDied(), CollectibleTaken(coin, 1.0)]),
      camera,
    );

    expect(camera.motion, 0.0, reason: 'the rig shakes by motion, now nought');
    expect(juice.shockwaves.alive, 0, reason: 'no ring');
    expect(juice.particles.aliveCount, greaterThan(0), reason: 'sparks stay');
  });

  testWidgets('and without it the ring goes out', (WidgetTester tester) async {
    final juice = Juice(runnerAt: () => at, landingSpeed: () => 0.0);
    final coin = Collectible(collider: box(at), what: 'coin', worth: 1.0);
    final camera = FollowCamera(world: CollisionWorld());
    juice.perform(table.react(<BusEvent>[CollectibleTaken(coin, 1.0)]), camera);
    expect(camera.motion, 1.0);
    expect(juice.shockwaves.alive, 1);
  });
}
```

</details>

Запуск:

```sh
mise exec flutter@3.50.2 -- flutter test test/juice_test.dart
mise exec flutter@3.50.2 -- flutter run -d macos
```

Проверить глазами: собрать монету, упасть в лаву; у лягушки цельная тень с мягким краем, без ровного среза рядом с ней.

<a id="step-04"></a>

## 04 · вход и телефон

Что появится: экран входа с именем, подсказка цели и управления, стик и кнопки на телефоне, карточка финиша.

Ветка `platformer/step-04-controls` — это `platformer/step-03-juice` плюс правки ниже. Догнать готовое: `tool/goto.sh 04`.

Код вехи: <https://github.com/pleiondev/flutter3d-voronezh-meetup/tree/platformer/step-04-controls/platformer>

Сравнить с прошлой вехой: <https://github.com/pleiondev/flutter3d-voronezh-meetup/compare/platformer/step-03-juice...platformer/step-04-controls>

![04 · вход и телефон](docs/steps/04-controls.png)

Игра переезжает в свой файл, а `main.dart` начинается с экрана входа: имя, затем игра. Цель и клавиши написаны под «Играть» и ещё семь секунд поверх начала забега. На телефоне — стик и кнопки поверх вида, в конце забега — карточка финиша. Баннеры движка (например, «рисуем через WebGL2») — по-русски.

Ассеты: нет. Готовый код: 2 файла (вставить). Вживую: 16 вставок, 153 строки.

### Готовый код: вход и тач

#### Шаг 1. готовый код `lib/controls.dart`

Создайте файл `lib/controls.dart` и вставьте в него готовый код:

<details><summary>lib/controls.dart · готовый код, 374 строки — экран входа, стик и кнопки, карточка финиша</summary>

```dart
/// How a player gets into the game and drives it without a keyboard: the
/// entry screen (name, room), the touch controls, the request to turn
/// the phone, and the card at the finish.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter3d_app/flutter3d_app.dart'
    show Flutter3dAppLocalizations, Storage, defaultStorage;
import 'package:flutter3d_game/flutter3d_game.dart' show RunPlaying;
import 'package:flutter3d_game_platformer/flutter3d_game_platformer.dart';
import 'package:flutter3d_game_ui/flutter3d_game_ui.dart';
import 'package:flutter3d_sim/flutter3d_sim.dart';

/// Who is playing, and where.
final class Player {
  /// [name], in [room] when there is one.
  const Player({required this.name, this.room});

  /// What the others see over this player's head.
  final String name;

  /// The room's code, from the page's address or the build; null alone.
  final String? room;
}

/// Whether this device is driven by touch: a phone or a tablet, or anything
/// a finger has touched since.
bool touchFirst() =>
    defaultTargetPlatform == TargetPlatform.iOS ||
    defaultTargetPlatform == TargetPlatform.android;

/// The room's code from the page's address: ?room=, or ?party= as some of
/// the links and QR codes have it.
String? roomIn(Map<String, String> query) => query['room'] ?? query['party'];

/// What the engine's own widgets say, in Russian whatever the browser's
/// language: the banner over a page drawn with WebGL2 instead of WebGPU.
final class GameWords extends Flutter3dAppLocalizations {
  /// The words.
  const GameWords();

  @override
  String drawingWithFallbackInBrowser(String backend) =>
      'Рисуем через $backend: браузер не дал WebGPU, картинка может '
      'идти медленнее.';
}

/// How to play, said for a keyboard or, when [touch], for fingers.
String hintFor({required bool touch}) {
  const goal = 'Добегите до финиша и соберите монеты.';
  final keys = touch
      ? 'Стик слева — бег, «прыжок» (ещё раз в воздухе — двойной), «рывок».'
      : 'WASD или стрелки — бег, пробел — прыжок (ещё раз в воздухе — '
            'двойной), Shift — быстрее, мышь — камера, R — заново.';
  return '$goal\n$keys';
}

/// The first screen: a name, remembered on the device, and «Играть».
class EntryScreen extends StatefulWidget {
  /// The screen, calling [onPlay] with the player; [storage] keeps the name,
  /// [address] gives the room (?room=CODE).
  const EntryScreen({
    super.key,
    required this.onPlay,
    this.storage,
    this.address,
    this.random,
  });

  /// Called with who plays.
  final void Function(BuildContext context, Player player) onPlay;

  /// Where the name is kept; the platform's own store when null.
  final Storage? storage;

  /// The page's address; [Uri.base] when null.
  final Uri? address;

  /// Rolls the number of a player with no name.
  final math.Random? random;

  @override
  State<EntryScreen> createState() => _EntryScreenState();
}

class _EntryScreenState extends State<EntryScreen> {
  static const String _nameKey = 'player-name';

  late final Storage _storage = widget.storage ?? defaultStorage('splash_run');
  late final Map<String, String> _query =
      (widget.address ?? Uri.base).queryParameters;
  final TextEditingController _name = TextEditingController();

  @override
  void initState() {
    super.initState();
    _storage.read(_nameKey).then((String? saved) {
      if (mounted && saved != null && _name.text.isEmpty) _name.text = saved;
    }).ignore();
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _play() {
    final typed = _name.text.trim();
    final number = (widget.random ?? math.Random()).nextInt(900) + 100;
    final name = typed.isNotEmpty ? typed : 'Игрок $number';
    _storage.write(_nameKey, name).catchError((Object _) {}).ignore();
    final room = roomIn(_query) ?? const String.fromEnvironment('party');
    widget.onPlay(
      context,
      Player(name: name, room: room.isEmpty ? null : room),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF14161A),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const Text(
                'Паркур',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFFF2E9D0),
                  fontSize: 36,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 24),
              TextField(
                key: const Key('name'),
                controller: _name,
                autofocus: true,
                maxLength: 16,
                textInputAction: TextInputAction.go,
                onSubmitted: (_) => _play(),
                style: const TextStyle(color: Color(0xFFF2E9D0)),
                decoration: const InputDecoration(
                  labelText: 'Имя',
                  hintText: 'как вас показать другим',
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                key: const Key('play'),
                onPressed: _play,
                child: const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text('Играть', style: TextStyle(fontSize: 20)),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(
                  hintFor(touch: touchFirst()),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFF9AA4B2), height: 1.4),
                ),
              ),
              if (roomIn(_query) case final String room)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    'Комната $room',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Color(0xFF9AA4B2)),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// The stick, jump and dash, over the game, writing [state] the way a
/// keyboard does.
class TouchRunner extends StatelessWidget {
  /// Controls writing [state].
  const TouchRunner({super.key, required this.state});

  /// What the controls write and the runner reads.
  final InputState state;

  @override
  Widget build(BuildContext context) => TouchControls(
    state: state,
    buttons: const <TouchAction>[
      TouchAction(PlatformerActions.dash, 'рывок'),
      // Nearest the thumb, because it is the one pressed most.
      TouchAction(GameAction.jump, 'прыжок'),
    ],
  );
}

/// The goal and the controls over the first seconds of a run, then gone.
class StartHint extends StatefulWidget {
  /// The hint, for fingers when [touch], once [status] says the level is
  /// up.
  const StartHint({super.key, required this.touch, required this.status});

  /// Whether the touch controls are up.
  final bool touch;

  /// How the run stands: nothing is said over a level still loading, or
  /// over a screen that says the 3D did not start.
  final ValueListenable<Object?> status;

  @override
  State<StartHint> createState() => _StartHintState();
}

class _StartHintState extends State<StartHint> {
  bool _shown = true;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Object?>(
    valueListenable: widget.status,
    builder: (BuildContext context, Object? status, _) {
      if (status is! RunPlaying) return const SizedBox.shrink();
      // Seven seconds from the level being up, not from the screen.
      _timer ??= Timer(
        const Duration(seconds: 7),
        () => setState(() => _shown = false),
      );
      return _hint();
    },
  );

  Widget _hint() => IgnorePointer(
    child: Align(
      alignment: const Alignment(0.0, 0.55),
      child: AnimatedOpacity(
        opacity: _shown ? 1.0 : 0.0,
        duration: const Duration(milliseconds: 600),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 24),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xC0101216),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            hintFor(touch: widget.touch),
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFFF2E9D0),
              fontSize: 17,
              height: 1.4,
            ),
          ),
        ),
      ),
    ),
  );
}

/// What a phone held upright shows over the game.
class RotateHint extends StatelessWidget {
  /// The hint.
  const RotateHint({super.key});

  @override
  Widget build(BuildContext context) => const ColoredBox(
    color: Color(0xE614161A),
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.screen_rotation, size: 64, color: Color(0xFFF2E9D0)),
          SizedBox(height: 16),
          Text(
            'Поверните телефон',
            style: TextStyle(color: Color(0xFFF2E9D0), fontSize: 22),
          ),
        ],
      ),
    ),
  );
}

/// The card at the exit: the time, the coins and "again".
class FinishCard extends StatelessWidget {
  /// A finish in [seconds] with [coins] of [coinsInLevel], and [again] to
  /// run it once more. [place] is the place in the room, when there is one.
  const FinishCard({
    super.key,
    required this.seconds,
    required this.coins,
    required this.coinsInLevel,
    required this.again,
    this.title = 'Финиш!',
    this.place,
  });

  /// The run's time.
  final double seconds;

  /// What was collected, and what there was.
  final int coins;
  final int coinsInLevel;

  /// Starts the run again.
  final VoidCallback again;

  /// What the card says first.
  final String title;

  /// The place among the room's players, or null alone.
  final String? place;

  @override
  Widget build(BuildContext context) {
    final time = seconds.toStringAsFixed(1);
    return Center(
    child: Card(
      color: const Color(0xF0202329),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              title,
              style: const TextStyle(
                color: Color(0xFFF2E9D0),
                fontSize: 30,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '$time с · монет $coins из $coinsInLevel',
              style: const TextStyle(color: Color(0xFFF2E9D0), fontSize: 20),
            ),
            if (place case final String place)
              Text(place, style: const TextStyle(color: Color(0xFF9AA4B2))),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: again,
              style: FilledButton.styleFrom(minimumSize: const Size(160, 48)),
              child: const Text('Ещё раз', style: TextStyle(fontSize: 18)),
            ),
          ],
        ),
      ),
    ),
  );
  }
}
```

</details>

### Игра в своём файле

Всё, что было в main.dart, теперь game.dart; правки — финиш, тач и запуск из экрана входа.

#### Шаг 2. Команда: игра переезжает в свой файл

Выполните в корне проекта:

```sh
mv lib/main.dart lib/game.dart
```

#### Шаг 3. замена в `lib/game.dart`

В `lib/game.dart` найдите строку `library;` и рядом замените строки «-» строками «+»:

```diff
-/// Parkour: the counter app, turned into a platformer.
-///
-/// One [Flutter3dView] with the platformer genre in its loop, a follow camera,
-/// a box for the runner and the level's fixtures drawn.
+/// The game's screen: one Flutter3dView with the platformer genre in its loop,
+/// a follow camera, a box for the runner, the level's fixtures, the effects,
+/// the HUD, the finish card and the touch controls.
 library;
 
+import 'package:flutter/gestures.dart' show PointerDeviceKind;
 import 'package:flutter/material.dart';
 import 'package:flutter/services.dart';
 import 'package:flutter3d_game/flutter3d_game.dart';
 import 'package:flutter3d_game_platformer/flutter3d_game_platformer.dart';
-import 'package:flutter3d_game_ui/theme.dart';
 import 'package:flutter3d_sim/flutter3d_sim.dart';
 
 import 'camera.dart';
+import 'controls.dart';
 import 'frog.dart';
 import 'juice.dart';
```

Новый вариант:

```dart
/// The game's screen: one Flutter3dView with the platformer genre in its loop,
/// a follow camera, a box for the runner, the level's fixtures, the effects,
/// the HUD, the finish card and the touch controls.
library;

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter3d_game/flutter3d_game.dart';
import 'package:flutter3d_game_platformer/flutter3d_game_platformer.dart';
import 'package:flutter3d_sim/flutter3d_sim.dart';

import 'camera.dart';
import 'controls.dart';
import 'frog.dart';
import 'juice.dart';
```

#### Шаг 4. замена в `lib/game.dart`

В `lib/game.dart` найдите строку `import 'scenery.dart';` и ниже замените строки «-» строками «+»:

```diff
 import 'scenery.dart';
 
 /// The level this project opens with.
 const String levelAsset = String.fromEnvironment(
   'level',
   defaultValue: 'assets/levels/parkour.json',
 );
 
-void main() => runApp(const PlatformerApp());
-
-/// The application: [GameScreen] in a [MaterialApp].
-class PlatformerApp extends StatelessWidget {
-  /// The application; it opens [levelAsset].
-  const PlatformerApp({super.key});
-
-  @override
-  Widget build(BuildContext context) => MaterialApp(
-    title: 'Паркур',
-    debugShowCheckedModeBanner: false,
-    localizationsDelegates: const <LocalizationsDelegate<Object>>[
-      Flutter3dGameLocalizations.delegate,
-      DefaultMaterialLocalizations.delegate,
-      DefaultWidgetsLocalizations.delegate,
-    ],
-    home: const RestartableGame(),
-  );
-}
-
-/// [GameScreen], started again from nothing whenever it asks: a new key is a
-/// new state, so the level, the runner, the coins and the clock are all new.
-class RestartableGame extends StatefulWidget {
-  /// The game playing [asset], restartable.
-  const RestartableGame({super.key, this.asset = levelAsset});
-
-  /// The level to play.
-  final String asset;
-
-  @override
-  State<RestartableGame> createState() => _RestartableGameState();
-}
-
-class _RestartableGameState extends State<RestartableGame> {
-  int _round = 0;
-
-  @override
-  Widget build(BuildContext context) => GameScreen(
-    key: ValueKey<int>(_round),
-    asset: widget.asset,
-    onRestart: () => setState(() => _round++),
-  );
-}
-
 /// A level that is up: what was loaded, the run through it and its fixtures.
 final class StagedLevel {
   /// A level up as [loaded], run as [run], its fixtures drawn by [fixtures].
-  const StagedLevel(this.loaded, this.run, this.fixtures);
+  const StagedLevel(this.level, this.loaded, this.run, this.fixtures);
+
+  /// The document.
+  final Level level;
 
   /// The level as the loader built it.
```

Новый вариант:

```dart
import 'scenery.dart';

/// The level this project opens with.
const String levelAsset = String.fromEnvironment(
  'level',
  defaultValue: 'assets/levels/parkour.json',
);

/// A level that is up: what was loaded, the run through it and its fixtures.
final class StagedLevel {
  /// A level up as [loaded], run as [run], its fixtures drawn by [fixtures].
  const StagedLevel(this.level, this.loaded, this.run, this.fixtures);

  /// The document.
  final Level level;

  /// The level as the loader built it.
```

#### Шаг 5. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `final FixtureVisuals fixtures;` и вставьте после неё строки «+»:

```diff
   /// Coins, checkpoints, hazards and lamps, as nodes in the scene.
   final FixtureVisuals fixtures;
+
+  /// How many coins the level has.
+  int get coins => level.entities
+      .where((EntityDef it) => it.type == PlatformerEntities.collectible)
+      .length;
 }
 
```

Новый вариант:

```dart
  /// Coins, checkpoints, hazards and lamps, as nodes in the scene.
  final FixtureVisuals fixtures;

  /// How many coins the level has.
  int get coins => level.entities
      .where((EntityDef it) => it.type == PlatformerEntities.collectible)
      .length;
}

```

#### Шаг 6. замена в `lib/game.dart`

В `lib/game.dart` найдите строку `required InputState input,` и ниже замените строки «-» строками «+»:

```diff
   GraphicsDevice device, {
   required InputState input,
-  String asset = levelAsset,
+  required String asset,
 }) async {
   try {
```

Новый вариант:

```dart
  GraphicsDevice device, {
  required InputState input,
  required String asset,
}) async {
  try {
```

#### Шаг 7. замена в `lib/game.dart`

В `lib/game.dart` найдите строку `onFixture: fixtures.add,` и ниже замените строки «-» строками «+»:

```diff
       onFixture: fixtures.add,
     );
-    return RunPlaying<StagedLevel>(asset, StagedLevel(loaded, run, fixtures));
+    return RunPlaying<StagedLevel>(
+      asset,
+      StagedLevel(level, loaded, run, fixtures),
+    );
   } on Object catch (error) {
     return RunFailed<StagedLevel>(asset, error);
```

Новый вариант:

```dart
      onFixture: fixtures.add,
    );
    return RunPlaying<StagedLevel>(
      asset,
      StagedLevel(level, loaded, run, fixtures),
    );
  } on Object catch (error) {
    return RunFailed<StagedLevel>(asset, error);
```

#### Шаг 8. замена в `lib/game.dart`

В `lib/game.dart` найдите строку `/// The game's one screen.` и рядом замените строки «-» строками «+»:

```diff
 }
 
+/// [GameScreen], started again from nothing whenever it asks: a new key is a
+/// new state, so the level, the runner, the coins and the clock are all new.
+class RestartableGame extends StatefulWidget {
+  /// The game [player] plays, restartable.
+  const RestartableGame({super.key, required this.player});
+
+  /// Who plays.
+  final Player player;
+
+  @override
+  State<RestartableGame> createState() => _RestartableGameState();
+}
+
+class _RestartableGameState extends State<RestartableGame> {
+  int _round = 0;
+
+  @override
+  Widget build(BuildContext context) => GameScreen(
+    key: ValueKey<int>(_round),
+    player: widget.player,
+    onRestart: () => setState(() => _round++),
+  );
+}
+
 /// The game's one screen.
 class GameScreen extends StatefulWidget {
-  /// The screen; it loads [asset] itself.
-  const GameScreen({super.key, this.asset = levelAsset, this.onRestart});
+  /// The screen for [player]; it loads [levelAsset] itself.
+  const GameScreen({super.key, required this.player, this.onRestart});
 
-  /// The level to play.
-  final String asset;
+  /// Who plays.
+  final Player player;
 
-  /// Called for R: the run starts again from the start.
+  /// Called for R and for "again": the run starts again from the start.
   final VoidCallback? onRestart;
 
```

Новый вариант:

```dart
}

/// [GameScreen], started again from nothing whenever it asks: a new key is a
/// new state, so the level, the runner, the coins and the clock are all new.
class RestartableGame extends StatefulWidget {
  /// The game [player] plays, restartable.
  const RestartableGame({super.key, required this.player});

  /// Who plays.
  final Player player;

  @override
  State<RestartableGame> createState() => _RestartableGameState();
}

class _RestartableGameState extends State<RestartableGame> {
  int _round = 0;

  @override
  Widget build(BuildContext context) => GameScreen(
    key: ValueKey<int>(_round),
    player: widget.player,
    onRestart: () => setState(() => _round++),
  );
}

/// The game's one screen.
class GameScreen extends StatefulWidget {
  /// The screen for [player]; it loads [levelAsset] itself.
  const GameScreen({super.key, required this.player, this.onRestart});

  /// Who plays.
  final Player player;

  /// Called for R and for "again": the run starts again from the start.
  final VoidCallback? onRestart;

```

#### Шаг 9. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `final ValueNotifier<String> _hud = ValueNotifier<String>('');` и вставьте после неё строки «+»:

```diff
   final ValueNotifier<String> _hud = ValueNotifier<String>('');
 
+  /// The finish, once there is one: the time and the coins.
+  final ValueNotifier<({double seconds, int coins})?> _finish =
+      ValueNotifier<({double seconds, int coins})?>(null);
+
+  /// Whether the touch controls are up: a phone, or a finger seen.
+  late bool _touch = touchFirst();
+
   StagedLevel? _level;
   FollowCamera? _follow;
```

Новый вариант:

```dart
  final ValueNotifier<String> _hud = ValueNotifier<String>('');

  /// The finish, once there is one: the time and the coins.
  final ValueNotifier<({double seconds, int coins})?> _finish =
      ValueNotifier<({double seconds, int coins})?>(null);

  /// Whether the touch controls are up: a phone, or a finger seen.
  late bool _touch = touchFirst();

  StagedLevel? _level;
  FollowCamera? _follow;
```

#### Шаг 10. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `double _elapsed = 0.0;` и вставьте после неё строки «+»:

```diff
   final Vector2 _dragLook = Vector2.zero();
   double _elapsed = 0.0;
+  int? _dragger;
   Offset? _dragged;
 
```

Новый вариант:

```dart
  final Vector2 _dragLook = Vector2.zero();
  double _elapsed = 0.0;
  int? _dragger;
  Offset? _dragged;

```

#### Шаг 11. замена в `lib/game.dart`

В `lib/game.dart` найдите строку `input: _input,` и ниже замените строки «-» строками «+»:

```diff
       engine.device,
       input: _input,
-      asset: widget.asset,
+      asset: levelAsset,
     );
     if (!mounted) return;
```

Новый вариант:

```dart
      engine.device,
      input: _input,
      asset: levelAsset,
    );
    if (!mounted) return;
```

#### Шаг 12. замена в `lib/game.dart`

В `lib/game.dart` найдите строку `final coins = run.runner.purse['coin'];` и ниже замените строки «-» строками «+»:

```diff
     if (run == null) return;
     final coins = run.runner.purse['coin'];
-    final seconds = run.sim.elapsedSeconds.toStringAsFixed(1);
-    final state = run.sim.state == RunState.finished ? ' · finished!' : '';
-    _hud.value = 'coins $coins · $seconds s$state';
+    final seconds = run.sim.elapsedSeconds;
+    final time = seconds.toStringAsFixed(1);
+    _hud.value = 'монеты $coins из ${_level?.coins ?? 0} · $time с';
+    if (run.sim.state == RunState.finished && _finish.value == null) {
+      _finish.value = (seconds: seconds, coins: coins);
+    }
   }
 
```

Новый вариант:

```dart
    if (run == null) return;
    final coins = run.runner.purse['coin'];
    final seconds = run.sim.elapsedSeconds;
    final time = seconds.toStringAsFixed(1);
    _hud.value = 'монеты $coins из ${_level?.coins ?? 0} · $time с';
    if (run.sim.state == RunState.finished && _finish.value == null) {
      _finish.value = (seconds: seconds, coins: coins);
    }
  }

```

#### Шаг 13. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `void dispose() {` и вставьте перед ней строки «+»:

```diff
   }
 
+  /// A drag on the view turns the camera. A finger that started on the
+  /// stick or a button never gets here: the controls above take it.
+  void _down(PointerDownEvent event) {
+    if (event.kind == PointerDeviceKind.touch && !_touch) {
+      setState(() => _touch = true);
+    }
+    if (_dragger != null) return;
+    _dragger = event.pointer;
+    _dragged = event.localPosition;
+  }
+
+  void _move(PointerMoveEvent event) {
+    final from = _dragged;
+    if (event.pointer != _dragger || from == null) return;
+    final by = event.localPosition - from;
+    _dragged = event.localPosition;
+    _dragLook.add(Vector2(by.dx, by.dy));
+  }
+
+  void _up(PointerEvent event) {
+    if (event.pointer != _dragger) return;
+    _dragger = null;
+    _dragged = null;
+  }
+
   @override
   void dispose() {
```

Новый вариант:

```dart
  }

  /// A drag on the view turns the camera. A finger that started on the
  /// stick or a button never gets here: the controls above take it.
  void _down(PointerDownEvent event) {
    if (event.kind == PointerDeviceKind.touch && !_touch) {
      setState(() => _touch = true);
    }
    if (_dragger != null) return;
    _dragger = event.pointer;
    _dragged = event.localPosition;
  }

  void _move(PointerMoveEvent event) {
    final from = _dragged;
    if (event.pointer != _dragger || from == null) return;
    final by = event.localPosition - from;
    _dragged = event.localPosition;
    _dragLook.add(Vector2(by.dx, by.dy));
  }

  void _up(PointerEvent event) {
    if (event.pointer != _dragger) return;
    _dragger = null;
    _dragged = null;
  }

  @override
  void dispose() {
```

#### Шаг 14. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `_hud.dispose();` и вставьте после неё строки «+»:

```diff
     _status.dispose();
     _hud.dispose();
+    _finish.dispose();
     super.dispose();
   }
```

Новый вариант:

```dart
    _status.dispose();
    _hud.dispose();
    _finish.dispose();
    super.dispose();
  }
```

#### Шаг 15. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `_juice.readMotion(context);` и вставьте после неё строки «+»:

```diff
   Widget build(BuildContext context) {
     _juice.readMotion(context);
+    final upright =
+        _touch && MediaQuery.orientationOf(context) == Orientation.portrait;
     return Scaffold(
       backgroundColor: const Color(0xFF14161A),
```

Новый вариант:

```dart
  Widget build(BuildContext context) {
    _juice.readMotion(context);
    final upright =
        _touch && MediaQuery.orientationOf(context) == Orientation.portrait;
    return Scaffold(
      backgroundColor: const Color(0xFF14161A),
```

#### Шаг 16. замена в `lib/game.dart`

В `lib/game.dart` найдите строку `Listener(` и ниже замените строки «-» строками «+»:

```diff
         children: <Widget>[
           Listener(
-            onPointerDown: (PointerDownEvent event) =>
-                _dragged = event.localPosition,
-            onPointerMove: (PointerMoveEvent event) {
-              final from = _dragged;
-              if (from == null) return;
-              final by = event.localPosition - from;
-              _dragged = event.localPosition;
-              _dragLook.add(Vector2(by.dx, by.dy));
-            },
-            onPointerUp: (_) => _dragged = null,
+            onPointerDown: _down,
+            onPointerMove: _move,
+            onPointerUp: _up,
+            onPointerCancel: _up,
             child: Flutter3dView(
               camera: _eye,
```

Новый вариант:

```dart
        children: <Widget>[
          Listener(
            onPointerDown: _down,
            onPointerMove: _move,
            onPointerUp: _up,
            onPointerCancel: _up,
            child: Flutter3dView(
              camera: _eye,
```

#### Шаг 17. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `` и вставьте перед ней строки «+»:

```diff
                 },
           ),
+          if (_touch) TouchRunner(state: _input),
+          StartHint(touch: _touch, status: _status),
+          ValueListenableBuilder<({double seconds, int coins})?>(
+            valueListenable: _finish,
+            builder: (_, ({double seconds, int coins})? finish, _) =>
+                switch (finish) {
+                  null => const SizedBox.shrink(),
+                  (:final seconds, :final coins) => FinishCard(
+                    seconds: seconds,
+                    coins: coins,
+                    coinsInLevel: _level?.coins ?? coins,
+                    again: () => widget.onRestart?.call(),
+                  ),
+                },
+          ),
+          if (upright) const RotateHint(),
         ],
       ),
```

Новый вариант:

```dart
                },
          ),
          if (_touch) TouchRunner(state: _input),
          StartHint(touch: _touch, status: _status),
          ValueListenableBuilder<({double seconds, int coins})?>(
            valueListenable: _finish,
            builder: (_, ({double seconds, int coins})? finish, _) =>
                switch (finish) {
                  null => const SizedBox.shrink(),
                  (:final seconds, :final coins) => FinishCard(
                    seconds: seconds,
                    coins: coins,
                    coinsInLevel: _level?.coins ?? coins,
                    again: () => widget.onRestart?.call(),
                  ),
                },
          ),
          if (upright) const RotateHint(),
        ],
      ),
```

#### Шаг 18. новый файл `lib/main.dart`

Создайте файл `lib/main.dart` и вставьте в него:

```dart
/// Parkour: a run to the exit on flutter3d. The entry screen asks who is
/// playing; the game is in game.dart.
library;

import 'package:flutter/material.dart';
import 'package:flutter3d_app/flutter3d_app.dart' show Flutter3dAppLocalizations;
import 'package:flutter3d_game_ui/theme.dart';

import 'controls.dart';
import 'game.dart';

void main() => runApp(const PlatformerApp());

/// The application: [EntryScreen], then [RestartableGame].
class PlatformerApp extends StatelessWidget {
  /// The application.
  const PlatformerApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Паркур',
    debugShowCheckedModeBanner: false,
    theme: ThemeData.dark(useMaterial3: true),
    localizationsDelegates: <LocalizationsDelegate<Object>>[
      Flutter3dGameLocalizations.delegate,
      // The engine's banners in Russian: the app's one language.
      Flutter3dAppLocalizations.delegateFor(
        const <String, Flutter3dAppLocalizations>{'en': GameWords()},
      ),
      DefaultMaterialLocalizations.delegate,
      DefaultWidgetsLocalizations.delegate,
    ],
    home: EntryScreen(
      onPlay: (BuildContext context, Player player) => Navigator.of(context)
          .push(
            MaterialPageRoute<void>(
              builder: (_) => RestartableGame(player: player),
            ),
          ),
    ),
  );
}
```

### Готовые тесты

#### Шаг 19. готовый код `test/entry_test.dart`

Создайте файл `test/entry_test.dart` и вставьте в него готовый код:

<details><summary>test/entry_test.dart · готовый код, 95 строк — тест экрана входа и финиша</summary>

```dart
/// The entry screen and the finish card, with no device: an empty name gets
/// a number, a saved name comes back, the room comes from the address, and
/// "again" starts again.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter3d_app/flutter3d_app.dart' show MemoryStorage;
import 'package:flutter_test/flutter_test.dart';
import 'package:platformer/controls.dart';

void main() {
  Future<Player?> play(
    WidgetTester tester, {
    String? typed,
    MemoryStorage? storage,
    Uri? address,
  }) async {
    Player? chosen;
    await tester.pumpWidget(
      MaterialApp(
        home: EntryScreen(
          storage: storage ?? MemoryStorage(),
          address: address ?? Uri.parse('http://localhost/'),
          random: math.Random(7),
          onPlay: (_, Player player) => chosen = player,
        ),
      ),
    );
    await tester.pump();
    if (typed != null) await tester.enterText(find.byKey(const Key('name')), typed);
    await tester.tap(find.byKey(const Key('play')));
    await tester.pump();
    return chosen;
  }

  testWidgets('an empty name is "Игрок N"', (WidgetTester tester) async {
    final player = await play(tester);
    expect(player, isNotNull);
    expect(player!.name, matches(RegExp(r'^Игрок \d+$')));
  });

  testWidgets('a name is kept and comes back', (WidgetTester tester) async {
    final storage = MemoryStorage();
    expect((await play(tester, typed: 'Ира', storage: storage))!.name, 'Ира');
    await tester.pump();
    expect(storage.documents['player-name'], 'Ира');

    await tester.pumpWidget(const SizedBox());
    final again = await play(tester, storage: storage);
    expect(again!.name, 'Ира');
  });

  testWidgets('alone, a player has no room', (WidgetTester tester) async {
    final player = await play(tester, typed: 'a');
    expect(player!.room, isNull);
  });

  testWidgets('the room comes from the address', (
    WidgetTester tester,
  ) async {
    final player = await play(
      tester,
      typed: 'a',
      address: Uri.parse('https://meetup.pleion.dev/play/?room=MEETUP'),
    );
    expect(player!.room, 'MEETUP');
    expect(find.text('Комната MEETUP'), findsOneWidget);
  });

  testWidgets('the finish says the time and the coins, and "again" works', (
    WidgetTester tester,
  ) async {
    var again = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: FinishCard(
          seconds: 12.64,
          coins: 15,
          coinsInLevel: 16,
          again: () => again++,
        ),
      ),
    );
    expect(find.text('12.6 с · монет 15 из 16'), findsOneWidget);
    await tester.tap(find.text('Ещё раз'));
    expect(again, 1);
  });

  testWidgets('a phone held upright is asked to turn', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: RotateHint()));
    expect(find.text('Поверните телефон'), findsOneWidget);
  });
}
```

</details>

Запуск:

```sh
mise exec flutter@3.50.2 -- flutter test test/entry_test.dart
mise exec flutter@3.50.2 -- flutter run -d macos
```

Проверить глазами: экран входа с именем и подсказкой управления, «Играть» открывает трассу, над ней на несколько секунд — цель и клавиши; доберитесь до выхода — карточка финиша с «Ещё раз». В Chrome с эмуляцией телефона бегун управляется стиком.

<a id="step-05"></a>

## 05 · мультиплеер: комната

Что появится: другие игроки комнаты — лягушки своего цвета с именами, общий старт с отсчётом, таблица.

Ветка `platformer/step-05-crowd` — это `platformer/step-04-controls` плюс правки ниже. Догнать готовое: `tool/goto.sh 05`.

Код вехи: <https://github.com/pleiondev/flutter3d-voronezh-meetup/tree/platformer/step-05-crowd/platformer>

Сравнить с прошлой вехой: <https://github.com/pleiondev/flutter3d-voronezh-meetup/compare/platformer/step-04-controls...platformer/step-05-crowd>

![05 · мультиплеер: комната](docs/steps/05-crowd.png)

Мультиплеер — отдельная веха. Игроки одной комнаты видят друг друга лягушками своего цвета с именами, ведущий даёт общий старт через шесть секунд по своим часам (уровень успевает загрузиться заново, и «3, 2, 1» идут поверх него), таблица собирает результаты. Комната берётся из `?room=` или `?party=` в адресе. Позиции идут через relay 20 раз в секунду; без relay игра одиночная с пометкой «без сети». Имя и цвет, занятые на meetup.pleion.dev/join/, приходят сами (`lib/registration.dart`).

Ассеты: нет. Готовый код: 6 файлов (вставить). Вживую: 17 вставок, 177 строк.

### Сеть в pubspec и в песочнице macOS

#### Шаг 1. вставка в `pubspec.yaml`

В `pubspec.yaml` найдите строку `flutter3d_post: ^1.0.0-rc.4` и вставьте после неё строки «+»:

```diff
   flutter3d_post: ^1.0.0-rc.4
 
+  # The room: the relay's party path, in a browser too.
+  flutter3d_net: ^1.0.0-rc.4
+
+  # The name taken on meetup.pleion.dev/join/, asked of the relay's host.
+  http: ^1.6.0
+
   vector_math: ^2.2.0
```

Новый вариант:

```yaml
  flutter3d_post: ^1.0.0-rc.4

  # The room: the relay's party path, in a browser too.
  flutter3d_net: ^1.0.0-rc.4

  # The name taken on meetup.pleion.dev/join/, asked of the relay's host.
  http: ^1.6.0

  vector_math: ^2.2.0
```

#### Шаг 2. Команда: пакет сети

Выполните в корне проекта:

```sh
flutter pub get
```

#### Шаг 3. вставка в `macos/Runner/DebugProfile.entitlements`

В `macos/Runner/DebugProfile.entitlements` найдите строку `<true/>` и вставьте после неё строки «+»:

```diff
 	<key>com.apple.security.network.server</key>
 	<true/>
+	<key>com.apple.security.network.client</key>
+	<true/>
 </dict>
 </plist>
```

Новый вариант:

```xml
	<key>com.apple.security.network.server</key>
	<true/>
	<key>com.apple.security.network.client</key>
	<true/>
</dict>
</plist>
```

#### Шаг 4. вставка в `macos/Runner/Release.entitlements`

В `macos/Runner/Release.entitlements` найдите строку `<true/>` и вставьте после неё строки «+»:

```diff
 	<key>com.apple.security.app-sandbox</key>
 	<true/>
+	<key>com.apple.security.network.client</key>
+	<true/>
 </dict>
 </plist>
```

Новый вариант:

```xml
	<key>com.apple.security.app-sandbox</key>
	<true/>
	<key>com.apple.security.network.client</key>
	<true/>
</dict>
</plist>
```

### Готовый код: протокол, комната, регистрация

#### Шаг 5. готовый код `lib/protocol.dart`

Создайте файл `lib/protocol.dart` и вставьте в него готовый код:

<details><summary>lib/protocol.dart · готовый код, 275 строк — сообщения комнаты и их байты</summary>

```dart
/// What the players of one room say to each other, as JSON objects whose
/// field t is the kind, and how a client reads the host's clock.
///
/// No network here: crowd.dart sends and hears these, a test reads them.
library;

import 'dart:convert';
import 'dart:math' as math;

/// How a player's run stands, as pos.s says it.
enum RunStand {
  /// Still going.
  running,

  /// Reached the exit.
  finished,

  /// Out of the round.
  out,
}

/// One message between the players of a room.
sealed class Message {
  const Message();

  /// The message's JSON object.
  Map<String, Object?> toJson();

  /// The message as text on the wire.
  String encode() => jsonEncode(toJson());

  /// Whether it must arrive: everything but positions and pings.
  bool get reliable => true;

  /// [text] read back, or null for anything this version does not know.
  static Message? decode(String text) {
    try {
      return fromJson(jsonDecode(text));
    } on FormatException {
      return null;
    }
  }

  /// [json] read back, or null.
  static Message? fromJson(Object? json) => switch (json) {
    {'t': 'pos', 'x': final num x, 'y': final num y, 'z': final num z} =>
      Pos(
        x.toDouble(),
        y.toDouble(),
        z.toDouble(),
        yaw: (json['yaw'] as num? ?? 0).toDouble(),
        stand: RunStand.values[((json['s'] as num?) ?? 0).toInt().clamp(0, 2)],
      ),
    {'t': 'hi', 'name': final String name} => Hi(
      name,
      color: (json['color'] as num? ?? 0).toInt(),
      host: json['host'] == true,
      token: json['token'] as String?,
    ),
    {'t': 'start', 'round': final num round, 'at': final num at} =>
      Start(round.toInt(), at.toInt()),
    {'t': 'res', 'round': final num round} => Res(
      round: round.toInt(),
      time: (json['time'] as num?)?.toDouble(),
      height: (json['height'] as num? ?? 0).toDouble(),
      coins: (json['coins'] as num? ?? 0).toInt(),
      out: json['out'] == true,
      name: json['name'] as String? ?? '',
    ),
    {'t': 'ping', 'c': final num c} => Ping(c.toInt()),
    {'t': 'pong', 'c': final num c, 'h': final num h} => Pong(
      c.toInt(),
      h.toInt(),
      to: (json['to'] as num?)?.toInt(),
    ),
    _ => null,
  };
}

/// Where a player is, twenty times a second. Unreliable: the next one is
/// already on its way.
final class Pos extends Message {
  /// At ([x], [y], [z]) facing [yaw], running as [stand].
  const Pos(this.x, this.y, this.z, {this.yaw = 0.0, this.stand = RunStand.running});

  /// The body's centre.
  final double x, y, z;

  /// Which way it faces, radians.
  final double yaw;

  /// How the run stands.
  final RunStand stand;

  @override
  bool get reliable => false;

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    't': 'pos',
    'x': _short(x),
    'y': _short(y),
    'z': _short(z),
    'yaw': _short(yaw),
    's': stand.index,
  };
}

/// Who a player is: on joining and every five seconds.
final class Hi extends Message {
  /// [name] in [color] (0xRRGGBB); [host] for the host's page.
  const Hi(this.name, {this.color = 0, this.host = false, this.token});

  /// The name over the player's head.
  final String name;

  /// The figure's colour.
  final int color;

  /// Whether this is the host, whose start the room follows.
  final bool host;

  /// The token of a name taken on /join/ (registration.dart): the relay
  /// writes that name and colour over these and drops the token, so
  /// nobody else hears it.
  final String? token;

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    't': 'hi',
    'name': name,
    'color': color,
    if (host) 'host': true,
    'token': ?token,
  };
}

/// The host's go: [round] starts at [at], milliseconds of the host's clock.
final class Start extends Message {
  /// The start of [round] at [at] on the host's clock.
  const Start(this.round, this.at);

  /// Which round.
  final int round;

  /// When, in milliseconds since the epoch, by the host's clock.
  final int at;

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    't': 'start',
    'round': round,
    'at': at,
  };
}

/// A player's result: sent once at the finish or the end, and again every
/// five seconds until the round is over.
final class Res extends Message {
  /// What [name] did in [round].
  const Res({
    required this.round,
    required this.height,
    required this.coins,
    this.time,
    this.out = false,
    this.name = '',
  });

  /// Which round.
  final int round;

  /// Seconds to the exit, or null for one who did not get there.
  final double? time;

  /// The highest the player got.
  final double height;

  /// Coins collected.
  final int coins;

  /// Whether the player is out of the round.
  final bool out;

  /// Who, as Hi said.
  final String name;

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    't': 'res',
    'round': round,
    'time': ?time,
    'height': _short(height),
    'coins': coins,
    'out': out,
    'name': name,
  };
}

/// A player asks the host the time: [c] is the asker's clock.
final class Ping extends Message {
  /// Sent at [c] by the sender's clock.
  const Ping(this.c);

  /// The sender's clock, milliseconds.
  final int c;

  @override
  bool get reliable => false;

  @override
  Map<String, Object?> toJson() => <String, Object?>{'t': 'ping', 'c': c};
}

/// The host's answer: [c] echoed, [h] the host's clock when it answered.
final class Pong extends Message {
  /// The answer to a ping sent at [c], given at [h], for slot [to].
  const Pong(this.c, this.h, {this.to});

  /// The asker's clock, echoed.
  final int c;

  /// The host's clock.
  final int h;

  /// The slot that asked; everybody hears the answer, only it reads it.
  final int? to;

  @override
  bool get reliable => false;

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    't': 'pong',
    'c': c,
    'h': h,
    'to': ?to,
  };
}

double _short(double v) => (v * 1000).roundToDouble() / 1000;

/// How far this client's clock is from the host's, from ping and pong.
///
/// Each exchange gives the host's clock at the middle of the round trip; the
/// one with the shortest trip is trusted. With no answer the offset is nought.
final class ClockSync {
  int _bestTrip = 1 << 62;
  int _offset = 0;
  int _samples = 0;

  /// The host's clock minus this one's, in milliseconds.
  int get offset => _offset;

  /// How many answers came back.
  int get samples => _samples;

  /// The shortest round trip seen, or null before any.
  int? get bestTrip => _samples == 0 ? null : _bestTrip;

  /// An answer [pong] heard at [receivedAt] by this client's clock.
  void hear(Pong pong, int receivedAt) {
    final trip = math.max(0, receivedAt - pong.c);
    _samples++;
    if (trip > _bestTrip) return;
    _bestTrip = trip;
    _offset = pong.h + trip ~/ 2 - receivedAt;
  }

  /// [hostMillis] on the host's clock, as this client's.
  int toLocal(int hostMillis) => hostMillis - _offset;

  /// [localMillis] on this client's clock, as the host's.
  int toHost(int localMillis) => localMillis + _offset;
}
```

</details>

#### Шаг 6. готовый код `lib/registration.dart`

Создайте файл `lib/registration.dart` и вставьте в него готовый код:

<details><summary>lib/registration.dart · готовый код, 78 строк — имя с meetup.pleion.dev/join/</summary>

```dart
/// The name a player took on meetup.pleion.dev/join/ before the talk.
///
/// The page keeps a token where this game's storage looks on the web
/// (localStorage, `flutter3d/splash_run/meetup-token`); the room asks the
/// relay's host whose it is and plays under that name and colour, and the
/// relay, shown the token, writes them over what the others hear. No token,
/// or no answer, is a guest, as before.
library;

import 'dart:convert';

import 'package:flutter3d_app/flutter3d_app.dart' show Storage, defaultStorage;
import 'package:http/http.dart' as http;

/// Where /join/ keeps the token, in the game's own storage.
const String tokenKey = 'meetup-token';

/// [name] in [color] (0xRRGGBB), registered under [token].
final class Registered {
  /// The registration [token] stands for.
  const Registered({
    required this.token,
    required this.name,
    required this.color,
  });

  /// What proves it to the relay.
  final String token;

  /// The name over the player's head.
  final String name;

  /// The figure's colour.
  final int color;

  /// [json], the relay's answer for [token] (`{name, color: "#RRGGBB"}`),
  /// or null for anything else.
  static Registered? fromJson(String token, Object? json) => switch (json) {
    {'name': final String name, 'color': final String color}
        when name.isNotEmpty && color.startsWith('#') =>
      switch (int.tryParse(color.substring(1), radix: 16)) {
        final int rgb => Registered(token: token, name: name, color: rgb),
        null => null,
      },
    _ => null,
  };
}

/// Where [relay] says whose [token] is: the same host, over https for wss.
Uri registrationAddress(Uri relay, String token) => relay.replace(
  scheme: relay.scheme == 'wss' ? 'https' : 'http',
  path: '/register/me',
  queryParameters: <String, String>{'token': token},
);

/// The registration whose token [storage] keeps, as [relay]'s host knows
/// it; null for a guest: no token, an unknown one, or no answer.
Future<Registered?> loadRegistration(
  Uri relay, {
  Storage? storage,
  http.Client? client,
}) async {
  final token = await (storage ?? defaultStorage('splash_run')).read(tokenKey);
  if (token == null || token.isEmpty) return null;
  final address = registrationAddress(relay, token);
  try {
    final answer = await (client?.get(address) ?? http.get(address)).timeout(
      const Duration(seconds: 5),
    );
    if (answer.statusCode != 200) return null;
    return Registered.fromJson(
      token,
      jsonDecode(utf8.decode(answer.bodyBytes)),
    );
  } on Object {
    return null;
  }
}
```

</details>

#### Шаг 7. готовый код `lib/crowd.dart`

Создайте файл `lib/crowd.dart` и вставьте в него готовый код:

<details><summary>lib/crowd.dart · готовый код, 865 строк — комната: пиры, аватары с именами, отсчёт, таблица, панель ведущего</summary>

```dart
/// The room: everybody playing on one code sees everybody else, starts when
/// the host says and ends up in one table.
///
/// Over the relay's party path (joinParty), which works in a browser through
/// a WebSocket. Nobody simulates anybody else: each client runs its own run
/// and says where it is twenty times a second and how it ended once. When the
/// relay is not there the game is a game for one, and the room is tried again
/// in the background with a growing pause.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter3d_game/flutter3d_game.dart';
import 'package:flutter3d_game_kit/ghost.dart';
import 'package:flutter3d_net/flutter3d_net.dart';
import 'package:vector_math/vector_math.dart' as vm;

import 'controls.dart';
import 'frog.dart';
import 'protocol.dart';
import 'registration.dart';

/// Where the relay is: the page's ?relay= over the build's relay define,
/// over a relay on this machine.
Uri relayAddress([Uri? page]) {
  const built = String.fromEnvironment(
    'relay',
    defaultValue: 'ws://127.0.0.1:8199/',
  );
  return Uri.parse((page ?? Uri.base).queryParameters['relay'] ?? built);
}

/// Whether this is the host's page: --dart-define=host=true, or ?host= with
/// the secret the build was given as hostKey.
bool isHost([Uri? page]) {
  if (const bool.fromEnvironment('host')) return true;
  const key = String.fromEnvironment('hostKey');
  return key.isNotEmpty && (page ?? Uri.base).queryParameters['host'] == key;
}

int _now() => DateTime.now().millisecondsSinceEpoch;

/// How the room stands.
enum Link {
  /// No relay: a game for one, retrying in the background.
  offline,

  /// Asking.
  connecting,

  /// In the room.
  online,
}

/// Somebody else in the room, as last heard.
final class Peer {
  /// The player in [slot] of shard [shard].
  Peer(this.shard, this.slot);

  /// Which of the room's shards, and which seat in it.
  final int shard;
  final int slot;

  /// What Hi said.
  String name = '';
  int color = 0xFFFFFF;
  bool host = false;

  /// How the run stands, and which way the runner faces, as the last pos
  /// said.
  RunStand stand = RunStand.running;
  double yaw = 0.0;

  /// When anything was last heard, by this client's clock.
  int heardAt = 0;

  final Vector3 _from = Vector3.zero();
  final Vector3 _to = Vector3.zero();
  int _fromAt = 0;
  int _toAt = 0;

  /// Whether a position has been heard at all.
  bool get placed => _toAt > 0;

  /// The player at [pos], heard at [at].
  void heard(Pos pos, int at) {
    if (_toAt == 0) {
      _from.setValues(pos.x, pos.y, pos.z);
      _fromAt = at - 50;
    } else {
      _from.setFrom(_to);
      _fromAt = _toAt;
    }
    _to.setValues(pos.x, pos.y, pos.z);
    _toAt = at;
    stand = pos.stand;
    yaw = pos.yaw;
  }

  /// Where to draw the player at [now]: a tenth of a second behind, between
  /// the last two positions heard, so it moves rather than jumps.
  void readAt(int now, Vector3 out) {
    final span = _toAt - _fromAt;
    final t = span <= 0 ? 1.0 : ((now - 100 - _fromAt) / span).clamp(0.0, 1.0);
    out
      ..setFrom(_from)
      ..scale(1.0 - t)
      ..addScaled(_to, t);
  }
}

/// One row of the room's table.
typedef RoomRow = ({String name, Res? result, bool me});

/// The room.
final class Crowd {
  /// [player] in their room on [relay], as the host when [host]; a room of
  /// [size] seats a shard, up to [shards] of them.
  Crowd({
    required this.player,
    Uri? relay,
    this.host = false,
    this.size = 32,
    this.shards = 4,
  }) : relay = relay ?? relayAddress();

  /// Who this is, and the room's code.
  final Player player;

  /// Where the relay is.
  final Uri relay;

  /// Whether this client is the host: it joins every shard and gives the
  /// start.
  final bool host;

  /// Seats a shard, and how many shards.
  final int size;
  final int shards;

  /// How the room stands.
  final ValueNotifier<Link> link = ValueNotifier<Link>(Link.offline);

  /// Bumped whenever somebody arrives, leaves or reports a result.
  final ValueNotifier<int> changes = ValueNotifier<int>(0);

  /// Everybody else, by shard and seat.
  final Map<(int, int), Peer> peers = <(int, int), Peer>{};

  /// The host's clock, as far as pings can tell.
  final ClockSync clock = ClockSync();

  /// The host's latest start.
  Start? start;

  /// Called when a round starts.
  void Function(Start start)? onStart;

  /// This round's results, by shard and seat; this client's under (-1, -1).
  final Map<(int, int), Res> results = <(int, int), Res>{};

  /// The code of the shard this client sits in, once seated.
  String? seatedIn;

  /// The name taken on meetup.pleion.dev/join/, once the relay's host has
  /// said whose the kept token is; null for a guest.
  Registered? registration;

  /// The name the others see: the registered one over the typed one.
  String get name => registration?.name ?? player.name;

  final List<({int shard, PartySeat seat})> _seats =
      <({int shard, PartySeat seat})>[];
  final List<Timer> _timers = <Timer>[];
  bool _closed = false;
  int _backoff = 1;
  int _lastPos = 0;
  int _lastHi = 0;
  int _pings = 0;
  Res? _mine;

  /// How many are playing: the others with a name, not counting the host,
  /// and this client unless it is the host.
  int get count =>
      peers.values.where((Peer it) => it.name.isNotEmpty && !it.host).length +
      (host ? 0 : 1);

  /// Starts trying the room, now and after every loss, in the background.
  void open() => _join().ignore();

  Future<void> _join() async {
    final room = player.room;
    if (_closed || room == null) return;
    link.value = Link.connecting;
    registration ??= await loadRegistration(relay);
    if (_closed) return;
    for (var shard = 1; shard <= shards; shard++) {
      final code = shard == 1 ? room : '$room-$shard';
      try {
        final seat = await joinParty(
          relay,
          code,
          size: size,
          timeout: const Duration(seconds: 5),
          onLeft: (int slot) => _left(shard, slot),
        );
        if (_closed) {
          seat.wire.close().ignore();
          return;
        }
        _seat(shard, seat);
        seatedIn ??= code;
        if (!host) break;
      } on Object catch (error) {
        // A full shard: the next one. Anything else: this shard is lost.
        if ('$error'.contains('already has')) continue;
        debugPrint('room $code: $error');
        if (!host) break;
      }
    }
    if (_seats.isEmpty) {
      link.value = Link.offline;
      _retry();
      return;
    }
    _backoff = 1;
    link.value = Link.online;
    _sayHi();
    if (!host) _ping();
  }

  void _retry() {
    final wait = _backoff;
    _backoff = math.min(_backoff * 2, 30);
    _timers.add(Timer(Duration(seconds: wait), () => _join().ignore()));
  }

  void _seat(int shard, PartySeat seat) {
    _seats.add((shard: shard, seat: seat));
    seat.wire.listenFrom((PeerMessage heard) {
      final message = Message.fromJson(heard.message);
      if (message != null) _hear(shard, heard.from, message);
    });
    seat.socket.closed.then((String? _) {
      _seats.removeWhere((it) => identical(it.seat, seat));
      peers.removeWhere(((int, int) key, Peer _) => key.$1 == shard);
      changes.value++;
      if (_seats.isEmpty && !_closed) {
        link.value = Link.offline;
        seatedIn = null;
        _retry();
      }
    }).ignore();
  }

  void _left(int shard, int slot) {
    if (peers.remove((shard, slot)) != null) changes.value++;
  }

  void _hear(int shard, int from, Message message) {
    final now = _now();
    final key = (shard, from);
    final peer = peers[key] ??= Peer(shard, from);
    peer.heardAt = now;
    switch (message) {
      case Pos():
        peer.heard(message, now);
      case Hi(:final name, :final color, host: final isHost):
        final fresh = peer.name.isEmpty;
        peer
          ..name = name
          ..color = color
          ..host = isHost;
        // Somebody new is answered at once, not in up to five seconds: so
        // the counts agree, and a latecomer hears of the round that is on.
        if (fresh) {
          changes.value++;
          _sayHi();
        }
      case Start():
        if ((start?.round ?? -1) < message.round) {
          start = message;
          results.clear();
          _mine = null;
          changes.value++;
          onStart?.call(message);
        }
      case Res():
        if (message.round == (start?.round ?? 0)) {
          results[key] = message;
          changes.value++;
        }
      case Ping(:final c):
        if (host) _send(Pong(c, _now(), to: from));
      case Pong(:final to):
        if (to == _slot(shard)) clock.hear(message, now);
    }
  }

  int? _slot(int shard) {
    for (final it in _seats) {
      if (it.shard == shard) return it.seat.slot;
    }
    return null;
  }

  void _send(Message message) {
    for (final it in _seats) {
      it.seat.wire.send(
        PeerSend(message: message.toJson(), reliable: message.reliable),
      );
    }
  }

  void _sayHi() {
    _lastHi = _now();
    _send(
      Hi(
        name,
        color: registration?.color ?? _colorOf(player.name),
        host: host,
        token: registration?.token,
      ),
    );
    // A latecomer learns of the round that is on, and watches it.
    if (host && start != null) _send(start!);
    if (_mine case final Res mine) _send(mine);
  }

  void _ping() {
    if (_pings >= 3 || _closed) return;
    _pings++;
    _send(Ping(_now()));
    _timers.add(Timer(const Duration(milliseconds: 400), _ping));
  }

  /// Once a frame: where this player is, twenty times a second; who they
  /// are every five seconds; and the ones not heard for five seconds gone.
  void tick(Vector3 at, double yaw, RunStand stand) {
    if (link.value != Link.online) return;
    final now = _now();
    if (now - _lastPos >= 50) {
      _lastPos = now;
      _send(Pos(at.x, at.y, at.z, yaw: yaw, stand: stand));
    }
    if (now - _lastHi >= 5000) _sayHi();
    final before = peers.length;
    peers.removeWhere((_, Peer peer) => now - peer.heardAt > 5000);
    if (peers.length != before) changes.value++;
  }

  /// This player's result for the round, said now and every five seconds.
  void report(Res result) {
    _mine = result;
    results[(-1, -1)] = result;
    changes.value++;
    _send(result);
  }

  /// The host's start: six seconds from now, said three times. Every client
  /// loads the level again on it, and the three, two, one of the last three
  /// seconds are shown over the level loaded, not over a black screen.
  void go() {
    final round = (start?.round ?? 0) + 1;
    final starting = Start(round, _now() + 6000);
    start = starting;
    results.clear();
    _mine = null;
    changes.value++;
    for (var i = 0; i < 3; i++) {
      _timers.add(
        Timer(Duration(milliseconds: 300 * i), () => _send(starting)),
      );
    }
    onStart?.call(starting);
  }

  /// When the round starts by this client's clock, or null for none.
  int? get startsAt => switch (start) {
    null => null,
    final Start s => clock.toLocal(s.at),
  };

  /// Everybody, best first: finishers by time, then by height, then the
  /// ones with nothing yet.
  List<RoomRow> table() {
    final rows = <RoomRow>[
      if (!host) (name: name, result: results[(-1, -1)], me: true),
      for (final MapEntry(:key, value: peer) in peers.entries)
        if (peer.name.isNotEmpty && !peer.host)
          (name: peer.name, result: results[key], me: false),
    ];
    int rank(RoomRow a, RoomRow b) {
      final ra = a.result;
      final rb = b.result;
      if (ra == null || rb == null) {
        return (ra == null ? 1 : 0) - (rb == null ? 1 : 0);
      }
      final ta = ra.out ? null : ra.time;
      final tb = rb.out ? null : rb.time;
      if (ta != null && tb != null) return ta.compareTo(tb);
      if (ta != null) return -1;
      if (tb != null) return 1;
      return rb.height.compareTo(ra.height);
    }

    return rows..sort(rank);
  }

  /// Lets the room go.
  void close() {
    _closed = true;
    for (final timer in _timers) {
      timer.cancel();
    }
    for (final it in _seats) {
      it.seat.wire.close().ignore();
      it.seat.socket.close().ignore();
    }
    _seats.clear();
    link.dispose();
    changes.dispose();
  }

  static int _colorOf(String name) {
    const palette = <int>[
      0x4FC3F7, 0xFFB74D, 0x81C784, 0xE57373, 0xBA68C8, 0xFFF176,
      0x4DB6AC, 0xF06292, 0x9575CD, 0xAED581, 0xFF8A65, 0x90A4AE,
    ];
    return palette[name.hashCode.abs() % palette.length];
  }
}

/// The others, drawn: a frog each, the model this player runs as, in the
/// colour that player took; a translucent box until the model is in, and
/// for good if it never comes.
final class CrowdAvatars {
  /// The others of [crowd], runners [size] across, in [scene] on [device].
  CrowdAvatars(this.crowd, this.scene, this._device, this._size) {
    _load().ignore();
  }

  /// Whose players.
  final Crowd crowd;

  /// Where they are drawn.
  final Scene scene;

  final GraphicsDevice _device;
  final Vector3 _size;
  late final _mesh = SharedMeshes(_device).box(_size);
  final Map<Peer, _Avatar> _nodes = <Peer, _Avatar>{};
  final Vector3 _at = Vector3.zero();
  ModelAsset? _frog;
  int _last = 0;

  Future<void> _load() async {
    try {
      _frog = await ModelAsset.fromDocument(
        await loadModelByPath(frogModel),
        device: _device,
        name: frogModel,
      );
    } on Object catch (error) {
      debugPrint('crowd: no frog for the others, boxes stay ($error)');
    }
  }

  /// Moves everybody to where they are, adding and removing frogs as
  /// players come and go; a box becomes a frog once the model is in.
  void frame() {
    final now = _now();
    final dt = _last == 0 ? 0.0 : (now - _last) / 1000.0;
    _last = now;
    for (final peer in crowd.peers.values) {
      if (!peer.placed || peer.host) continue;
      var avatar = _nodes[peer];
      if (avatar == null || (avatar.frog == null && _frog != null)) {
        avatar?.remove();
        avatar = _nodes[peer] = _make(peer);
      }
      peer.readAt(now, _at);
      avatar.place(_at, peer.yaw, dt);
    }
    _nodes.removeWhere((Peer peer, _Avatar avatar) {
      // Gone, or heard to be the host only after its first position.
      if (crowd.peers[(peer.shard, peer.slot)] == peer && !peer.host) {
        return false;
      }
      avatar.remove();
      return true;
    });
  }

  _Avatar _make(Peer peer) {
    final r = ((peer.color >> 16) & 0xFF) / 255.0;
    final g = ((peer.color >> 8) & 0xFF) / 255.0;
    final b = (peer.color & 0xFF) / 255.0;
    if (_frog case final ModelAsset asset) {
      // Materials of its own, so the tint is this frog's and nobody else's.
      final frog = asset.instantiate(
        scene,
        name: 'peer ${peer.name}',
        shareMaterials: false,
      );
      for (final mesh in frog.meshes) {
        mesh.material.baseColor = LinearColor.fromSrgb(r, g, b);
      }
      return _Avatar.frog(frog, _size.y / 2 + asset.localBounds.min.y);
    }
    final look = Ghost.look(alpha: 0.45)
      ..baseColor = LinearColor.fromSrgb(r, g, b, 0.45);
    final node = MeshNode(_mesh, look, name: 'peer ${peer.name}');
    scene.add(node);
    return _Avatar.box(node);
  }

  /// The names to draw, nearest [most] first: where each head is in the
  /// picture, through [eye] into a view of [view].
  List<({String name, Offset at})> labels(
    CameraNode eye,
    Size view, {
    int most = 12,
  }) {
    if (view.isEmpty) return const <({String name, Offset at})>[];
    final now = _now();
    final from = eye.readScenePosition();
    final project = eye.viewProjection(view.width / view.height);
    final near = <({String name, Vector3 head, double d})>[
      for (final peer in _nodes.keys)
        if (peer.name.isNotEmpty)
          () {
            final head = Vector3.zero();
            peer.readAt(now, head);
            head.y += 1.3;
            return (name: peer.name, head: head, d: head.distanceTo(from));
          }(),
    ]..sort((a, b) => a.d.compareTo(b.d));
    final placed = <({String name, Offset at})>[];
    for (final it in near.take(most)) {
      if (_onScreen(project, it.head, view) case final Offset seen) {
        // Names that would sit on one another go up a line each: two
        // players at the start are not "АБоба".
        var at = seen;
        while (placed.any(
          (p) => (p.at.dx - at.dx).abs() < 90 && (p.at.dy - at.dy).abs() < 16,
        )) {
          at = at.translate(0.0, -16.0);
        }
        placed.add((name: it.name, at: at));
      }
    }
    return placed;
  }

  static Offset? _onScreen(vm.Matrix4 project, Vector3 point, Size view) {
    final clip = project.transform(vm.Vector4(point.x, point.y, point.z, 1.0));
    if (clip.w <= 0.0) return null;
    final x = clip.x / clip.w;
    final y = clip.y / clip.w;
    if (x.abs() > 1.1 || y.abs() > 1.1) return null;
    return Offset((x * 0.5 + 0.5) * view.width, (0.5 - y * 0.5) * view.height);
  }
}

/// One of the others in the scene: a frog playing the clip its speed
/// asks for, or a box until there is a frog.
final class _Avatar {
  _Avatar.box(this.node) : frog = null, lift = 0.0, _arms = null;

  _Avatar.frog(ModelInstance this.frog, this.lift)
    : node = frog.root,
      _arms = switch (frog.player) {
        null => null,
        final AnimationPlayer clips => armsDown(frog, clips),
      };

  /// What is moved.
  final SceneNode node;

  /// The frog, or null for a box.
  final ModelInstance? frog;

  /// How far under the body's centre the model's origin goes.
  final double lift;

  final Vector3 _was = Vector3.zero();
  final AnimationLayer? _arms;
  bool _seen = false;
  String? _playing;

  /// At [at], facing [yaw], [dt] seconds after the last place.
  void place(Vector3 at, double yaw, double dt) {
    node
      ..setPosition(at.x, at.y - lift, at.z)
      ..setRotation(Quaternion.axisAngle(Vector3(0.0, 1.0, 0.0), yaw));
    final clips = frog?.player;
    if (clips != null && dt > 0.0) {
      final dx = at.x - _was.x;
      final dz = at.z - _was.z;
      final speed = _seen ? math.sqrt(dx * dx + dz * dz) / dt : 0.0;
      final wanted = speed > 3.5 ? 'Run' : (speed > 0.4 ? 'Walk' : 'Idle');
      if (wanted != _playing) {
        clips.crossFadeToNamed(wanted, fade: const Duration(milliseconds: 160));
        _playing = wanted;
        _arms?.fadeTo(wanted == 'Idle' ? 1.0 : 0.0);
      }
      clips.advance(dt);
    }
    _was.setFrom(at);
    _seen = true;
  }

  /// Takes it out of the scene.
  void remove() {
    final frog = this.frog;
    if (frog != null) {
      frog.removeFromScene();
    } else {
      node.removeFromParent();
    }
  }
}

/// The names over the others' heads, painted in one pass.
class NamesPainter extends CustomPainter {
  /// Paints [labels], again whenever [repaint] fires.
  NamesPainter(this.labels, {super.repaint});

  /// What to paint, as the last frame worked it out.
  final List<({String name, Offset at})> Function() labels;

  @override
  void paint(Canvas canvas, Size size) {
    for (final label in labels()) {
      final text = TextPainter(
        text: TextSpan(
          text: label.name,
          style: const TextStyle(
            color: Color(0xFFFFFFFF),
            fontSize: 13,
            fontWeight: FontWeight.w600,
            shadows: <Shadow>[Shadow(blurRadius: 3)],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(canvas, label.at - Offset(text.width / 2, text.height));
    }
  }

  @override
  bool shouldRepaint(NamesPainter oldDelegate) => true;
}

/// The corner of the screen that says how the room stands.
class RoomBadge extends StatelessWidget {
  /// The badge for [crowd].
  const RoomBadge({super.key, required this.crowd});

  /// Whose room.
  final Crowd crowd;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge(<Listenable>[crowd.link, crowd.changes]),
    builder: (BuildContext context, _) => Align(
      alignment: Alignment.topLeft,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: switch (crowd.link.value) {
          // Lost is said loudly: the result will not reach the table.
          Link.offline => const Text(
            'без сети',
            style: TextStyle(
              color: Color(0xFFFF6E6E),
              fontSize: 18,
              fontWeight: FontWeight.w700,
              shadows: <Shadow>[Shadow(blurRadius: 4)],
            ),
          ),
          Link.connecting => const Text(
            'подключаемся…',
            style: TextStyle(color: Color(0xFFF2E9D0), fontSize: 15),
          ),
          Link.online => Text(
            'комната ${crowd.seatedIn ?? ''} · игроков ${crowd.count}',
            style: const TextStyle(
              color: Color(0xFFF2E9D0),
              fontSize: 15,
              shadows: <Shadow>[Shadow(blurRadius: 4)],
            ),
          ),
        },
      ),
    ),
  );
}

/// The room's table, small in a corner for a player and large for the
/// host's projector.
class RoomTable extends StatelessWidget {
  /// [crowd]'s table, [large] for the host.
  const RoomTable({super.key, required this.crowd, this.large = false});

  /// Whose table.
  final Crowd crowd;

  /// Big enough for a projector.
  final bool large;

  static String _result(Res? result) => switch (result) {
    null => '…',
    Res(out: true, :final height) => 'выбыл, ${height.toStringAsFixed(1)} м',
    Res(time: final double time) => '${time.toStringAsFixed(1)} с',
    Res(:final height) => '${height.toStringAsFixed(1)} м',
  };

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: crowd.changes,
    builder: (BuildContext context, _) {
      final rows = crowd.table();
      if (rows.isEmpty) return const SizedBox.shrink();
      final size = large ? 22.0 : 13.0;
      return Container(
        padding: const EdgeInsets.all(10),
        color: const Color(0xB0101216),
        constraints: BoxConstraints(maxWidth: large ? 520 : 220),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (final (index, row) in rows.take(large ? 16 : 6).indexed)
              Row(
                children: <Widget>[
                  SizedBox(
                    width: size * 2,
                    child: Text(
                      (index + 1).toString(),
                      style: TextStyle(color: const Color(0xFF9AA4B2), fontSize: size),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      row.name,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: row.me ? const Color(0xFFFFD54F) : const Color(0xFFF2E9D0),
                        fontSize: size,
                      ),
                    ),
                  ),
                  Text(
                    _result(row.result),
                    style: TextStyle(color: const Color(0xFFF2E9D0), fontSize: size),
                  ),
                ],
              ),
          ],
        ),
      );
    },
  );
}

/// 3, 2, 1 until [startsAt], by this client's clock; nothing after.
class Countdown extends StatefulWidget {
  /// A countdown to [startsAt], milliseconds since the epoch.
  const Countdown({super.key, required this.startsAt});

  /// When the round starts.
  final int startsAt;

  @override
  State<Countdown> createState() => _CountdownState();
}

class _CountdownState extends State<Countdown> {
  late final Timer _timer = Timer.periodic(
    const Duration(milliseconds: 100),
    (_) => setState(() {}),
  );

  @override
  void initState() {
    super.initState();
    _timer.isActive;
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left = widget.startsAt - _now();
    // Before the last three seconds the level is still loading again.
    if (left <= -700 || left > 3000) return const SizedBox.shrink();
    final shown = left <= 0 ? 'Старт!' : (left / 1000).ceil().toString();
    return IgnorePointer(
      child: Center(
        child: Text(
          shown,
          style: const TextStyle(
            color: Color(0xFFFFFFFF),
            fontSize: 96,
            fontWeight: FontWeight.w800,
            shadows: <Shadow>[Shadow(blurRadius: 12)],
          ),
        ),
      ),
    );
  }
}

/// What only the host sees: the start, how many are in, the table for the
/// projector.
class HostPanel extends StatelessWidget {
  /// The panel over [crowd].
  const HostPanel({super.key, required this.crowd});

  /// The host's room.
  final Crowd crowd;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: crowd.changes,
    builder: (BuildContext context, _) {
      return Align(
        alignment: Alignment.topRight,
        child: Container(
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xD0101216),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              FilledButton(
                key: const Key('start'),
                onPressed: crowd.go,
                child: const Text('Старт'),
              ),
              const SizedBox(height: 8),
              Text(
                'игроков: ${crowd.count}',
                style: const TextStyle(color: Color(0xFFF2E9D0), fontSize: 22),
              ),
              const SizedBox(height: 8),
              RoomTable(crowd: crowd, large: true),
            ],
          ),
        ),
      );
    },
  );
}
```

</details>

#### Шаг 8. готовый код `tool/bots.dart`

Создайте файл `tool/bots.dart` и вставьте в него готовый код:

<details><summary>tool/bots.dart · готовый код, 68 строк — боты для нагрузки на relay</summary>

```dart
/// Bots for the load check: N clients in one room on a relay, each running in
/// a circle and saying where it is twenty times a second.
///
///     dart run tool/bots.dart [count] [relay] [room] [seconds]
///     dart run tool/bots.dart 30 ws://127.0.0.1:8199/ MEETUP 300
///
/// Each says hi every five seconds, as a player does; a bot whose socket
/// closes is reported, and the run ends with how many stayed connected.
library;

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter3d_net/flutter3d_net.dart';
import 'package:platformer/protocol.dart';

Future<void> main(List<String> args) async {
  final count = args.isNotEmpty ? int.parse(args[0]) : 30;
  final relay = Uri.parse(args.length > 1 ? args[1] : 'ws://127.0.0.1:8199/');
  final room = args.length > 2 ? args[2] : 'MEETUP';
  final seconds = args.length > 3 ? int.parse(args[3]) : 300;

  final seats = <PartySeat>[];
  var lost = 0;
  var closing = false;
  var heard = 0;
  for (var i = 0; i < count; i++) {
    final seat = await joinParty(relay, room, size: 32);
    seat.wire.listen((_) => heard++);
    seat.socket.closed.then((String? why) {
      if (closing) return;
      lost++;
      stderr.writeln('bot $i lost: $why');
    }).ignore();
    seats.add(seat);
  }
  stdout.writeln('$count bots in $room on $relay, for $seconds s');

  final started = DateTime.now();
  var tick = 0;
  final timer = Timer.periodic(const Duration(milliseconds: 50), (_) {
    tick++;
    final t = DateTime.now().difference(started).inMilliseconds / 1000.0;
    for (final (i, seat) in seats.indexed) {
      final angle = t * 0.6 + i * 2 * math.pi / count;
      final pos = Pos(
        math.sin(angle) * 5.0,
        0.9,
        8.0 + math.cos(angle) * 5.0,
        yaw: angle + math.pi / 2,
      );
      seat.wire.send(PeerSend(message: pos.toJson(), reliable: false));
      if (tick % 100 == i % 100) {
        seat.wire.send(PeerSend(message: Hi('бот $i', color: 0x90A4AE).toJson()));
      }
    }
  });
  await Future<void>.delayed(Duration(seconds: seconds));
  timer.cancel();
  final stayed = count - lost;
  stdout.writeln('done: $stayed of $count still connected, $heard heard');
  closing = true;
  for (final seat in seats) {
    await seat.socket.close();
  }
  exit(stayed == count ? 0 : 1);
}
```

</details>

### Код игры: `lib/game.dart`

Игра в комнате: перезапуск слушает ведущего, бег ждёт общего старта, позиции уходят в комнату, аватары и имена других игроков.

#### Шаг 9. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `import 'controls.dart';` и вставьте после неё строки «+»:

```diff
 import 'camera.dart';
 import 'controls.dart';
+import 'crowd.dart';
 import 'frog.dart';
 import 'juice.dart';
 import 'looks.dart';
 import 'props.dart';
+import 'protocol.dart';
 import 'scenery.dart';
 
```

Новый вариант:

```dart
import 'camera.dart';
import 'controls.dart';
import 'crowd.dart';
import 'frog.dart';
import 'juice.dart';
import 'looks.dart';
import 'props.dart';
import 'protocol.dart';
import 'scenery.dart';

```

#### Шаг 10. замена в `lib/game.dart`

В `lib/game.dart` найдите строку `class RestartableGame extends StatefulWidget {` и ниже замените строки «-» строками «+»:

```diff
 /// new state, so the level, the runner, the coins and the clock are all new.
 class RestartableGame extends StatefulWidget {
-  /// The game [player] plays, restartable.
-  const RestartableGame({super.key, required this.player});
+  /// The game [player] plays, restartable, in [crowd]'s room when given.
+  const RestartableGame({super.key, required this.player, this.crowd});
 
   /// Who plays.
   final Player player;
 
+  /// The room, when the player is in one.
+  final Crowd? crowd;
+
   @override
   State<RestartableGame> createState() => _RestartableGameState();
```

Новый вариант:

```dart
/// new state, so the level, the runner, the coins and the clock are all new.
class RestartableGame extends StatefulWidget {
  /// The game [player] plays, restartable, in [crowd]'s room when given.
  const RestartableGame({super.key, required this.player, this.crowd});

  /// Who plays.
  final Player player;

  /// The room, when the player is in one.
  final Crowd? crowd;

  @override
  State<RestartableGame> createState() => _RestartableGameState();
```

#### Шаг 11. замена в `lib/game.dart`

В `lib/game.dart` найдите строку `int _round = 0;` и ниже замените строки «-» строками «+»:

```diff
 class _RestartableGameState extends State<RestartableGame> {
   int _round = 0;
+  int? _startsAt;
+  bool _watching = false;
+
+  @override
+  void initState() {
+    super.initState();
+    widget.crowd
+      ?..onStart = _onStart
+      ..open();
+  }
+
+  /// The host started a round: everybody to the start, with a countdown to
+  /// the same moment; a latecomer watches this one.
+  void _onStart(Start start) {
+    final at = widget.crowd!.clock.toLocal(start.at);
+    setState(() {
+      _startsAt = at;
+      _watching = DateTime.now().millisecondsSinceEpoch - at > 1000;
+      _round++;
+    });
+  }
+
+  @override
+  void dispose() {
+    widget.crowd?.close();
+    super.dispose();
+  }
 
   @override
   Widget build(BuildContext context) => GameScreen(
     key: ValueKey<int>(_round),
     player: widget.player,
-    onRestart: () => setState(() => _round++),
+    crowd: widget.crowd,
+    startsAt: _startsAt,
+    watching: _watching,
+    onRestart: () => setState(() {
+      _round++;
+      _startsAt = null;
+      _watching = false;
+    }),
   );
 }
```

Новый вариант:

```dart
class _RestartableGameState extends State<RestartableGame> {
  int _round = 0;
  int? _startsAt;
  bool _watching = false;

  @override
  void initState() {
    super.initState();
    widget.crowd
      ?..onStart = _onStart
      ..open();
  }

  /// The host started a round: everybody to the start, with a countdown to
  /// the same moment; a latecomer watches this one.
  void _onStart(Start start) {
    final at = widget.crowd!.clock.toLocal(start.at);
    setState(() {
      _startsAt = at;
      _watching = DateTime.now().millisecondsSinceEpoch - at > 1000;
      _round++;
    });
  }

  @override
  void dispose() {
    widget.crowd?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GameScreen(
    key: ValueKey<int>(_round),
    player: widget.player,
    crowd: widget.crowd,
    startsAt: _startsAt,
    watching: _watching,
    onRestart: () => setState(() {
      _round++;
      _startsAt = null;
      _watching = false;
    }),
  );
}
```

#### Шаг 12. замена в `lib/game.dart`

В `lib/game.dart` найдите строку `/// The screen for [player]; it loads [levelAsset] itself.` и ниже замените строки «-» строками «+»:

```diff
 class GameScreen extends StatefulWidget {
   /// The screen for [player]; it loads [levelAsset] itself.
-  const GameScreen({super.key, required this.player, this.onRestart});
+  const GameScreen({
+    super.key,
+    required this.player,
+    this.onRestart,
+    this.crowd,
+    this.startsAt,
+    this.watching = false,
+  });
+
+  /// The room, or null alone.
+  final Crowd? crowd;
+
+  /// When the round starts by this clock; null starts at once.
+  final int? startsAt;
+
+  /// Whether this round is only watched: it was under way on arrival.
+  final bool watching;
 
   /// Who plays.
```

Новый вариант:

```dart
class GameScreen extends StatefulWidget {
  /// The screen for [player]; it loads [levelAsset] itself.
  const GameScreen({
    super.key,
    required this.player,
    this.onRestart,
    this.crowd,
    this.startsAt,
    this.watching = false,
  });

  /// The room, or null alone.
  final Crowd? crowd;

  /// When the round starts by this clock; null starts at once.
  final int? startsAt;

  /// Whether this round is only watched: it was under way on arrival.
  final bool watching;

  /// Who plays.
```

#### Шаг 13. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `late bool _touch = touchFirst();` и вставьте после неё строки «+»:

```diff
   late bool _touch = touchFirst();
 
+  CrowdAvatars? _avatars;
+  Size _view = Size.zero;
+  List<({String name, Offset at})> _labels = const <({String name, Offset at})>[];
+  final ValueNotifier<int> _labelsMoved = ValueNotifier<int>(0);
+  bool _started = false;
+  bool _reported = false;
+
   StagedLevel? _level;
   FollowCamera? _follow;
```

Новый вариант:

```dart
  late bool _touch = touchFirst();

  CrowdAvatars? _avatars;
  Size _view = Size.zero;
  List<({String name, Offset at})> _labels = const <({String name, Offset at})>[];
  final ValueNotifier<int> _labelsMoved = ValueNotifier<int>(0);
  bool _started = false;
  bool _reported = false;

  StagedLevel? _level;
  FollowCamera? _follow;
```

#### Шаг 14. замена в `lib/game.dart`

В `lib/game.dart` найдите строку `engine.scene = level.loaded.scene;` и ниже замените строки «-» строками «+»:

```diff
 
       engine.scene = level.loaded.scene;
-      _platformer.simulation = level.run.sim;
+      // In a room the run waits for the host's start; a latecomer watches.
+      if (widget.startsAt == null) _platformer.simulation = level.run.sim;
+      if (widget.crowd case final Crowd crowd) {
+        _avatars = CrowdAvatars(
+          crowd,
+          level.loaded.scene,
+          engine.device,
+          runner.body.halfExtents * 2.0,
+        );
+      }
       engine.loop
         ..onStepEnd((_) => _drawnAt.push(runner.body.position))
```

Новый вариант:

```dart

      engine.scene = level.loaded.scene;
      // In a room the run waits for the host's start; a latecomer watches.
      if (widget.startsAt == null) _platformer.simulation = level.run.sim;
      if (widget.crowd case final Crowd crowd) {
        _avatars = CrowdAvatars(
          crowd,
          level.loaded.scene,
          engine.device,
          runner.body.halfExtents * 2.0,
        );
      }
      engine.loop
        ..onStepEnd((_) => _drawnAt.push(runner.body.position))
```

#### Шаг 15. замена в `lib/game.dart`

В `lib/game.dart` найдите строку `..addSystem('parkour.scene', LoopPhase.render, _frameScene)` и ниже замените строки «-» строками «+»:

```diff
         )
         ..addSystem('parkour.scene', LoopPhase.render, _frameScene)
-        ..addSystem('parkour.hud', LoopPhase.ui, _frameHud);
+        ..addSystem('parkour.hud', LoopPhase.ui, _frameHud)
+        ..addSystem('parkour.crowd', LoopPhase.ui, _frameCrowd);
     }
     _status.value = status;
```

Новый вариант:

```dart
        )
        ..addSystem('parkour.scene', LoopPhase.render, _frameScene)
        ..addSystem('parkour.hud', LoopPhase.ui, _frameHud)
        ..addSystem('parkour.crowd', LoopPhase.ui, _frameCrowd);
    }
    _status.value = status;
```

#### Шаг 16. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `/// R starts the run again; everything else is the keyboard's.` и вставьте перед ней строки «+»:

```diff
   }
 
+  /// Once a frame in a room: the start when it comes, where this player is,
+  /// the result once, and the others drawn where they are.
+  void _frameCrowd(LoopContext _) {
+    final level = _level;
+    final crowd = widget.crowd;
+    if (level == null || crowd == null) return;
+    final run = level.run;
+    final startsAt = widget.startsAt;
+    if (startsAt != null &&
+        !_started &&
+        !widget.watching &&
+        DateTime.now().millisecondsSinceEpoch >= startsAt) {
+      _started = true;
+      _platformer.simulation = run.sim;
+    }
+    final finished = run.sim.state == RunState.finished;
+    crowd.tick(
+      run.runner.position,
+      run.runner.yaw,
+      finished ? RunStand.finished : RunStand.running,
+    );
+    if (finished && !_reported && !widget.watching) {
+      _reported = true;
+      crowd.report(
+        Res(
+          round: crowd.start?.round ?? 0,
+          time: run.sim.elapsedSeconds,
+          height: run.runner.position.y,
+          coins: run.runner.purse['coin'],
+          name: widget.player.name,
+        ),
+      );
+    }
+    final avatars = _avatars;
+    if (avatars == null) return;
+    avatars.frame();
+    _labels = avatars.labels(_eye, _view);
+    _labelsMoved.value++;
+  }
+
+  /// This player's place in the room's table, or null alone.
+  String? _place() {
+    final rows = widget.crowd?.table();
+    if (rows == null) return null;
+    final at = rows.indexWhere((RoomRow row) => row.me);
+    return at < 0 ? null : 'место ${at + 1} из ${rows.length}';
+  }
+
   /// R starts the run again; everything else is the keyboard's.
   KeyEventResult _onKey(KeyEvent event) {
```

Новый вариант:

```dart
  }

  /// Once a frame in a room: the start when it comes, where this player is,
  /// the result once, and the others drawn where they are.
  void _frameCrowd(LoopContext _) {
    final level = _level;
    final crowd = widget.crowd;
    if (level == null || crowd == null) return;
    final run = level.run;
    final startsAt = widget.startsAt;
    if (startsAt != null &&
        !_started &&
        !widget.watching &&
        DateTime.now().millisecondsSinceEpoch >= startsAt) {
      _started = true;
      _platformer.simulation = run.sim;
    }
    final finished = run.sim.state == RunState.finished;
    crowd.tick(
      run.runner.position,
      run.runner.yaw,
      finished ? RunStand.finished : RunStand.running,
    );
    if (finished && !_reported && !widget.watching) {
      _reported = true;
      crowd.report(
        Res(
          round: crowd.start?.round ?? 0,
          time: run.sim.elapsedSeconds,
          height: run.runner.position.y,
          coins: run.runner.purse['coin'],
          name: widget.player.name,
        ),
      );
    }
    final avatars = _avatars;
    if (avatars == null) return;
    avatars.frame();
    _labels = avatars.labels(_eye, _view);
    _labelsMoved.value++;
  }

  /// This player's place in the room's table, or null alone.
  String? _place() {
    final rows = widget.crowd?.table();
    if (rows == null) return null;
    final at = rows.indexWhere((RoomRow row) => row.me);
    return at < 0 ? null : 'место ${at + 1} из ${rows.length}';
  }

  /// R starts the run again; everything else is the keyboard's.
  KeyEventResult _onKey(KeyEvent event) {
```

#### Шаг 17. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `_finish.dispose();` и вставьте после неё строки «+»:

```diff
     _hud.dispose();
     _finish.dispose();
+    _labelsMoved.dispose();
     super.dispose();
   }
```

Новый вариант:

```dart
    _hud.dispose();
    _finish.dispose();
    _labelsMoved.dispose();
    super.dispose();
  }
```

#### Шаг 18. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `_juice.readMotion(context);` и вставьте после неё строки «+»:

```diff
   Widget build(BuildContext context) {
     _juice.readMotion(context);
+    _view = MediaQuery.sizeOf(context);
     final upright =
         _touch && MediaQuery.orientationOf(context) == Orientation.portrait;
```

Новый вариант:

```dart
  Widget build(BuildContext context) {
    _juice.readMotion(context);
    _view = MediaQuery.sizeOf(context);
    final upright =
        _touch && MediaQuery.orientationOf(context) == Orientation.portrait;
```

#### Шаг 19. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `ValueListenableBuilder<RunStatus<StagedLevel>>(` и вставьте перед ней строки «+»:

```diff
             ),
           ),
+          if (widget.crowd case final Crowd crowd) ...<Widget>[
+            IgnorePointer(
+              child: CustomPaint(
+                painter: NamesPainter(() => _labels, repaint: _labelsMoved),
+              ),
+            ),
+            RoomBadge(crowd: crowd),
+            if (crowd.host)
+              HostPanel(crowd: crowd)
+            else
+              Align(
+                alignment: Alignment.topRight,
+                child: Padding(
+                  padding: const EdgeInsets.all(12),
+                  child: RoomTable(crowd: crowd),
+                ),
+              ),
+            if (widget.startsAt case final int at when !widget.watching)
+              Countdown(startsAt: at),
+            if (widget.watching)
+              const Align(
+                alignment: Alignment.bottomCenter,
+                child: Padding(
+                  padding: EdgeInsets.all(24),
+                  child: Text(
+                    'Раунд уже идёт: вы смотрите, играете со следующего старта',
+                    style: TextStyle(color: Color(0xFFF2E9D0), fontSize: 18),
+                  ),
+                ),
+              ),
+          ],
           ValueListenableBuilder<RunStatus<StagedLevel>>(
             valueListenable: _status,
```

Новый вариант:

```dart
            ),
          ),
          if (widget.crowd case final Crowd crowd) ...<Widget>[
            IgnorePointer(
              child: CustomPaint(
                painter: NamesPainter(() => _labels, repaint: _labelsMoved),
              ),
            ),
            RoomBadge(crowd: crowd),
            if (crowd.host)
              HostPanel(crowd: crowd)
            else
              Align(
                alignment: Alignment.topRight,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: RoomTable(crowd: crowd),
                ),
              ),
            if (widget.startsAt case final int at when !widget.watching)
              Countdown(startsAt: at),
            if (widget.watching)
              const Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Раунд уже идёт: вы смотрите, играете со следующего старта',
                    style: TextStyle(color: Color(0xFFF2E9D0), fontSize: 18),
                  ),
                ),
              ),
          ],
          ValueListenableBuilder<RunStatus<StagedLevel>>(
            valueListenable: _status,
```

#### Шаг 20. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `again: () => widget.onRestart?.call(),` и вставьте после неё строки «+»:

```diff
                     coinsInLevel: _level?.coins ?? coins,
                     again: () => widget.onRestart?.call(),
+                    place: _place(),
                   ),
                 },
```

Новый вариант:

```dart
                    coinsInLevel: _level?.coins ?? coins,
                    again: () => widget.onRestart?.call(),
                    place: _place(),
                  ),
                },
```

### Приложение открывает комнату

Комната из адреса или `--dart-define=party=…`, relay и регистрация.

#### Шаг 21. вставка в `lib/main.dart`

В `lib/main.dart` найдите строку `import 'controls.dart';` и вставьте после неё строки «+»:

```diff
 
 import 'controls.dart';
+import 'crowd.dart';
 import 'game.dart';
 
```

Новый вариант:

```dart

import 'controls.dart';
import 'crowd.dart';
import 'game.dart';

```

#### Шаг 22. замена в `lib/main.dart`

В `lib/main.dart` найдите строку `MaterialPageRoute<void>(` и ниже замените строки «-» строками «+»:

```diff
           .push(
             MaterialPageRoute<void>(
-              builder: (_) => RestartableGame(player: player),
+              builder: (_) => RestartableGame(
+                player: player,
+                crowd: player.room == null
+                    ? null
+                    : Crowd(player: player, host: isHost()),
+              ),
             ),
           ),
```

Новый вариант:

```dart
          .push(
            MaterialPageRoute<void>(
              builder: (_) => RestartableGame(
                player: player,
                crowd: player.room == null
                    ? null
                    : Crowd(player: player, host: isHost()),
              ),
            ),
          ),
```

### Готовые тесты

#### Шаг 23. готовый код `test/protocol_test.dart`

Создайте файл `test/protocol_test.dart` и вставьте в него готовый код:

<details><summary>test/protocol_test.dart · готовый код, 70 строк — тест протокола и часов</summary>

```dart
/// What the players of a room say, written and read back, and the host's
/// clock read from pings. No network is brought up.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:platformer/protocol.dart';

void main() {
  test('every message reads back as itself', () {
    const messages = <Message>[
      Pos(1.2345, 2.0, 3.0, yaw: 0.5, stand: RunStand.out),
      Hi('Ира', color: 0xff8800),
      Hi('Ира', color: 0x4fc3f7, token: 'abc'),
      Hi('Ведущий', host: true),
      Start(2, 1765200000000),
      Res(round: 2, height: 12.5, coins: 3, out: true, name: 'x'),
      Res(round: 1, time: 12.6, height: 2.4, coins: 15),
      Ping(5),
      Pong(5, 9),
      Pong(5, 9, to: 3),
    ];
    for (final message in messages) {
      final back = Message.decode(message.encode());
      expect(back, isNotNull, reason: message.encode());
      expect(back!.runtimeType, message.runtimeType);
      expect(back.encode(), message.encode());
    }
  });

  test('positions and pings may be lost, the rest may not', () {
    expect(const Pos(0, 0, 0).reliable, isFalse);
    expect(const Ping(0).reliable, isFalse);
    expect(const Start(1, 0).reliable, isTrue);
    expect(const Res(round: 1, height: 0, coins: 0).reliable, isTrue);
  });

  test('what this version does not know is nothing, not a crash', () {
    expect(Message.decode('{"t":"later","x":1}'), isNull);
    expect(Message.decode('not json'), isNull);
    expect(Message.decode('{"t":"pos"}'), isNull);
  });

  group('the clock', () {
    test('with no answer the offset is nought', () {
      final sync = ClockSync();
      expect(sync.offset, 0);
      expect(sync.toLocal(1000), 1000);
    });

    test('the shortest trip is believed', () {
      // The host is a second ahead. The first answer took 80 ms and came back
      // late on its way home; the second took 20 ms.
      final sync = ClockSync()
        ..hear(const Pong(0, 1000 + 60), 80)
        ..hear(const Pong(100, 1100 + 10), 120);
      expect(sync.offset, 1000);
      expect(sync.toLocal(5000), 4000);
      expect(sync.toHost(4000), 5000);
      expect(sync.bestTrip, 20);
    });

    test('a slower answer later does not undo a good one', () {
      final sync = ClockSync()
        ..hear(const Pong(0, 1010), 20)
        ..hear(const Pong(100, 1300), 400);
      expect(sync.offset, 1000);
      expect(sync.samples, 2);
    });
  });
}
```

</details>

#### Шаг 24. готовый код `test/registration_test.dart`

Создайте файл `test/registration_test.dart` и вставьте в него готовый код:

<details><summary>test/registration_test.dart · готовый код, 94 строки — тест регистрации</summary>

```dart
/// The name taken on /join/: the relay's answer read, the address it is
/// asked at, and a guest with no token asking nobody.
library;

import 'dart:convert';

import 'package:flutter3d_app/flutter3d_app.dart' show MemoryStorage;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:platformer/registration.dart';

void main() {
  test('the answer reads as a name and a colour', () {
    final read = Registered.fromJson('t', <String, Object?>{
      'name': 'Ира',
      'color': '#4FC3F7',
    });
    expect(read?.name, 'Ира');
    expect(read?.color, 0x4FC3F7);
    expect(read?.token, 't');
    expect(Registered.fromJson('t', <String, Object?>{'name': 'Ира'}), isNull);
    expect(
      Registered.fromJson('t', <String, Object?>{
        'name': '',
        'color': '#4FC3F7',
      }),
      isNull,
    );
    expect(
      Registered.fromJson('t', <String, Object?>{
        'name': 'Ира',
        'color': 'red',
      }),
      isNull,
    );
    expect(Registered.fromJson('t', 'nonsense'), isNull);
  });

  test('asked at the relay\'s host: https for wss, http for ws', () {
    expect(
      registrationAddress(Uri.parse('wss://meetup.pleion.dev/'), 'a b'),
      Uri.parse('https://meetup.pleion.dev/register/me?token=a+b'),
    );
    expect(
      registrationAddress(Uri.parse('ws://127.0.0.1:8199/'), 'x'),
      Uri.parse('http://127.0.0.1:8199/register/me?token=x'),
    );
  });

  test('a guest has no token and asks nobody', () async {
    var asked = 0;
    final client = MockClient((_) async {
      asked++;
      return http.Response('{}', 200);
    });
    final guest = await loadRegistration(
      Uri.parse('ws://127.0.0.1:8199/'),
      storage: MemoryStorage(),
      client: client,
    );
    expect(guest, isNull);
    expect(asked, 0);
  });

  test('a kept token is asked about, and an unknown one is a guest', () async {
    final storage = MemoryStorage(<String, String>{tokenKey: 'abc'});
    final known = MockClient((http.Request request) async {
      expect(request.url.path, '/register/me');
      expect(request.url.queryParameters['token'], 'abc');
      return http.Response.bytes(
        utf8.encode(
          jsonEncode(<String, String>{'name': 'Ира', 'color': '#E57373'}),
        ),
        200,
        headers: <String, String>{'content-type': 'application/json'},
      );
    });
    final relay = Uri.parse('wss://meetup.pleion.dev/');
    final me = await loadRegistration(relay, storage: storage, client: known);
    expect(me?.name, 'Ира');
    expect(me?.color, 0xE57373);
    final unknown = MockClient((_) async => http.Response('{}', 404));
    expect(
      await loadRegistration(relay, storage: storage, client: unknown),
      isNull,
    );
    final down = MockClient((_) async => throw http.ClientException('down'));
    expect(
      await loadRegistration(relay, storage: storage, client: down),
      isNull,
    );
  });
}
```

</details>

Запуск:

```sh
mise exec flutter@3.50.2 -- flutter test test/protocol_test.dart
# терминал 1: relay из пакета flutter3d_net
mise exec flutter@3.50.2 -- dart run flutter3d_net:relay 8199
# терминалы 2 и 3: два окна одной комнаты, во втором можно host=true
mise exec flutter@3.50.2 -- flutter run -d macos --dart-define=party=MEETUP
# по желанию: толпа ботов
mise exec flutter@3.50.2 -- dart run tool/bots.dart 8 ws://127.0.0.1:8199/ MEETUP 300
```

Проверить глазами: у обоих окон «комната MEETUP · игроков N», лягушки других игроков своего цвета с именами двигаются; без relay — пометка «без сети».

<a id="step-06"></a>

## 06 · вода, огонь, свет

Что появится: пруд с ящиками в яме (прозрачная бирюзовая вода, небо в ней по Френелю, рябь), костёр у чекпойнта, брызги; каустика на дне пруда, прожектор с тенью, свет костра, светящаяся панель.

Ветка `platformer/step-06-elements` — это `platformer/step-05-crowd` плюс правки ниже. Догнать готовое: `tool/goto.sh 06`.

Код вехи: <https://github.com/pleiondev/flutter3d-voronezh-meetup/tree/platformer/step-06-elements/platformer>

Сравнить с прошлой вехой: <https://github.com/pleiondev/flutter3d-voronezh-meetup/compare/platformer/step-05-crowd...platformer/step-06-elements>

![06 · вода, огонь, свет](docs/steps/06-elements.png)

Вода и огонь — физическое ядро движка (в браузере тот же код через wasm). Пруд в яме с плавающими ящиками, костёр у первого флажка, брызги. Затем свет для воды: прожектор над прудом даёт каустику — светлые линии ряби на дне, вода отражает небо по Френелю (своей оптикой: бирюзовая, у края прозрачная), у костра тёплый свет с тенью, над выходом — светящаяся панель (area light). На телефоне и там, где браузер рисует через WebGL2, вода и огонь рисуются облегчённо (на телефоне ядро стоит кадров, под WebGL2 его брызги — белые облака на пол-экрана), на ноутбуке с WebGPU — физическим ядром; вручную: `?elements=full` или `?elements=lite` в адресе.

Ассеты: одна команда. Готовый код: 2 файла (вставить). Вживую: 11 вставок, 42 строки.

### Пакеты стихий

#### Шаг 1. вставка в `pubspec.yaml`

В `pubspec.yaml` найдите строку `flutter3d_net: ^1.0.0-rc.4` и вставьте после неё строки «+»:

```diff
   flutter3d_net: ^1.0.0-rc.4
 
+  # Water, fire and splashes on the physics core, in a browser too.
+  flutter3d_effects: ^1.0.0-rc.4
+  flutter3d_elements: ^1.0.0-rc.4
+  flutter3d_physics_native: ^1.0.0-rc.4
+
   # The name taken on meetup.pleion.dev/join/, asked of the relay's host.
   http: ^1.6.0
```

Новый вариант:

```yaml
  flutter3d_net: ^1.0.0-rc.4

  # Water, fire and splashes on the physics core, in a browser too.
  flutter3d_effects: ^1.0.0-rc.4
  flutter3d_elements: ^1.0.0-rc.4
  flutter3d_physics_native: ^1.0.0-rc.4

  # The name taken on meetup.pleion.dev/join/, asked of the relay's host.
  http: ^1.6.0
```

#### Шаг 2. Команда: пакеты стихий

Выполните в корне проекта:

```sh
flutter pub get
```

### Готовый код: стихии

#### Шаг 3. готовый код `lib/kinds.dart`

Создайте файл `lib/kinds.dart` и вставьте в него готовый код:

<details><summary>lib/kinds.dart · готовый код, 36 строк — слова стихий в реестре уровня</summary>

```dart
/// What this game's levels may contain: the platformer's kinds, and the
/// words the elements read — pond, campfire, floater — which the genre
/// takes without meaning anything by them.
library;

import 'package:flutter3d_game_platformer/flutter3d_game_platformer.dart';
import 'package:flutter3d_sim/flutter3d_sim.dart';

/// The entity types the elements read from a level.
abstract final class ElementEntities {
  /// Water in a pit: at the middle of its floor, size across, level the
  /// height of its surface.
  static const String pond = 'pond';

  /// A fire on the ground.
  static const String campfire = 'campfire';

  /// A wooden crate the water lifts.
  static const String floater = 'floater';
}

/// A kind that spawns nothing: the level may name it, and the game reads it.
final class _Read extends EntityKind {
  const _Read(super.type);
}

/// The platformer's registry with the element words added.
EntityRegistry gameRegistry() {
  final base = platformerRegistry();
  return EntityRegistry(<EntityKind>[
    for (final type in base.types) base[type]!,
    const _Read(ElementEntities.pond),
    const _Read(ElementEntities.campfire),
    const _Read(ElementEntities.floater),
  ]);
}
```

</details>

#### Шаг 4. готовый код `lib/elements.dart`

Создайте файл `lib/elements.dart` и вставьте в него готовый код:

<details><summary>lib/elements.dart · готовый код, 520 строк — вода, огонь и брызги на физическом ядре</summary>

```dart
/// Water, fire and splashes in the level, on the engine's physics core: a
/// pond in the course's pit, campfires, crates that float, and the runner
/// followed into the core's world so that falling into water splashes.
///
/// The elements draw and say; the run's rules stay the genre's. They open
/// after the level is up, so the level is playable at once and the water and
/// fire arrive when the core has loaded (in a browser it is fetched as
/// WebAssembly). When the core cannot open, or the build asks for
/// --dart-define=elements=lite, a lighter stand-in draws water as a plane and
/// fire as particles, and says why in the console.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter3d_effects/flutter3d_effects.dart';
import 'package:flutter3d_elements/flutter3d_elements.dart';
import 'package:flutter3d_game/flutter3d_game.dart';
import 'package:flutter3d_game_platformer/flutter3d_game_platformer.dart' show Runner;
import 'package:flutter3d_physics_native/flutter3d_physics_native.dart';

import 'kinds.dart';

/// How water and fire are drawn: `?elements=full` or `?elements=lite` in
/// the address, else `--dart-define=elements=…`, else the light way on a
/// phone or in a browser drawing with [webgl] (WebGL2), and the physics core
/// everywhere else: on a phone the core costs frames, under WebGL2 its spray
/// is drawn as white clouds the size of the screen, on a laptop with WebGPU
/// neither.
String elementsModeFor({required bool phone, bool webgl = false}) {
  const built = String.fromEnvironment('elements');
  return Uri.base.queryParameters['elements'] ??
      (built.isNotEmpty ? built : (phone || webgl ? 'lite' : 'full'));
}

/// A pond as a level says it.
typedef Pond = ({Vector3 at, Vector3 size, double level});

/// A crate as a level says it.
typedef Floater = ({Vector3 at, Vector3 size});

Vector3 _at(EntityDef entity) =>
    entity.position.toVector3Relative(WorldPosition.origin);

/// The ponds [level] declares.
List<Pond> pondsOf(Level level) => <Pond>[
  for (final e in level.entities)
    if (e.type == ElementEntities.pond)
      (
        at: _at(e),
        size: e.vector('size') ?? Vector3(4.0, 1.0, 4.0),
        level: e.number('level') ?? _at(e).y + 1.0,
      ),
];

/// Where [level]'s campfires stand.
List<Vector3> campfiresOf(Level level) => <Vector3>[
  for (final e in level.entities)
    if (e.type == ElementEntities.campfire) _at(e),
];

/// The crates [level] puts in.
List<Floater> floatersOf(Level level) => <Floater>[
  for (final e in level.entities)
    if (e.type == ElementEntities.floater)
      (at: _at(e), size: e.vector('size') ?? Vector3.all(0.8)),
];

/// The stand-in's particles: flame, smoke, splash.
abstract final class ElementBursts {
  /// A campfire's flame, emitted all the time.
  static final ParticleEffect flame = ParticleEffect(
    count: 1,
    lifetime: const Range(0.3, 0.6),
    size: const Range(0.18, 0.34),
    color: LinearColor(2.2, 1.1, 0.35, 1.0),
    emitter: const ConeEmitter(halfAngle: 0.25, speed: Range(0.6, 1.4)),
    affectors: <ParticleAffector>[
      const ParticleGravity(acceleration: 2.0),
      const ParticleTurbulence(strength: 0.6, scale: 2.5),
      const ParticleSizeOverLife(from: 1.0, to: 0.3),
      const ParticleFade(),
    ],
  );

  /// Smoke over a fire, and what is left when one goes out.
  static final ParticleEffect smoke = ParticleEffect(
    count: 1,
    lifetime: const Range(1.2, 2.2),
    size: const Range(0.3, 0.6),
    color: LinearColor(0.12, 0.12, 0.12, 0.5),
    emitter: const ConeEmitter(halfAngle: 0.3, speed: Range(0.5, 1.0)),
    affectors: <ParticleAffector>[
      const ParticleGravity(acceleration: 0.8),
      const ParticleTurbulence(strength: 0.4, scale: 2.0),
      const ParticleSizeOverLife(from: 0.8, to: 2.2),
      const ParticleFade(),
    ],
  );

  /// Water thrown up where something fell in.
  static final ParticleEffect splash = ParticleEffect(
    count: 36,
    lifetime: const Range(0.4, 0.8),
    size: const Range(0.06, 0.14),
    color: LinearColor(0.7, 0.85, 1.0, 0.8),
    emitter: const ConeEmitter(halfAngle: 0.6, speed: Range(2.5, 5.5)),
    affectors: <ParticleAffector>[
      const ParticleGravity(acceleration: -12.0),
      const ParticleFade(startsAt: 0.5),
    ],
  );
}

/// The level's water and fire, whichever way they are drawn.
abstract base class LevelElements {
  /// For the two ways below.
  LevelElements();

  /// Opens the elements for [level] in [engine]'s scene: the core's, or the
  /// stand-in when lite is asked for or the core will not open. The run's
  /// [runner] is followed; [particles] is the game's pool.
  static Future<LevelElements> open(
    Flutter3dEngine engine,
    Level level,
    Scene scene, {
    required Runner runner,
    required ParticleSystem particles,
    required bool phone,
  }) async {
    final webgl = engine.device.backendName == 'WebGL2';
    if (elementsModeFor(phone: phone, webgl: webgl) != 'lite') {
      try {
        return await CoreElements.open(
          engine,
          level,
          scene,
          runner: runner,
          phone: phone,
        );
      } on Object catch (error) {
        debugPrint('elements: the physics core did not open ($error); '
            'drawing water and fire the light way');
      }
    }
    return LiteElements(level, scene, engine.device, runner, particles);
  }

  /// Where each fire is, in the order the level gives them.
  List<Vector3> get fires;

  /// Whether fire [index] still burns.
  bool burning(int index);

  /// Puts fire [index] out for the rest of the run: the flame and the light
  /// go, smoke stays a while.
  void putOut(int index);

  /// Holds every pond's surface at [height].
  void setLevel(double height);

  /// [dt] seconds on, seen through [eye] into a view of [aspect].
  void update(double dt, CameraNode eye, double aspect);

  /// Lets everything go.
  void dispose();
}

/// The elements on the physics core.
final class CoreElements extends LevelElements {
  CoreElements._(
    this.elements,
    this._ponds,
    this._fires,
    this.fires,
    this._runner,
  );

  /// Opens the core and fills it from [level]; throws if it cannot.
  static Future<CoreElements> open(
    Flutter3dEngine engine,
    Level level,
    Scene scene, {
    required Runner runner,
    required bool phone,
  }) async {
    // In a browser this fetches the core; without it NativeWorld() throws
    // "the physics core is not loaded".
    await preparePhysics();
    final elements = await Elements.open(
      device: engine.device,
      renderer: engine.renderer,
      scene: scene,
      load: rootBundle.load,
      quality: ElementsQuality.of(phone: phone),
    );
    for (final light in level.lights) {
      if (light.type != LightType.directional) continue;
      final k = light.intensity / LevelLight.absentIntensity;
      elements.sun(
        along: light.direction,
        color: LinearColor(light.color.r * k, light.color.g * k, light.color.b * k),
        illuminance: LightNode.legacyUnit,
      );
      break;
    }
    // The sky the water mirrors, the colours of scenery.dart's, and a breeze
    // that ripples it: the glints come from the sun on the ripples.
    elements
      ..sky(
        zenith: const LinearColor(0.12, 0.30, 0.70),
        horizon: const LinearColor(0.62, 0.74, 0.90),
        luminance: 6000.0,
      )
      ..wind = Vector3(3.6, 0.0, 1.8);

    // The level's floors and walls, for the crates to land on. The runner
    // collides with the level's own collision, not with these.
    final vertices = <Vector3>[];
    final indices = <int>[];
    for (final brush in level.brushes) {
      if (!brush.solid) continue;
      final c = brush.center.toVector3Relative(WorldPosition.origin);
      final h = brush.size * 0.5;
      final base = vertices.length;
      for (var i = 0; i < 8; i++) {
        vertices.add(
          Vector3(
            c.x + (i & 1 == 0 ? -h.x : h.x),
            c.y + (i & 2 == 0 ? -h.y : h.y),
            c.z + (i & 4 == 0 ? -h.z : h.z),
          ),
        );
      }
      for (final face in _boxFaces) {
        indices.add(base + face);
      }
    }
    if (indices.isNotEmpty) {
      elements.addGround(vertices, indices, material: NativeMaterial.stone());
    }

    final meshes = SharedMeshes(engine.device);
    final ponds = <(WaterBody, Pond)>[
      for (final pond in pondsOf(level)) (_pond(elements, pond), pond),
    ];

    final wood = RenderMaterial(
      name: 'logs',
      baseColor: LinearColor.fromSrgb(0.36, 0.22, 0.12),
      roughness: 0.9,
    );
    final fires = <TrackedBody>[];
    final at = campfiresOf(level);
    for (final place in at) {
      final logs = MeshNode(meshes.box(Vector3(0.9, 0.3, 0.9)), wood, name: 'campfire');
      scene.add(logs);
      final body = elements.addBody(
        Solid.box(
          Vector3(0.45, 0.15, 0.45),
          material: NativeMaterial.pine(),
          density: 500.0,
        ),
        at: place + Vector3(0.0, 0.15, 0.0),
        type: NativeBodyType.fixed,
        look: logs,
      );
      elements.fires.setBurner(body, NativeBurner.campfire());
      fires.add(body);
    }

    final crate = RenderMaterial(
      name: 'crate',
      baseColor: LinearColor.fromSrgb(0.62, 0.45, 0.25),
      roughness: 0.8,
    );
    for (final floater in floatersOf(level)) {
      final node = MeshNode(meshes.box(floater.size), crate, name: 'crate');
      scene.add(node);
      elements.addBody(
        Solid.box(
          floater.size * 0.5,
          material: NativeMaterial.wood(),
          density: 450.0,
        ),
        at: floater.at,
        look: node,
      );
    }

    // The runner as the core sees it: a box carried to where the genre put
    // it, so that it pushes crates and splashes into water.
    final follower = elements.follow(
      () => RigidPose(
        position: runner.body.position.clone(),
        orientation: Quaternion.identity(),
      ),
      shape: NativeShape.box(runner.body.halfExtents),
    );
    return CoreElements._(elements, ponds, fires, at, follower);
  }

  /// Clear water with a little in it, as the sea is in ember_keeper: blue
  /// where it is deep, turquoise in the shallows, the floor seen at the edge.
  static final Liquid pondWater = Liquid(
    properties: Liquid.water().properties,
    optics: LiquidOptics(
      absorb: Vector3(0.45, 0.11, 0.06),
      backscatter: Vector3(0.0012, 0.0045, 0.0062),
    ),
    heat: Liquid.water().heat,
    atAirTemperature: true,
  );

  static WaterBody _pond(Elements elements, Pond pond) {
    const cell = 0.25;
    final origin = Vector3(
      pond.at.x - pond.size.x / 2,
      pond.at.y,
      pond.at.z - pond.size.z / 2,
    );
    final water = elements.addWater(
      ground: ElementHeightfield.flat(
        origin: origin,
        cell: cell,
        nx: (pond.size.x / cell).round(),
        nz: (pond.size.z / cell).round(),
      ),
      liquid: pondWater,
      bed: const Bed(roughness: Bed.concrete),
    );
    water.fill(
      from: origin,
      to: origin + Vector3(pond.size.x, 0.0, pond.size.z),
      level: pond.level,
    );
    return water;
  }

  static const List<int> _boxFaces = <int>[
    0, 2, 1, 1, 2, 3, // -z
    4, 5, 6, 5, 7, 6, // +z
    0, 1, 4, 1, 5, 4, // -y
    2, 6, 3, 3, 6, 7, // +y
    0, 4, 2, 2, 4, 6, // -x
    1, 3, 5, 3, 7, 5, // +x
  ];

  /// The core's elements.
  final Elements elements;

  final List<(WaterBody, Pond)> _ponds;
  final List<TrackedBody> _fires;
  final Set<int> _out = <int>{};

  /// The runner in the core, until [setLevel] takes it out.
  Follower? _runner;

  @override
  final List<Vector3> fires;

  @override
  bool burning(int index) => !_out.contains(index);

  @override
  void putOut(int index) {
    if (!_out.add(index)) return;
    final body = _fires[index];
    elements.fires.setBurner(body, null);
    elements.fires.douse(body, 50.0);
  }

  @override
  void setLevel(double height) {
    // Water held at a height by the rule does not flow round a body standing
    // in it: the runner's box emptied its own columns, and a staircase of dry
    // quarter-metre cells opened round wherever it stood. So with the level
    // held the runner leaves the core, and the game says who is under water.
    if (_runner case final runner?) {
      elements.remove(runner);
      _runner = null;
    }
    for (final (water, pond) in _ponds) {
      final origin = water.ground.origin;
      water.fill(
        from: origin,
        to: origin + Vector3(pond.size.x, 0.0, pond.size.z),
        level: height,
      );
    }
  }

  @override
  void update(double dt, CameraNode eye, double aspect) => elements.update(
    dt,
    eye: eye.readScenePosition(),
    camera: eye,
    aspect: aspect,
  );

  @override
  void dispose() => elements.dispose();
}

/// The stand-in with no core: a plane for water, particles and a light for
/// fire, a burst where the runner falls in.
final class LiteElements extends LevelElements {
  /// The stand-in for [level], in [scene].
  LiteElements(
    Level level,
    this._scene,
    GraphicsDevice device,
    this._runner,
    this._particles,
  ) : _ponds = pondsOf(level),
      fires = campfiresOf(level) {
    final meshes = SharedMeshes(device);
    final water = RenderMaterial(
      name: 'water',
      baseColor: LinearColor.fromSrgb(0.18, 0.42, 0.62, 0.72),
      roughness: 0.08,
      alphaMode: MaterialAlphaMode.blend,
      depthWrite: false,
    );
    for (final pond in _ponds) {
      final node = MeshNode(
        meshes.box(Vector3(pond.size.x, 0.04, pond.size.z)),
        water,
        name: 'pond',
      )..setPosition(pond.at.x, pond.level, pond.at.z);
      _scene.add(node);
      _planes.add(node);
    }
    for (final place in fires) {
      final light = LightNode(
        type: LightType.point,
        color: LinearColor(1.0, 0.62, 0.3),
        intensity: 30000.0,
        range: 8.0,
        castsShadow: false,
        name: 'campfire light',
      )..setPosition(place.x, place.y + 0.8, place.z);
      _scene.add(light);
      _lights.add(light);
    }
  }

  final Scene _scene;
  final Runner _runner;
  final ParticleSystem _particles;
  final List<Pond> _ponds;
  final List<MeshNode> _planes = <MeshNode>[];
  final List<LightNode> _lights = <LightNode>[];
  final Set<int> _out = <int>{};
  double _clock = 0.0;
  double _wasY = double.infinity;

  @override
  final List<Vector3> fires;

  @override
  bool burning(int index) => !_out.contains(index);

  @override
  void putOut(int index) {
    if (!_out.add(index)) return;
    _lights[index].removeFromParent();
    _particles.emitTimed(
      ('smoke out', index),
      ElementBursts.smoke,
      fires[index] + Vector3(0.0, 0.4, 0.0),
      perSecond: 20.0,
      seconds: 2.0,
    );
  }

  @override
  void setLevel(double height) {
    for (final plane in _planes) {
      final at = plane.readPosition();
      plane.setPosition(at.x, height, at.z);
    }
  }

  @override
  void update(double dt, CameraNode eye, double aspect) {
    _clock += dt;
    for (final (i, place) in fires.indexed) {
      if (_out.contains(i)) continue;
      final up = place + Vector3(0.0, 0.25, 0.0);
      _particles
        ..emitTimed(('flame', i), ElementBursts.flame, up, perSecond: 45.0, seconds: 0.25)
        ..emitTimed(('smoke', i), ElementBursts.smoke, up + Vector3(0.0, 0.6, 0.0), perSecond: 6.0, seconds: 0.25);
      final flicker = 0.85 + 0.15 * (((_clock * 13.0 + i) % 1.0) - 0.5).abs() * 2.0;
      _lights[i].intensity = 30000.0 * flicker;
    }
    final feet = _runner.position.y - 0.9;
    final at = _runner.position;
    for (final (i, pond) in _ponds.indexed) {
      final surface = _planes[i].readPosition().y;
      final inside =
          (at.x - pond.at.x).abs() < pond.size.x / 2 &&
          (at.z - pond.at.z).abs() < pond.size.z / 2;
      if (inside && _wasY > surface && feet <= surface) {
        _particles.burst(
          ElementBursts.splash,
          Vector3(at.x, surface, at.z),
          direction: Vector3(0.0, 1.0, 0.0),
        );
      }
    }
    _wasY = feet;
  }

  @override
  void dispose() {
    for (final node in <SceneNode>[..._planes, ..._lights]) {
      node.removeFromParent();
    }
  }
}
```

</details>

### Ассеты: трасса с прудом и светом

Пруд, костёр, прожектор с тенью, тёплый свет костра, светящаяся панель (area light).

#### Шаг 5. ассеты из ветки вехи (1 файл)

Выполните в корне проекта:

```sh
git checkout platformer/step-06-elements -- \
  assets/levels/parkour.json
```

### Стихии в игре

Реестр со словами стихий, стихии открываются с уровнем и шагают в цикле.

#### Шаг 6. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `import 'crowd.dart';` и вставьте после неё строки «+»:

```diff
 import 'controls.dart';
 import 'crowd.dart';
+import 'elements.dart';
 import 'frog.dart';
 import 'juice.dart';
+import 'kinds.dart';
 import 'looks.dart';
 import 'props.dart';
```

Новый вариант:

```dart
import 'controls.dart';
import 'crowd.dart';
import 'elements.dart';
import 'frog.dart';
import 'juice.dart';
import 'kinds.dart';
import 'looks.dart';
import 'props.dart';
```

#### Шаг 7. замена в `lib/game.dart`

В `lib/game.dart` найдите строку `final level = await loadDressedLevel(asset);` и ниже замените строки «-» строками «+»:

```diff
   try {
     final level = await loadDressedLevel(asset);
-    final kinds = platformerRegistry();
+    final kinds = gameRegistry();
     final loaded = await LevelLoader().build(
       level,
```

Новый вариант:

```dart
  try {
    final level = await loadDressedLevel(asset);
    final kinds = gameRegistry();
    final loaded = await LevelLoader().build(
      level,
```

#### Шаг 8. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `CrowdAvatars? _avatars;` и вставьте после неё строки «+»:

```diff
 
   CrowdAvatars? _avatars;
+  LevelElements? _elements;
   Size _view = Size.zero;
   List<({String name, Offset at})> _labels = const <({String name, Offset at})>[];
```

Новый вариант:

```dart

  CrowdAvatars? _avatars;
  LevelElements? _elements;
  Size _view = Size.zero;
  List<({String name, Offset at})> _labels = const <({String name, Offset at})>[];
```

#### Шаг 9. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `_level = level;` и вставьте после неё строки «+»:

```diff
       _level = level;
 
+      LevelElements.open(
+        engine,
+        level.level,
+        level.loaded.scene,
+        runner: runner,
+        particles: _juice.particles,
+        phone: _touch,
+      ).then((LevelElements it) {
+        if (mounted) {
+          _elements = it;
+        } else {
+          it.dispose();
+        }
+      }).ignore();
       engine.scene = level.loaded.scene;
       // In a room the run waits for the host's start; a latecomer watches.
```

Новый вариант:

```dart
      _level = level;

      LevelElements.open(
        engine,
        level.level,
        level.loaded.scene,
        runner: runner,
        particles: _juice.particles,
        phone: _touch,
      ).then((LevelElements it) {
        if (mounted) {
          _elements = it;
        } else {
          it.dispose();
        }
      }).ignore();
      engine.scene = level.loaded.scene;
      // In a room the run waits for the host's start; a latecomer watches.
```

#### Шаг 10. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `(LoopContext frame) => _juice.frame(frame.dt, _follow),` и вставьте после неё строки «+»:

```diff
           (LoopContext frame) => _juice.frame(frame.dt, _follow),
         )
+        ..addSystem(
+          'parkour.elements',
+          LoopPhase.animate,
+          (LoopContext frame) => _elements?.update(
+            frame.dt,
+            _eye,
+            _view.isEmpty ? 16 / 9 : _view.width / _view.height,
+          ),
+        )
         ..addSystem('parkour.scene', LoopPhase.render, _frameScene)
         ..addSystem('parkour.hud', LoopPhase.ui, _frameHud)
```

Новый вариант:

```dart
          (LoopContext frame) => _juice.frame(frame.dt, _follow),
        )
        ..addSystem(
          'parkour.elements',
          LoopPhase.animate,
          (LoopContext frame) => _elements?.update(
            frame.dt,
            _eye,
            _view.isEmpty ? 16 / 9 : _view.width / _view.height,
          ),
        )
        ..addSystem('parkour.scene', LoopPhase.render, _frameScene)
        ..addSystem('parkour.hud', LoopPhase.ui, _frameHud)
```

#### Шаг 11. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `_level?.fixtures.dispose();` и вставьте после неё строки «+»:

```diff
     _keys.close().ignore();
     _level?.fixtures.dispose();
+    _elements?.dispose();
     _status.dispose();
     _hud.dispose();
```

Новый вариант:

```dart
    _keys.close().ignore();
    _level?.fixtures.dispose();
    _elements?.dispose();
    _status.dispose();
    _hud.dispose();
```

### Каустика

Что увидим: на дне пруда светлые линии каустики, резкие у основания тени ламп. Экранные отражения (SSR) здесь выключены: на воде они давали блочные края, а небо вода отражает сама.

#### Шаг 12. замена в `lib/scenery.dart`

В `lib/scenery.dart` найдите строку `/// then light as a film has it: a halo and lens ghosts round…` и ниже замените строки «-» строками «+»:

```diff
 /// soft shadows, ambient occlusion in the corners and bloom on what glows;
 /// then light as a film has it: a halo and lens ghosts round the sun,
-/// contact shadows and smoothed edges.
+/// contact shadows and smoothed edges; and for the
+/// water, caustics on the pond's floor.
 library;
 
```

Новый вариант:

```dart
/// soft shadows, ambient occlusion in the corners and bloom on what glows;
/// then light as a film has it: a halo and lens ghosts round the sun,
/// contact shadows and smoothed edges; and for the
/// water, caustics on the pond's floor.
library;

```

#### Шаг 13. вставка в `lib/scenery.dart`

В `lib/scenery.dart` найдите строку `directionalLightRadius: 0.04,` и вставьте после неё строки «+»:

```diff
     resolution: 2048,
     directionalLightRadius: 0.04,
+    // Lamps are bulbs of 5 cm: their shadows sharpen where they touch.
+    pointLightRadius: 0.05,
+    // Light through water: the ripples drawn as bright lines on the floor.
+    translucentCasters: true,
+    caustics: true,
   ),
   ambientOcclusion: const AmbientOcclusionSettings(
```

Новый вариант:

```dart
    resolution: 2048,
    directionalLightRadius: 0.04,
    // Lamps are bulbs of 5 cm: their shadows sharpen where they touch.
    pointLightRadius: 0.05,
    // Light through water: the ripples drawn as bright lines on the floor.
    translucentCasters: true,
    caustics: true,
  ),
  ambientOcclusion: const AmbientOcclusionSettings(
```

#### Шаг 14. вставка в `test/parkour_level_test.dart`

В `test/parkour_level_test.dart` найдите строку `import 'package:flutter_test/flutter_test.dart';` и вставьте после неё строки «+»:

```diff
 import 'package:flutter3d_sim/flutter3d_sim.dart';
 import 'package:flutter_test/flutter_test.dart';
+import 'package:platformer/kinds.dart';
 
 void main() {
```

Новый вариант:

```dart
import 'package:flutter3d_sim/flutter3d_sim.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:platformer/kinds.dart';

void main() {
```

#### Шаг 15. замена в `test/parkour_level_test.dart`

В `test/parkour_level_test.dart` найдите строку `final issues = LevelValidator(` и ниже замените строки «-» строками «+»:

```diff
   test('the course loads with the genre rules and breaks none', () {
     final issues = LevelValidator(
-      registry: platformerRegistry(),
+      registry: gameRegistry(),
       rules: platformerRules(),
     ).validate(level);
```

Новый вариант:

```dart
  test('the course loads with the genre rules and breaks none', () {
    final issues = LevelValidator(
      registry: gameRegistry(),
      rules: platformerRules(),
    ).validate(level);
```

Запуск:

```sh
mise exec flutter@3.50.2 -- flutter run -d macos
```

Проверить глазами: в логе нет «physics core is not loaded», видны вода, пламя, брызги.

<a id="step-07"></a>

## 07 · проверки без GPU

Что появится: тесты: прохождение трассы по ленте, кадр на CPU.

Ветка `platformer/step-07-tests` — это `platformer/step-06-elements` плюс правки ниже. Догнать готовое: `tool/goto.sh 07`.

Код вехи: <https://github.com/pleiondev/flutter3d-voronezh-meetup/tree/platformer/step-07-tests/platformer>

Сравнить с прошлой вехой: <https://github.com/pleiondev/flutter3d-voronezh-meetup/compare/platformer/step-06-elements...platformer/step-07-tests>

![07 · проверки без GPU](docs/steps/07-tests.png)

Игра проходится в тесте без видеокарты. Ленты ввода не копируются: их пишет сам шаг — маршрут «Паркура» задан списком нажатий. Кадр рисуется программной видеокартой.

Ассеты: одна команда. Готовый код: 5 файлов (вставить). Вживую: 8 вставок, 43 строки.

### Программная видеокарта для тестов

#### Шаг 1. вставка в `pubspec.yaml`

В `pubspec.yaml` найдите строку `flutter_lints: ^6.0.0` и вставьте после неё строки «+»:

```diff
   flutter_lints: ^6.0.0
 
+  # One frame drawn in software, for the test that has no GPU.
+  flutter3d_cpu: ^1.0.0-rc.4
+
 # For information on the generic Dart part of this file, see the
 # following page: https://dart.dev/tools/pub/pubspec
```

Новый вариант:

```yaml
  flutter_lints: ^6.0.0

  # One frame drawn in software, for the test that has no GPU.
  flutter3d_cpu: ^1.0.0-rc.4

# For information on the generic Dart part of this file, see the
# following page: https://dart.dev/tools/pub/pubspec
```

#### Шаг 2. Команда: flutter3d_cpu

Выполните в корне проекта:

```sh
flutter pub get
```

### Готовый код: лента ввода

#### Шаг 3. готовый код `lib/tape.dart`

Создайте файл `lib/tape.dart` и вставьте в него готовый код:

<details><summary>lib/tape.dart · готовый код, 162 строки — лента ввода: что нажато и куда смотрит камера</summary>

```dart
/// A run's input, step by step: what was held and which way the camera
/// looked, with where the runner was every half second, so a replay can say
/// the step at which it went another way.
///
/// Recorded in the game with T (start, and again to stop), played back by
/// the tests with no device. Plain Dart: the genre's input and nothing that
/// draws.
library;

import 'dart:convert';

import 'package:flutter3d_game_platformer/flutter3d_game_platformer.dart';
import 'package:flutter3d_sim/flutter3d_sim.dart';
import 'package:vector_math/vector_math.dart';

/// The actions a tape keeps, by bit.
const List<GameAction> tapeActions = <GameAction>[
  GameAction.moveForward,
  GameAction.moveBack,
  GameAction.sprint,
  GameAction.moveLeft,
  GameAction.moveRight,
  GameAction.jump,
  PlatformerActions.dash,
];

/// How often a tape writes down where the runner is, in steps.
const int tapeCheckEvery = 30;

/// One step of a tape: the held actions as bits of [tapeActions], and the
/// camera's yaw.
typedef TapeStep = ({int held, double yaw});

/// A recorded run of [level]: [steps] of input and [checks], where the runner
/// was after every [tapeCheckEvery]th step.
final class Tape {
  /// A tape of [steps] on [level] with [checks].
  const Tape({required this.level, required this.steps, required this.checks});

  /// [text] read back.
  factory Tape.decode(String text) {
    final json = jsonDecode(text) as Map<String, Object?>;
    final steps = <TapeStep>[
      for (final run in json['runs']! as List<Object?>)
        if (run case [final num n, final num held, final num yaw])
          for (var i = 0; i < n; i++) (held: held.toInt(), yaw: yaw.toDouble()),
    ];
    final checks = <Vector3>[
      for (final at in json['checks']! as List<Object?>)
        if (at case [final num x, final num y, final num z])
          Vector3(x.toDouble(), y.toDouble(), z.toDouble()),
    ];
    return Tape(level: json['level']! as String, steps: steps, checks: checks);
  }

  /// The level's asset path.
  final String level;

  /// The input, one entry a step.
  final List<TapeStep> steps;

  /// Where the runner was after steps tapeCheckEvery, 2 × tapeCheckEvery, …
  final List<Vector3> checks;

  /// The tape as text: steps as runs of [count, held, yaw].
  String encode() {
    final runs = <List<num>>[];
    for (final step in steps) {
      final last = runs.isEmpty ? null : runs.last;
      if (last != null && last[1] == step.held && last[2] == step.yaw) {
        last[0] = last[0] + 1;
      } else {
        runs.add(<num>[1, step.held, step.yaw]);
      }
    }
    return const JsonEncoder.withIndent(null).convert(<String, Object?>{
      'level': level,
      'runs': runs,
      'checks': <List<double>>[
        for (final at in checks)
          <double>[_mm(at.x), _mm(at.y), _mm(at.z)],
      ],
    });
  }

  static double _mm(double v) => (v * 1000).roundToDouble() / 1000;
}

/// Writes a tape as the run goes: call [step] after every simulation step.
final class TapeRecorder {
  /// A recorder for [level].
  TapeRecorder(this.level);

  /// The level being recorded.
  final String level;

  final List<TapeStep> _steps = <TapeStep>[];
  final List<Vector3> _checks = <Vector3>[];

  /// How many steps so far.
  int get length => _steps.length;

  /// One step: what [input] held, the camera at [yaw], the runner at [at].
  void step(InputState input, double yaw, Vector3 at) {
    var held = 0;
    for (final (bit, action) in tapeActions.indexed) {
      if (input.held(action)) held |= 1 << bit;
    }
    _steps.add((held: held, yaw: (yaw * 10000).roundToDouble() / 10000));
    if (_steps.length % tapeCheckEvery == 0) _checks.add(at.clone());
  }

  /// The tape so far.
  Tape tape() => Tape(level: level, steps: List<TapeStep>.of(_steps), checks: List<Vector3>.of(_checks));
}

/// Plays a tape into an input, pressing and releasing on the edges as a
/// keyboard does.
final class TapePlayer {
  /// [tape] played into [input].
  TapePlayer(this.tape, this.input);

  /// What is played.
  final Tape tape;

  /// Where it goes.
  final InputState input;

  int _at = 0;
  int _held = 0;

  /// The step about to be played.
  int get at => _at;

  /// Whether every step has been played.
  bool get done => _at >= tape.steps.length;

  /// Before a simulation step: begins the input's step and presses and
  /// releases what changed. Answers the camera's yaw for the step.
  double begin() {
    input.beginStep();
    final step = tape.steps[_at];
    for (final (bit, action) in tapeActions.indexed) {
      final want = step.held & (1 << bit) != 0;
      final was = _held & (1 << bit) != 0;
      if (want && !was) input.press(action);
      if (!want && was) input.release(action);
    }
    _held = step.held;
    return step.yaw;
  }

  /// After the step: ends the input's step. Answers the check due now, if
  /// one is, for the caller to compare the runner with.
  Vector3? end() {
    input.endStep();
    _at++;
    if (_at % tapeCheckEvery != 0) return null;
    final index = _at ~/ tapeCheckEvery - 1;
    return index < tape.checks.length ? tape.checks[index] : null;
  }
}
```

</details>

### T пишет ленту

Запись в цикле на каждом шаге симуляции, T — старт и стоп.

#### Шаг 4. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `import 'package:flutter3d_game/flutter3d_game.dart';` и вставьте после неё строки «+»:

```diff
 import 'package:flutter/services.dart';
 import 'package:flutter3d_game/flutter3d_game.dart';
+import 'package:flutter3d_app/flutter3d_app.dart' show defaultStorage;
 import 'package:flutter3d_game_platformer/flutter3d_game_platformer.dart';
 import 'package:flutter3d_sim/flutter3d_sim.dart';
```

Новый вариант:

```dart
import 'package:flutter/services.dart';
import 'package:flutter3d_game/flutter3d_game.dart';
import 'package:flutter3d_app/flutter3d_app.dart' show defaultStorage;
import 'package:flutter3d_game_platformer/flutter3d_game_platformer.dart';
import 'package:flutter3d_sim/flutter3d_sim.dart';
```

#### Шаг 5. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `import 'scenery.dart';` и вставьте после неё строки «+»:

```diff
 import 'protocol.dart';
 import 'scenery.dart';
+import 'tape.dart';
 
 /// The level this project opens with.
```

Новый вариант:

```dart
import 'protocol.dart';
import 'scenery.dart';
import 'tape.dart';

/// The level this project opens with.
```

#### Шаг 6. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `/// [GameScreen], started again from nothing whenever it asks…` и вставьте перед ней строки «+»:

```diff
 }
 
+/// Whether the next run is taped: T asks for it and starts the run again.
+bool _tapeNextRun = false;
+
 /// [GameScreen], started again from nothing whenever it asks: a new key is a
 /// new state, so the level, the runner, the coins and the clock are all new.
```

Новый вариант:

```dart
}

/// Whether the next run is taped: T asks for it and starts the run again.
bool _tapeNextRun = false;

/// [GameScreen], started again from nothing whenever it asks: a new key is a
/// new state, so the level, the runner, the coins and the clock are all new.
```

#### Шаг 7. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `LevelElements? _elements;` и вставьте после неё строки «+»:

```diff
   CrowdAvatars? _avatars;
   LevelElements? _elements;
+  TapeRecorder? _recording;
   Size _view = Size.zero;
```

Новый вариант:

```dart
  CrowdAvatars? _avatars;
  LevelElements? _elements;
  TapeRecorder? _recording;
  Size _view = Size.zero;
```

#### Шаг 8. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `}).ignore();` и вставьте после неё строки «+»:

```diff
       }).ignore();
+      if (_tapeNextRun) {
+        _tapeNextRun = false;
+        _recording = TapeRecorder(levelAsset);
+        debugPrint('tape: recording; T again to stop');
+      }
       engine.scene = level.loaded.scene;
       // In a room the run waits for the host's start; a latecomer watches.
```

Новый вариант:

```dart
      }).ignore();
      if (_tapeNextRun) {
        _tapeNextRun = false;
        _recording = TapeRecorder(levelAsset);
        debugPrint('tape: recording; T again to stop');
      }
      engine.scene = level.loaded.scene;
      // In a room the run waits for the host's start; a latecomer watches.
```

#### Шаг 9. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `..onStepEnd((_) => _drawnAt.push(runner.body.position))` и вставьте после неё строки «+»:

```diff
       engine.loop
         ..onStepEnd((_) => _drawnAt.push(runner.body.position))
+        ..onStepEnd(
+          (_) => _recording?.step(
+            _input,
+            level.run.sim.cameraYaw,
+            runner.body.position,
+          ),
+        )
         // The camera owns "forward", and the simulation takes it as a number.
         ..addSystem(
```

Новый вариант:

```dart
      engine.loop
        ..onStepEnd((_) => _drawnAt.push(runner.body.position))
        ..onStepEnd(
          (_) => _recording?.step(
            _input,
            level.run.sim.cameraYaw,
            runner.body.position,
          ),
        )
        // The camera owns "forward", and the simulation takes it as a number.
        ..addSystem(
```

#### Шаг 10. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `return KeyEventResult.handled;` и вставьте после неё строки «+»:

```diff
       return KeyEventResult.handled;
     }
+    if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.keyT) {
+      _tapeKey();
+      return KeyEventResult.handled;
+    }
     return _keys.handleKeyEvent(event);
   }
 
+  /// T: the first press starts this run again with a tape running, the
+  /// second stops it and keeps the tape — printed, and stored as
+  /// tape-parkour.json — for test/tapes/.
+  void _tapeKey() {
+    final recording = _recording;
+    if (recording == null) {
+      _tapeNextRun = true;
+      widget.onRestart?.call();
+      return;
+    }
+    _recording = null;
+    final text = recording.tape().encode();
+    const name = 'tape-parkour.json';
+    debugPrint('tape: ${recording.length} steps, kept as $name');
+    debugPrint(text);
+    defaultStorage('splash_run').write(name, text).ignore();
+  }
+
   /// A drag on the view turns the camera. A finger that started on the
   /// stick or a button never gets here: the controls above take it.
```

Новый вариант:

```dart
      return KeyEventResult.handled;
    }
    if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.keyT) {
      _tapeKey();
      return KeyEventResult.handled;
    }
    return _keys.handleKeyEvent(event);
  }

  /// T: the first press starts this run again with a tape running, the
  /// second stops it and keeps the tape — printed, and stored as
  /// tape-parkour.json — for test/tapes/.
  void _tapeKey() {
    final recording = _recording;
    if (recording == null) {
      _tapeNextRun = true;
      widget.onRestart?.call();
      return;
    }
    _recording = null;
    final text = recording.tape().encode();
    const name = 'tape-parkour.json';
    debugPrint('tape: ${recording.length} steps, kept as $name');
    debugPrint(text);
    defaultStorage('splash_run').write(name, text).ignore();
  }

  /// A drag on the view turns the camera. A finger that started on the
  /// stick or a button never gets here: the controls above take it.
```

### Ассеты: ленты

Ленты пишет `test/tapes/record_tapes.dart` (маршрут «Паркура»): `flutter test test/tapes/record_tapes.dart`; здесь берём записанные.

#### Шаг 11. ассеты из ветки вехи (1 файл)

Выполните в корне проекта:

```sh
git checkout platformer/step-07-tests -- \
  test/tapes/parkour.json
```

### Готовые тесты

#### Шаг 12. готовый код `test/support/headless_run.dart`

Создайте файл `test/support/headless_run.dart` и вставьте в него готовый код:

<details><summary>test/support/headless_run.dart · готовый код, 54 строки — уровень без устройства для тестов</summary>

```dart
/// A level staged the way the game stages it, with nothing that draws: what
/// the playthrough tests play their tapes into.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter3d_game/flutter3d_game.dart';
import 'package:flutter3d_game_platformer/flutter3d_game_platformer.dart';
import 'package:platformer/kinds.dart';
import 'package:platformer/tape.dart';

/// [asset] read from disk and staged, ready to step.
final class StagedRun {
  /// The level at [asset], or [level] when given — a test that changes the
  /// document hands it in.
  StagedRun(this.asset, {Level? level})
    : level =
          level ??
          Level.fromJson(
            jsonDecode(File(asset).readAsStringSync()) as Map<String, Object?>,
          ) {
    final world = CollisionWorld(properties: platformerWorld);
    this.level.addTo(world);
    run = stagePlatformer(
      this.level,
      world,
      input: input,
      registry: gameRegistry(),
    );
  }

  /// Where the level came from.
  final String asset;

  /// The document.
  final Level level;

  /// What the runner reads.
  final InputState input = InputState();

  /// The genre's staging of it.
  late final PlatformerStaged run;

  /// One step of [tape] through [player]; answers the check due, if any.
  Vector3? play(TapePlayer player) {
    run.sim.cameraYaw = player.begin();
    run.sim.step(1.0 / 60.0);
    return player.end();
  }
}

/// The tape at [path].
Tape readTape(String path) => Tape.decode(File(path).readAsStringSync());
```

</details>

#### Шаг 13. готовый код `test/tapes/record_tapes.dart`

Создайте файл `test/tapes/record_tapes.dart` и вставьте в него готовый код:

<details><summary>test/tapes/record_tapes.dart · готовый код, 57 строк — запись ленты: маршрут «Паркура»</summary>

```dart
/// Records the tapes the playthrough tests play, with no device: a route of
/// held keys is run on the level headless, and every half second the tape
/// writes down where the runner was.
///
///     flutter test test/tapes/record_tapes.dart
///
/// Not a _test.dart file, so a plain `flutter test` plays the tapes and does
/// not write them again.
library;

import 'dart:io';

import 'package:flutter3d_game_platformer/flutter3d_game_platformer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:platformer/tape.dart';
import 'package:vector_math/vector_math.dart';

import '../support/headless_run.dart';

/// Forward, and forward with jump held: bits of [tapeActions].
const int run = 1;
const int jump = 1 | 1 << 5;

/// The Parkour course is straight along +z: so many steps of each, yaw 0.
const List<(int, int)> parkourRoute = <(int, int)>[
  (137, run), (29, jump), (84, run), (22, jump), (174, run), (22, jump),
  (18, run), (22, jump), (18, run), (22, jump), (153, run), (22, jump),
  (1, run), (23, jump), (11, run),
];

/// Runs [steps] of input on [stage] and keeps them, with the checks, as a tape.
Tape _taped(StagedRun stage, List<TapeStep> steps) {
  final player = TapePlayer(
    Tape(level: stage.asset, steps: steps, checks: const <Vector3>[]),
    stage.input,
  );
  final checks = <Vector3>[];
  while (!player.done) {
    stage.play(player);
    if (player.at % tapeCheckEvery == 0) {
      checks.add(stage.run.runner.body.position.clone());
    }
  }
  return Tape(level: stage.asset, steps: steps, checks: checks);
}

void main() {
  test('parkour', () {
    final stage = StagedRun('assets/levels/parkour.json');
    final tape = _taped(stage, <TapeStep>[
      for (final (count, held) in parkourRoute)
        for (var i = 0; i < count; i++) (held: held, yaw: 0.0),
    ]);
    expect(stage.run.sim.state, RunState.finished);
    File('test/tapes/parkour.json').writeAsStringSync(tape.encode());
  });
}
```

</details>

#### Шаг 14. готовый код `test/parkour_playthrough_test.dart`

Создайте файл `test/parkour_playthrough_test.dart` и вставьте в него готовый код:

<details><summary>test/parkour_playthrough_test.dart · готовый код, 60 строк — прохождение «Паркура» по ленте</summary>

```dart
/// The Parkour course played to its exit from a tape, with nothing drawn:
/// the tape was recorded on the course, and a course that changes under it is
/// caught at the step where the run went another way.
library;

import 'package:flutter3d_game/flutter3d_game.dart';
import 'package:flutter3d_game_platformer/flutter3d_game_platformer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:platformer/tape.dart';

import 'support/headless_run.dart';

/// Plays [tape] on [run]; answers the step it parted from the tape at, or
/// null if it never did.
int? playOut(StagedRun run, Tape tape) {
  final player = TapePlayer(tape, run.input);
  while (!player.done && run.run.sim.state != RunState.finished) {
    final expected = run.play(player);
    if (expected == null) continue;
    final got = run.run.runner.position;
    if (got.distanceTo(expected) > 0.5) return player.at;
  }
  return null;
}

void main() {
  final tape = readTape('test/tapes/parkour.json');

  test('the tape runs the course to the exit inside ninety seconds', () {
    final run = StagedRun(tape.level);
    final parted = playOut(run, tape);
    expect(
      parted,
      isNull,
      reason: 'the run went another way at step $parted, at '
          '${run.run.runner.position}',
    );
    expect(run.run.sim.state, RunState.finished);
    expect(run.run.sim.elapsedSeconds, lessThan(90.0));
  });

  test('a course without its spring is caught at the step it goes wrong', () {
    final level = StagedRun(tape.level).level;
    final springless = Level.fromJson(
      level.toJson()..update(
        'entities',
        (Object? all) => <Object?>[
          for (final e in all! as List<Object?>)
            if ((e! as Map<String, Object?>)['type'] != 'spring') e,
        ],
      ),
    );
    final run = StagedRun(tape.level, level: springless);
    final parted = playOut(run, tape);
    expect(parted, isNotNull, reason: 'a missing spring went unnoticed');
    // The spring is about five seconds in: the step says so.
    expect(parted, inInclusiveRange(240, 420));
    expect(run.run.sim.state, isNot(RunState.finished));
  });
}
```

</details>

#### Шаг 15. готовый код `test/frame_test.dart`

Создайте файл `test/frame_test.dart` и вставьте в него готовый код:

<details><summary>test/frame_test.dart · готовый код, 52 строки — кадр трассы на CPU без видеокарты</summary>

```dart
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
```

</details>

Запуск:

```sh
mise exec flutter@3.50.2 -- flutter test
```

Проверить глазами: все тесты зелёные, включая прохождение `parkour_playthrough_test` и кадр `frame_test` без GPU.

Как сделаны уровни: каждый описан кодом в `tool/levels/*.dart` (коробки, свет, предметы) и сохранён командой `dart tool/levels/<имя>.dart` в `assets/levels/`; на сцене это не нужно, JSON берётся как ассет.
