# Хранитель огня: Flame поверх flutter3d, по шагам

Код: <https://github.com/pleiondev/flutter3d-voronezh-meetup/tree/main/ember_keeper>

Подробный разбор кода по вехам — почему всё устроено так и как это работает: [docs/WALKTHROUGH.md](docs/WALKTHROUGH.md).

Игра на Flame и flutter3d, написанная со сцены за шесть вех. Каждая веха — ветка `ember/step-NN-имя` (на каждой лежат все три игры репозитория, меняется только папка `ember_keeper/`); первая, `ember/step-00-flutter-app`, — это просто `flutter create`, а каждая следующая получается из предыдущей правками из этого README, сверху вниз.

В каждой вехе код игры — `lib/main.dart` и `lib/game.dart`: сцена, правила, ввод, свет и эффекты — открыт и идёт по шагам. Вспомогательное (остров, внешний вид, HUD, тесты) — в свёрнутых блоках «готовый код», его вставляют копированием. Модели и ленты — ассеты, одна команда `git checkout` из ветки вехи.

Как читать шаги. Перед каждым блоком кода написано, какой файл и куда:

- «Создайте файл `X` и вставьте в него [готовый код]» — новый файл; «Сотрите всё в `X` и вставьте» — файл уже есть, его содержимое заменяется.
- «В `X` найдите строку `…` и вставьте после неё / перед ней / замените / удалите» и блок `diff`: строки с пробелом в начале — то, что уже есть в файле (вместе оно встречается ровно один раз), с «-» — удалить, с «+» — вставить. Ниже «Новый вариант» — то же место целиком после правки: можно скопировать поверх.
- «Выполните в корне проекта» — команды: `flutter pub get`, `git checkout ember/step-NN-… -- …` только для ассетов (модели, ленты). Исходники из веток не берутся.

Команды README выполняются в папке `ember_keeper/`. Догнать любую веху: `tool/goto.sh NN` (несохранённое уходит в ветку `live/ember-<время>`; после `git clone` скрипт сам заводит местные ветки вех). Flutter здесь — `mise exec flutter@3.50.2 -- flutter` (в README просто `flutter`). Пакеты — с pub.dev: flutter3d, `flutter3d_build` и мост `flame_flutter3d`, все `^1.0.0-rc.4`.

Проверка: `tool/check.sh` — анализ и тесты каждой ветки и главное: `dart tool/apply_steps.dart` применяет правки этого README к ветке шага N−1 так, как это сделал бы человек, после каждого подшага проект анализируется, и в конце дерево сравнивается с веткой шага N. Быстро, без анализа и тестов: `QUICK=1 tool/check.sh`. README собирается из `snippets/NN-имя.md`: `dart tool/readme.dart`. Расписание показа — в `CHEATSHEET.md`.

## Оглавление

<!-- toc -->
- [00 · Flutter-приложение](#step-00) — стандартный счётчик Flutter
- [01 · аркада «лови шары»](#step-01) — игра «лови шары» на Flame поверх 3D: Flame рисует счёт, flutter3d — ловца, шары и свет
- [02 · остров и хранитель](#step-02) — остров в море, хранитель — модель со скелетом — бежит стрелками, камера плавно едет следом
- [03 · угольки](#step-03) — тлеющие угольки по острову, подбор столкновениями моста, HUD Flame
- [04 · жаровни](#step-04) — пять жаровен; три уголька — и жаровня вспыхивает: огонь, искры, дым и свет
- [05 · ночь и огоньки](#step-05) — за 90 секунд день становится ночью; огоньки крадут угольки, свет жаровен их гонит
- [06 · тест партии и web](#step-06) — лента ввода, тест целой партии без окна и GPU, автопилот и web-сборка
<!-- /toc -->

<a id="step-00"></a>

## 00 · Flutter-приложение

Что появится: стандартный счётчик Flutter.

Ветка `ember/step-00-flutter-app` — ровно то, что пишет `flutter create` (первый коммит ветки, который трогает папку `ember_keeper/`), и второй коммит с этим README, `snippets/`, `tool/` и `docs/`. Догнать готовое: `tool/goto.sh 00`.

Код вехи: <https://github.com/pleiondev/flutter3d-voronezh-meetup/tree/ember/step-00-flutter-app/ember_keeper>

![00 · Flutter-приложение](docs/steps/00-template.png)

Создать проект с нуля — так сделана ветка:

```sh
mise exec flutter@3.50.2 -- flutter create --platforms=macos,web ember_keeper
cd ember_keeper
```

Запуск:

```sh
mise exec flutter@3.50.2 -- flutter test
mise exec flutter@3.50.2 -- flutter run -d macos   # или -d chrome
```

Проверить глазами: «You have pushed the button this many times», «+» прибавляет единицу.

<a id="step-01"></a>

## 01 · аркада «лови шары»

Что появится: игра «лови шары» на Flame поверх 3D: Flame рисует счёт, flutter3d — ловца, шары и свет.

Ветка `ember/step-01-arcade` — это `ember/step-00-flutter-app` плюс правки ниже. Догнать готовое: `tool/goto.sh 01`.

Код вехи: <https://github.com/pleiondev/flutter3d-voronezh-meetup/tree/ember/step-01-arcade/ember_keeper>

Сравнить с прошлой вехой: <https://github.com/pleiondev/flutter3d-voronezh-meetup/compare/ember/step-00-flutter-app...ember/step-01-arcade>

![01 · аркада «лови шары»](docs/steps/01-arcade.png)

Ассетов нет. Готовый код: 3 файла (вставить). Вживую: 19 вставок, 168 строк кода игры.

Эффекты движка — что увидим:

- направленный свет (`LightNode`) — шары и ловец освещены с одной стороны.

### Пакеты

Движок и мост с pub.dev, папка шейдеров в ассетах, на macOS — Impeller и Flutter GPU.

#### Шаг 1. вставка в `.gitignore`

В `.gitignore` найдите строку `.widget_preview/` и вставьте после неё строки «+»:

```diff
 .widget_preview/
+
+# flutter3d: shaders and models the build hook generates.
+/flutter3d_generated/
```

Новый вариант:

```
.widget_preview/

# flutter3d: shaders and models the build hook generates.
/flutter3d_generated/
```

#### Шаг 2. вставка в `macos/Runner/Info.plist`

В `macos/Runner/Info.plist` найдите строку `<dict>` и вставьте после неё строки «+»:

```diff
 <dict>
+	<key>FLTEnableFlutterGPU</key>
+	<true/>
+	<key>FLTEnableImpeller</key>
+	<true/>
 	<key>CFBundleDevelopmentRegion</key>
```

Новый вариант:

```xml
<dict>
	<key>FLTEnableFlutterGPU</key>
	<true/>
	<key>FLTEnableImpeller</key>
	<true/>
	<key>CFBundleDevelopmentRegion</key>
```

#### Шаг 3. вставка в `pubspec.yaml`

В `pubspec.yaml` найдите строку `dev_dependencies:` и вставьте перед ней строки «+»:

```diff
 
+  # Flame, the bridge and the 3D engine under it.
+  flame: ^1.38.2
+  flame_flutter3d: ^1.0.0-rc.4
+  flutter3d: ^1.0.0-rc.4
+
 dev_dependencies:
```

Новый вариант:

```yaml

  # Flame, the bridge and the 3D engine under it.
  flame: ^1.38.2
  flame_flutter3d: ^1.0.0-rc.4
  flutter3d: ^1.0.0-rc.4

dev_dependencies:
```

#### Шаг 4. вставка в `pubspec.yaml`

В `pubspec.yaml` найдите строку `flutter_lints: ^6.0.0` и вставьте после неё строки «+»:

```diff
   flutter_lints: ^6.0.0
+  flutter3d_build: ^1.0.0-rc.4
 
```

Новый вариант:

```yaml
  flutter_lints: ^6.0.0
  flutter3d_build: ^1.0.0-rc.4

```

#### Шаг 5. вставка в `pubspec.yaml`

В `pubspec.yaml` найдите строку `uses-material-design: true` и вставьте после неё строки «+»:

```diff
   uses-material-design: true
+  assets:
+    - flutter3d_generated/
+    - flutter3d_generated/shaders/
 
```

Новый вариант:

```yaml
  uses-material-design: true
  assets:
    - flutter3d_generated/
    - flutter3d_generated/shaders/

```

#### Шаг 6. Команда: пакеты с pub.dev

Выполните в корне проекта:

```sh
flutter pub get
```

### Готовый код

В нём: хук сборки шейдеров `hook/build.dart` и внешний вид `lib/looks.dart` — свет, меши и материалы ловца и шаров.

#### Шаг 7. готовый код `hook/build.dart`

<details><summary>hook/build.dart · готовый код, 8 строк — The build runs these from dev_dependencies; nothing here ships</summary>

Создайте файл `hook/build.dart` и вставьте в него готовый код:

```dart
// The build runs these from dev_dependencies; nothing here ships.
// ignore_for_file: depend_on_referenced_packages
import 'package:flutter3d_build/flutter3d_build.dart';
import 'package:hooks/hooks.dart';

void main(List<String> arguments) async {
  await build(arguments, buildAssets);
}
```

</details>

#### Шаг 8. готовый код `lib/looks.dart`

<details><summary>lib/looks.dart · готовый код, 37 строк — Как выглядит аркада: свет, ловец и шары — меши и материалы</summary>

Создайте файл `lib/looks.dart` и вставьте в него готовый код:

```dart
/// Как выглядит аркада: свет, ловец и шары — меши и материалы.
library;

import 'package:flutter3d/flutter3d.dart';

/// Солнце сбоку и сверху: около 14 500 лк, пасмурный полдень.
LightNode arcadeLight() =>
    LightNode(intensity: 14476.0)..setLocalForward(Vector3(-0.3, -0.6, -1.0));

/// Ловец: голубая плашка.
MeshNode catcherNode(GraphicsDevice device) => MeshNode(
  DeviceMesh.upload(device, CuboidShape(size: Vector3(1.8, 0.3, 0.8)).build()),
  RenderMaterial(
    name: 'catcher',
    baseColor: LinearColor.fromSrgb(0.3, 0.6, 0.95, 1.0),
    roughness: 0.4,
  ),
);

/// Шары: один меш и один материал на все, каждый шар — узел, рисующий их.
final class OrbLook {
  /// Меш и материал шара на [device].
  OrbLook(GraphicsDevice device)
    : mesh = DeviceMesh.upload(device, const SphereShape(radius: 0.3).build()),
      material = RenderMaterial(
        name: 'orb',
        baseColor: LinearColor.fromSrgb(1.0, 0.62, 0.2, 1.0),
        metallic: 0.2,
        roughness: 0.3,
      );

  final DeviceMesh mesh;
  final RenderMaterial material;

  /// Узел ещё одного шара.
  MeshNode node() => MeshNode(mesh, material);
}
```

</details>

### Сцена: виджет, игра, камера и свет

Счётчик уступает игре: `Flutter3dFlameWidget` рисует сцену flutter3d, а поверх — Flame. Игра строит свой мир в `onOpen3d`. Запуск — тёмный экран со светом.

#### Шаг 9. `lib/main.dart` заново

Сотрите всё в `lib/main.dart` и вставьте:

```dart
/// «Лови шары»: игра Flame, нарисованная flutter3d. Flame сверху,
/// flutter3d снизу, один игровой цикл на двоих.
library;

import 'package:flame/game.dart';
import 'package:flame_flutter3d/flame_flutter3d.dart';
import 'package:flutter3d/flutter3d.dart';
import 'package:material_ui/material_ui.dart';

import 'looks.dart';

void main() => runApp(const ArcadeApp());

class ArcadeApp extends StatelessWidget {
  const ArcadeApp({super.key});

  @override
  Widget build(BuildContext context) => const MaterialApp(
    title: 'ember_keeper',
    debugShowCheckedModeBanner: false,
    home: ArcadeScreen(),
  );
}

class ArcadeScreen extends StatefulWidget {
  const ArcadeScreen({super.key});

  @override
  State<ArcadeScreen> createState() => _ArcadeScreenState();
}

class _ArcadeScreenState extends State<ArcadeScreen> {
  // Одна игра на весь экран: созданная в build, она начиналась бы заново.
  final ArcadeGame _game = ArcadeGame();

  @override
  Widget build(BuildContext context) =>
      Scaffold(body: Flutter3dFlameWidget(game: _game));
}

/// Игра. Мир у неё свой: [onOpen3d] строит его на устройстве виджета,
/// а [update] Flame его играет.
class ArcadeGame extends FlameGame with HasFlutter3d {
  @override
  CameraNode createCamera3d() => CameraNode(name: 'eye')
    ..setPosition(0.0, 0.0, 10.0)
    ..lookAt(Vector3.zero());

  @override
  void onOpen3d() {
    clearColor = LinearColor.fromSrgb(0.04, 0.05, 0.09);
    scene.add(arcadeLight());
  }
}
```

#### Шаг 10. Команда: убрать тест счётчика

Тест из `flutter create` ищет счётчик; тест игры появится в конце вехи.

Выполните в корне проекта:

```sh
rm test/widget_test.dart
```

### Ловец — компонент Flame в 3D

Ловец — `Object3dComponent`: позицию задаёт Flame, мост переносит её в сцену через `BridgePlane`. HUD — обычный `TextComponent` Flame.

#### Шаг 11. вставка в `lib/main.dart`

В `lib/main.dart` найдите строку `import 'package:flame/game.dart';` и вставьте перед ней строки «+»:

```diff
 
+import 'package:flame/components.dart';
 import 'package:flame/game.dart';
```

Новый вариант:

```dart

import 'package:flame/components.dart';
import 'package:flame/game.dart';
```

#### Шаг 12. вставка в `lib/main.dart`

В `lib/main.dart` найдите строку `class ArcadeGame extends FlameGame with HasFlutter3d {` и вставьте после неё строки «+»:

```diff
 class ArcadeGame extends FlameGame with HasFlutter3d {
+  /// (x, y) Flame — это (x, -y, 0) сцены: задник лицом к камере, в метрах.
+  static final BridgePlane plane = BridgePlane.backdrop();
+
+  /// Где бегает ловец и докуда, в метрах.
+  static const double catcherY = 3.0;
+  static const double halfWidth = 4.0;
+
+  late final Object3dComponent _catcher;
+  final TextComponent hud = TextComponent(
+    text: 'Catch the orbs',
+    position: Vector2(16.0, 16.0),
+  );
+  int score = 0;
+  int missed = 0;
+
   @override
```

Новый вариант:

```dart
class ArcadeGame extends FlameGame with HasFlutter3d {
  /// (x, y) Flame — это (x, -y, 0) сцены: задник лицом к камере, в метрах.
  static final BridgePlane plane = BridgePlane.backdrop();

  /// Где бегает ловец и докуда, в метрах.
  static const double catcherY = 3.0;
  static const double halfWidth = 4.0;

  late final Object3dComponent _catcher;
  final TextComponent hud = TextComponent(
    text: 'Catch the orbs',
    position: Vector2(16.0, 16.0),
  );
  int score = 0;
  int missed = 0;

  @override
```

#### Шаг 13. вставка в `lib/main.dart`

В `lib/main.dart` найдите строку `scene.add(arcadeLight());` и вставьте после неё строки «+»:

```diff
     scene.add(arcadeLight());
+    // Компонент Flame, нарисованный в 3D: Flame двигает, мост переносит в сцену.
+    _catcher = Object3dComponent(
+      node: catcherNode(device),
+      scene: scene,
+      plane: plane,
+      direction: SyncDirection.flameToScene,
+      position: Vector2(0.0, catcherY),
+    );
+    addAll(<Component>[_catcher, hud]);
   }
```

Новый вариант:

```dart
    scene.add(arcadeLight());
    // Компонент Flame, нарисованный в 3D: Flame двигает, мост переносит в сцену.
    _catcher = Object3dComponent(
      node: catcherNode(device),
      scene: scene,
      plane: plane,
      direction: SyncDirection.flameToScene,
      position: Vector2(0.0, catcherY),
    );
    addAll(<Component>[_catcher, hud]);
  }
```

### Клавиши двигают ловца

Ввод — `KeyboardEvents` Flame; шаг игры — в `update` Flame.

#### Шаг 14. вставка в `lib/main.dart`

В `lib/main.dart` найдите строку `import 'package:flame/components.dart';` и вставьте после неё строки «+»:

```diff
 import 'package:flame/components.dart';
+import 'package:flame/events.dart' show KeyboardEvents;
 import 'package:flame/game.dart';
```

Новый вариант:

```dart
import 'package:flame/components.dart';
import 'package:flame/events.dart' show KeyboardEvents;
import 'package:flame/game.dart';
```

#### Шаг 15. вставка в `lib/main.dart`

В `lib/main.dart` найдите строку `import 'package:flame_flutter3d/flame_flutter3d.dart';` и вставьте после неё строки «+»:

```diff
 import 'package:flame_flutter3d/flame_flutter3d.dart';
+import 'package:flutter/services.dart';
 import 'package:flutter3d/flutter3d.dart';
```

Новый вариант:

```dart
import 'package:flame_flutter3d/flame_flutter3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter3d/flutter3d.dart';
```

#### Шаг 16. замена в `lib/main.dart`

В `lib/main.dart` найдите строку `class ArcadeGame extends FlameGame with HasFlutter3d {` и замените строки «-» строками «+»:

```diff
 /// а [update] Flame его играет.
-class ArcadeGame extends FlameGame with HasFlutter3d {
+class ArcadeGame extends FlameGame with HasFlutter3d, KeyboardEvents {
   /// (x, y) Flame — это (x, -y, 0) сцены: задник лицом к камере, в метрах.
```

Новый вариант:

```dart
/// а [update] Flame его играет.
class ArcadeGame extends FlameGame with HasFlutter3d, KeyboardEvents {
  /// (x, y) Flame — это (x, -y, 0) сцены: задник лицом к камере, в метрах.
```

#### Шаг 17. вставка в `lib/main.dart`

В `lib/main.dart` найдите строку `int missed = 0;` и вставьте после неё строки «+»:

```diff
   int missed = 0;
 
+  /// -1, 0 или 1 от стрелок.
+  double _steer = 0.0;
+
   @override
   CameraNode createCamera3d() => CameraNode(name: 'eye')
```

Новый вариант:

```dart
  int missed = 0;

  /// -1, 0 или 1 от стрелок.
  double _steer = 0.0;

  @override
  CameraNode createCamera3d() => CameraNode(name: 'eye')
```

#### Шаг 18. вставка в `lib/main.dart`

В `lib/main.dart` найдите строку `}` и вставьте после неё строки «+»:

```diff
   }
+
+  @override
+  void update(double dt) {
+    if (has3d && isLoaded) _play(dt);
+    super.update(dt);
+  }
+
+  void _play(double dt) {
+    final x = _catcher.position.x;
+    final want = x + _steer;
+    final step = (want - x).clamp(-8.0 * dt, 8.0 * dt);
+    _catcher.position.x = (x + step).clamp(-halfWidth, halfWidth);
+  }
+
+  @override
+  KeyEventResult onKeyEvent(
+    KeyEvent event,
+    Set<LogicalKeyboardKey> keysPressed,
+  ) {
+    final left = keysPressed.contains(LogicalKeyboardKey.arrowLeft);
+    final right = keysPressed.contains(LogicalKeyboardKey.arrowRight);
+    _steer = (right ? 1.0 : 0.0) - (left ? 1.0 : 0.0);
+    return KeyEventResult.handled;
+  }
 }
```

Новый вариант:

```dart
  }

  @override
  void update(double dt) {
    if (has3d && isLoaded) _play(dt);
    super.update(dt);
  }

  void _play(double dt) {
    final x = _catcher.position.x;
    final want = x + _steer;
    final step = (want - x).clamp(-8.0 * dt, 8.0 * dt);
    _catcher.position.x = (x + step).clamp(-halfWidth, halfWidth);
  }

  @override
  KeyEventResult onKeyEvent(
    KeyEvent event,
    Set<LogicalKeyboardKey> keysPressed,
  ) {
    final left = keysPressed.contains(LogicalKeyboardKey.arrowLeft);
    final right = keysPressed.contains(LogicalKeyboardKey.arrowRight);
    _steer = (right ? 1.0 : 0.0) - (left ? 1.0 : 0.0);
    return KeyEventResult.handled;
  }
}
```

### Шары падают, счёт

Шары создаются и падают в том же `update`; пойманный считается, пропущенный — тоже.

#### Шаг 19. вставка в `lib/main.dart`

В `lib/main.dart` найдите строку `import 'package:flame/components.dart';` и вставьте перед ней строки «+»:

```diff
 
+import 'dart:math' as math;
+
 import 'package:flame/components.dart';
```

Новый вариант:

```dart

import 'dart:math' as math;

import 'package:flame/components.dart';
```

#### Шаг 20. вставка в `lib/main.dart`

В `lib/main.dart` найдите строку `class ArcadeGame extends FlameGame with HasFlutter3d, KeyboardEvents {` и вставьте после неё строки «+»:

```diff
 class ArcadeGame extends FlameGame with HasFlutter3d, KeyboardEvents {
+  /// [seed] решает, где падают шары: тест видит ту же игру дважды.
+  ArcadeGame({int seed = 1}) : _random = math.Random(seed);
+
   /// (x, y) Flame — это (x, -y, 0) сцены: задник лицом к камере, в метрах.
```

Новый вариант:

```dart
class ArcadeGame extends FlameGame with HasFlutter3d, KeyboardEvents {
  /// [seed] решает, где падают шары: тест видит ту же игру дважды.
  ArcadeGame({int seed = 1}) : _random = math.Random(seed);

  /// (x, y) Flame — это (x, -y, 0) сцены: задник лицом к камере, в метрах.
```

#### Шаг 21. вставка в `lib/main.dart`

В `lib/main.dart` найдите строку `double _steer = 0.0;` и вставьте после неё строки «+»:

```diff
   double _steer = 0.0;
 
+  final math.Random _random;
+  late final OrbLook _orbLook;
+  final List<Object3dComponent> orbs = <Object3dComponent>[];
+  double _untilNext = 0.0;
+
   @override
   CameraNode createCamera3d() => CameraNode(name: 'eye')
```

Новый вариант:

```dart
  double _steer = 0.0;

  final math.Random _random;
  late final OrbLook _orbLook;
  final List<Object3dComponent> orbs = <Object3dComponent>[];
  double _untilNext = 0.0;

  @override
  CameraNode createCamera3d() => CameraNode(name: 'eye')
```

#### Шаг 22. вставка в `lib/main.dart`

В `lib/main.dart` найдите строку `addAll(<Component>[_catcher, hud]);` и вставьте после неё строки «+»:

```diff
     addAll(<Component>[_catcher, hud]);
+    _orbLook = OrbLook(device);
   }
```

Новый вариант:

```dart
    addAll(<Component>[_catcher, hud]);
    _orbLook = OrbLook(device);
  }
```

#### Шаг 23. вставка в `lib/main.dart`

В `lib/main.dart` найдите строку `_catcher.position.x = (x + step).clamp(-halfWidth, halfWidth);` и вставьте после неё строки «+»:

```diff
     _catcher.position.x = (x + step).clamp(-halfWidth, halfWidth);
+
+    _untilNext -= dt;
+    if (_untilNext <= 0.0) {
+      _untilNext = 0.9;
+      final orb = Object3dComponent(
+        node: _orbLook.node(),
+        scene: scene,
+        plane: plane,
+        direction: SyncDirection.flameToScene,
+        position: Vector2((_random.nextDouble() * 2.0 - 1.0) * 3.5, -4.5),
+      );
+      orbs.add(orb);
+      add(orb);
+    }
+    // Чем больше счёт, тем быстрее падают.
+    final fall = (3.0 + 0.1 * score) * dt;
+    for (final orb in List<Object3dComponent>.of(orbs)) {
+      orb.position.y += fall;
+      final caught =
+          (orb.position.y - catcherY).abs() <= 0.3 &&
+          (orb.position.x - _catcher.position.x).abs() < 1.0;
+      if (caught) score++;
+      if (caught || orb.position.y > catcherY + 1.5) {
+        if (!caught) missed++;
+        orbs.remove(orb);
+        orb.removeFromParent();
+      }
+    }
+    hud.text = 'Score $score    Missed $missed';
   }
```

Новый вариант:

```dart
    _catcher.position.x = (x + step).clamp(-halfWidth, halfWidth);

    _untilNext -= dt;
    if (_untilNext <= 0.0) {
      _untilNext = 0.9;
      final orb = Object3dComponent(
        node: _orbLook.node(),
        scene: scene,
        plane: plane,
        direction: SyncDirection.flameToScene,
        position: Vector2((_random.nextDouble() * 2.0 - 1.0) * 3.5, -4.5),
      );
      orbs.add(orb);
      add(orb);
    }
    // Чем больше счёт, тем быстрее падают.
    final fall = (3.0 + 0.1 * score) * dt;
    for (final orb in List<Object3dComponent>.of(orbs)) {
      orb.position.y += fall;
      final caught =
          (orb.position.y - catcherY).abs() <= 0.3 &&
          (orb.position.x - _catcher.position.x).abs() < 1.0;
      if (caught) score++;
      if (caught || orb.position.y > catcherY + 1.5) {
        if (!caught) missed++;
        orbs.remove(orb);
        orb.removeFromParent();
      }
    }
    hud.text = 'Score $score    Missed $missed';
  }
```

### Палец и мышь

Палец или мышь: точка экрана проецируется на плоскость моста.

#### Шаг 24. замена в `lib/main.dart`

В `lib/main.dart` найдите строку `Widget build(BuildContext context) =>` и замените строки «-» строками «+»:

```diff
   @override
-  Widget build(BuildContext context) =>
-      Scaffold(body: Flutter3dFlameWidget(game: _game));
+  Widget build(BuildContext context) => Scaffold(
+    // Listener ничего не отнимает у Flame: тот сверху и слышит каждый палец.
+    body: Listener(
+      onPointerDown: (PointerDownEvent e) => _game.aimAt(e.localPosition),
+      onPointerMove: (PointerMoveEvent e) => _game.aimAt(e.localPosition),
+      child: Flutter3dFlameWidget(game: _game),
+    ),
+  );
 }
```

Новый вариант:

```dart
  @override
  Widget build(BuildContext context) => Scaffold(
    // Listener ничего не отнимает у Flame: тот сверху и слышит каждый палец.
    body: Listener(
      onPointerDown: (PointerDownEvent e) => _game.aimAt(e.localPosition),
      onPointerMove: (PointerMoveEvent e) => _game.aimAt(e.localPosition),
      child: Flutter3dFlameWidget(game: _game),
    ),
  );
}
```

#### Шаг 25. вставка в `lib/main.dart`

В `lib/main.dart` найдите строку `double _untilNext = 0.0;` и вставьте после неё строки «+»:

```diff
   double _untilNext = 0.0;
 
+  /// Куда палец или мышь просили ловца, в метрах.
+  double? _aim;
+
   @override
   CameraNode createCamera3d() => CameraNode(name: 'eye')
```

Новый вариант:

```dart
  double _untilNext = 0.0;

  /// Куда палец или мышь просили ловца, в метрах.
  double? _aim;

  @override
  CameraNode createCamera3d() => CameraNode(name: 'eye')
```

#### Шаг 26. вставка в `lib/main.dart`

В `lib/main.dart` найдите строку `}` и вставьте после неё строки «+»:

```diff
   }
 
+  /// Ловец идёт под точку [screen] холста игры.
+  void aimAt(Offset screen) {
+    if (!has3d) return;
+    _aim = projector.onPlane(Vector2(screen.dx, screen.dy), plane)?.x;
+  }
+
   @override
   void update(double dt) {
```

Новый вариант:

```dart
  }

  /// Ловец идёт под точку [screen] холста игры.
  void aimAt(Offset screen) {
    if (!has3d) return;
    _aim = projector.onPlane(Vector2(screen.dx, screen.dy), plane)?.x;
  }

  @override
  void update(double dt) {
```

#### Шаг 27. замена в `lib/main.dart`

В `lib/main.dart` найдите строку `final want = x + _steer;` и замените строки «-» строками «+»:

```diff
     final x = _catcher.position.x;
-    final want = x + _steer;
+    final want = _aim ?? x + _steer;
     final step = (want - x).clamp(-8.0 * dt, 8.0 * dt);
```

Новый вариант:

```dart
    final x = _catcher.position.x;
    final want = _aim ?? x + _steer;
    final step = (want - x).clamp(-8.0 * dt, 8.0 * dt);
```

#### Шаг 28. вставка в `lib/main.dart`

В `lib/main.dart` найдите строку `_steer = (right ? 1.0 : 0.0) - (left ? 1.0 : 0.0);` и вставьте после неё строки «+»:

```diff
     _steer = (right ? 1.0 : 0.0) - (left ? 1.0 : 0.0);
+    if (_steer != 0.0) _aim = null;
     return KeyEventResult.handled;
```

Новый вариант:

```dart
    _steer = (right ? 1.0 : 0.0) - (left ? 1.0 : 0.0);
    if (_steer != 0.0) _aim = null;
    return KeyEventResult.handled;
```

### Тест

Игра без окна: шары падают, счёт растёт, приложение открывается.

#### Шаг 29. готовый код `test/widget_test.dart`

<details><summary>test/widget_test.dart · готовый код, 57 строк — The game played with no window, and the application opened on the</summary>

Создайте файл `test/widget_test.dart` и вставьте в него готовый код:

```dart
/// The game played with no window, and the application opened on the
/// software device `flutter test` has.
///
///     flutter test
library;

import 'package:flame_flutter3d/flame_flutter3d.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ember_keeper/main.dart';

void main() {
  testWidgets('orbs fall, and the score or the misses count them', (
    WidgetTester tester,
  ) async {
    tester.view
      ..physicalSize = const Size(320, 240)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final game = ArcadeGame();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Flutter3dFlameWidget(game: game),
      ),
    );

    // The device opens and Flame loads the game asynchronously.
    for (var i = 0; i < 100 && !(game.has3d && game.isLoaded); i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(microseconds: 16667));
    }
    expect(game.has3d, isTrue, reason: 'the 3D layer never opened');
    expect(game.scene.meshes, isNotEmpty);

    // Five seconds of play, a sixtieth at a time.
    for (var i = 0; i < 300; i++) {
      game.update(1 / 60);
    }
    expect(game.score + game.missed, greaterThan(0));
    expect(game.hud.text, contains('Score'));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('the application opens', (WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(320, 240)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const ArcadeApp());
    await tester.pump();
    expect(find.byType(Flutter3dFlameWidget), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
```

</details>

Запуск:

```sh
flutter run -d macos
```

Проверить глазами: шары падают сверху, стрелки или мышь двигают ловца, счёт «Score / Missed» рисует Flame поверх 3D.

<a id="step-02"></a>

## 02 · остров и хранитель

Что появится: остров в море, хранитель — модель со скелетом — бежит стрелками, камера плавно едет следом.

Ветка `ember/step-02-island` — это `ember/step-01-arcade` плюс правки ниже. Догнать готовое: `tool/goto.sh 02`.

Код вехи: <https://github.com/pleiondev/flutter3d-voronezh-meetup/tree/ember/step-02-island/ember_keeper>

Сравнить с прошлой вехой: <https://github.com/pleiondev/flutter3d-voronezh-meetup/compare/ember/step-01-arcade...ember/step-02-island>

![02 · остров и хранитель](docs/steps/02-island.png)

Ассеты: одна команда. Готовый код: 5 файлов (вставить). Вживую: 15 вставок, 268 строк кода игры.

Эффекты движка — что увидим:

- небо и туман с дымкой у горизонта;
- мягкие тени солнца (`directionalLightRadius`, радианы);
- ambient occlusion (GTAO) в складках и у камней;
- вода `LiquidLook`: рябь, небо по Френелю, дорожка солнца, пена;
- каустики на дне — `SeabedLook`;
- отражения в море — `PlanarReflectorNode`;
- скелетная анимация хранителя и bloom.

### Ассеты

Модели и ленты — файлы, их не набирают.

#### Шаг 1. Команда: ассеты вехи

Выполните в корне проекта:

```sh
git checkout ember/step-02-island -- \
  assets/CREDITS.md \
  assets/models/keeper.glb \
  assets/models/pine.glb \
  assets/models/rock.glb
```

### Пакеты

Новые пакеты и ассеты в pubspec.

#### Шаг 2. вставка в `pubspec.yaml`

В `pubspec.yaml` найдите строку `flutter3d: ^1.0.0-rc.4` и вставьте после неё строки «+»:

```diff
   flutter3d: ^1.0.0-rc.4
+  # Материал воды и дна: LiquidLook и SeabedLook.
+  flutter3d_effects: ^1.0.0-rc.4
+  flutter3d_game: ^1.0.0-rc.4
 
```

Новый вариант:

```yaml
  flutter3d: ^1.0.0-rc.4
  # Материал воды и дна: LiquidLook и SeabedLook.
  flutter3d_effects: ^1.0.0-rc.4
  flutter3d_game: ^1.0.0-rc.4

```

#### Шаг 3. вставка в `pubspec.yaml`

В `pubspec.yaml` найдите строку `flutter_lints: ^6.0.0` и вставьте после неё строки «+»:

```diff
   flutter_lints: ^6.0.0
+  flame_test: ^2.3.1
+  flutter3d_cpu: ^1.0.0-rc.4
   flutter3d_build: ^1.0.0-rc.4
```

Новый вариант:

```yaml
  flutter_lints: ^6.0.0
  flame_test: ^2.3.1
  flutter3d_cpu: ^1.0.0-rc.4
  flutter3d_build: ^1.0.0-rc.4
```

#### Шаг 4. вставка в `pubspec.yaml`

В `pubspec.yaml` найдите строку `assets:` и вставьте после неё строки «+»:

```diff
   assets:
+    - assets/models/
     - flutter3d_generated/
```

Новый вариант:

```yaml
  assets:
    - assets/models/
    - flutter3d_generated/
```

#### Шаг 5. Команда: пакеты с pub.dev

Выполните в корне проекта:

```sh
flutter pub get
```

### Готовый код и код игры

В нём: остров `lib/island.dart` (рельеф, песок, трава, вода `LiquidLook`, дно `SeabedLook`), хранитель `lib/keeper.dart` и тесты.

#### Шаг 6. готовый код `lib/island.dart`

<details><summary>lib/island.dart · готовый код, 552 строки — Модель из `assets/models/[name].glb`, загруженная на [device]</summary>

Создайте файл `lib/island.dart` и вставьте в него готовый код:

```dart
import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data' show Uint32List;

import 'package:flame/components.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/painting.dart' show TextStyle;
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/widgets.dart' show Color, Paint;
import 'package:flutter3d/flutter3d.dart';
import 'package:flutter3d_effects/flutter3d_effects.dart'
    show LiquidLook, LiquidOptics, SeabedLook;

import 'game.dart';

/// Модель из `assets/models/[name].glb`, загруженная на [device].
Future<ModelAsset> loadModel(GraphicsDevice device, String name) async {
  final path = 'assets/models/$name.glb';
  final document = await decodeModelInIsolate(
    ModelLoadRequest(source: BundleAssetSource(path)),
  );
  return ModelAsset.fromDocument(document, device: device, name: path);
}

/// Камень у берега: где стоит и какой величины.
typedef Stone = ({double angle, double out, double size, double turn});

/// Остров, каким его видно: травяное плато, земляной откос, песчаный
/// берег, уходящий под воду, камни и сосны по кромке, море вокруг. Игра
/// знает о нём одно число, [EmberKeeperGame.islandRadius]; всё остальное —
/// картинка.
///
/// Вода — материал движка `LiquidLook` (`flutter3d_effects`): рябь, небо
/// в ней по Френелю, блик солнца, цвет по глубине и пена. Симуляции нет:
/// это неподвижная сетка, в вершинах которой записано то, что материал
/// читает, — глубина, течение и пена.
final class Island extends Component with HasGameReference<EmberKeeperGame> {
  /// Уровень воды, в метрах: чуть ниже травы.
  static const double sea = -0.7;

  /// Плато, по которому ходит хранитель, ровное до этого радиуса.
  static const double plateau = EmberKeeperGame.islandRadius - 0.4;

  /// Кромка берега на угле [angle]: неровная, но не ближе плато.
  static double coast(double angle) =>
      EmberKeeperGame.islandRadius +
      0.35 +
      0.3 * math.sin(3.0 * angle + 0.4) +
      0.18 * math.sin(5.0 * angle + 1.3) +
      0.1 * math.sin(11.0 * angle);

  /// Высота земли в точке сцены (x, z).
  static double height(double x, double z) {
    final r = math.sqrt(x * x + z * z);
    if (r <= plateau) return 0.0;
    final edge = coast(math.atan2(z, x));
    if (r <= edge) {
      // Земляной откос от плато до песка.
      final t = ((r - plateau) / (edge - plateau)).clamp(0.0, 1.0);
      return -0.55 * t * t * (3.0 - 2.0 * t);
    }
    if (r <= edge + 2.0) return -0.55 - 0.125 * (r - edge);
    // Дно уходит вниз, к тёмной воде.
    final t = ((r - edge - 2.0) / 8.0).clamp(0.0, 1.0);
    return -0.8 - 2.6 * t * t * (3.0 - 2.0 * t);
  }

  /// Камни по берегу, со своим зерном: случайностей партии не трогают.
  static final List<Stone> stones = () {
    final random = math.Random(7);
    return <Stone>[
      for (var i = 0; i < 14; i++)
        (
          angle: i / 14 * 2.0 * math.pi + random.nextDouble() * 0.3,
          out: 0.4 + random.nextDouble() * 2.2,
          size: 0.45 + random.nextDouble() * 0.9,
          turn: random.nextDouble() * 2.0 * math.pi,
        ),
    ];
  }();

  /// Где стоит камень [stone] на плоскости сцены (x, z).
  static Vector2 placeOf(Stone stone) {
    final r = coast(stone.angle) + stone.out;
    return Vector2(r * math.cos(stone.angle), r * math.sin(stone.angle));
  }

  late final MeshNode _water;
  late final MeshNode _seabed;
  late final MeshNode _deep;
  final List<MeshNode> _surf = <MeshNode>[];
  LiquidLook? _look;
  SeabedLook? _floor;
  bool _dressing = false;
  bool _dressed = false;
  bool _decorated = false;
  double _time = 0.0;

  /// Вода в своём материале, камни и сосны на местах: остров можно показать.
  bool get ready => _dressed && _decorated;

  @override
  void onLoad() {
    final device = game.device;
    final scene = game.scene;
    final (land, under) = _ground(device);
    _seabed = under;
    _water = _sea(device);
    _deep =
        MeshNode(
            DeviceMesh.upload(
              device,
              const DiscShape(radius: 1200.0, segments: 48).build(),
            ),
            RenderMaterial(name: 'deep', baseColor: _sandDeep),
            name: 'deep',
          )
          ..castsShadow = false
          ..setPosition(0.0, -3.4, 0.0);
    scene
      ..add(land)
      ..add(_seabed)
      ..add(_deep)
      ..add(_tufts(device))
      ..add(_water)
      // Зеркало в плоскости моря: остров, хранитель и огни отражаются в воде,
      // слабо сверху и почти целиком у горизонта (F0 воды — 0,02).
      ..add(
        PlanarReflectorNode(surfaces: <MeshNode>[_water], reflectance: 0.02)
          ..setPosition(0.0, sea, 0.0),
      );
    // Прибой: две полосы пены у кромки, набегают по очереди.
    for (var i = 0; i < 2; i++) {
      final surf = _foamRing(device);
      _surf.add(surf);
      scene.add(surf);
    }
    // Камни и сосны догружаются сами: остров уже есть, они появятся.
    unawaited(_decorate(device, scene).whenComplete(() => _decorated = true));
    game.camera.viewport.add(Curtain(this));
  }

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;
    // Материал воды ставят шейдеры рендерера: ждём, пока он появится.
    final drawing = game.renderer;
    if (drawing != null && !_dressing) {
      _dressing = true;
      unawaited(_dressWater(drawing));
    }
    for (var i = 0; i < _surf.length; i++) {
      final phase = (_time / 3.2 + i / _surf.length) % 1.0;
      _surf[i]
        ..setScale(1.0 + 0.05 * phase, 1.0, 1.0 + 0.05 * phase)
        ..tint = LinearColor(1.0, 1.0, 1.0, math.sin(math.pi * phase));
    }
    final look = _look, floor = _floor;
    if (look == null || floor == null) return;
    final eye = game.camera3d.readScenePosition();
    final sun = game.sun;
    look
      ..update(seconds: _time, eye: eye, pixel: 0.95 / game.size.y)
      ..sun(along: game.sunGoes, color: sun.color, illuminance: sun.intensity)
      // Небо в воде — то же, что над ней: днём светлое, ночью почти чёрное.
      // Отражённое небо приглушено: море должно быть темнее неба над ним.
      ..sky(
        zenith: game.clearColor,
        horizon: LinearColor.lerp(
          game.clearColor,
          game.fog3d.resolvedColor,
          0.5,
        ),
        luminance: 1200.0 * game.scene.ambientIntensity / LightNode.legacyUnit,
      );
    floor
      ..update(seconds: _time, eye: eye, level: sea)
      ..sun(along: game.sunGoes, color: sun.color, illuminance: sun.intensity);
  }

  /// Морская вода: синее на глубине, бирюзовое на мелководье.
  static final LiquidOptics _optics = LiquidOptics(
    absorb: Vector3(0.45, 0.11, 0.06),
    backscatter: Vector3(0.0012, 0.0045, 0.0062),
  );

  /// Вода и дно под ней — материалами движка, когда шейдеры загружены.
  Future<void> _dressWater(Renderer drawing) async {
    try {
      final look = await LiquidLook.load(
        device: game.device,
        renderer: drawing,
        bundle: await rootBundle.load(LiquidLook.asset),
      );
      final floor = await SeabedLook.load(
        device: game.device,
        renderer: drawing,
        bundle: await rootBundle.load(SeabedLook.asset),
      );
      look
        ..optics = _optics
        ..wind = 4.0;
      floor
        ..optics = _optics
        ..wind = 4.0;
      _water.material = look.material;
      _seabed.material = floor.under('seabed', LinearColor.white);
      _deep.material = floor.under('deep', _sandDeep);
      _look = look;
      _floor = floor;
    } on Object catch (error) {
      debugPrint('island: воды движка нет: ${'$error'.split('\n').first}');
    }
    _dressed = true;
  }

  /// Камни и сосны по берегу.
  Future<void> _decorate(GraphicsDevice device, Scene scene) async {
    final ModelAsset rock, pine;
    try {
      rock = await loadModel(device, 'rock');
      pine = await loadModel(device, 'pine');
    } on Object catch (error) {
      debugPrint('island: моделей берега нет: ${'$error'.split('\n').first}');
      return;
    }
    void put(ModelAsset model, Vector2 at, double size, double turn) {
      final placed = model.instantiateFitted(
        scene,
        length: size,
        axis: 1,
        onGround: true,
      );
      final holder = SceneNode(name: 'shore')
        ..setPosition(at.x, height(at.x, at.y) - 0.15, at.y)
        ..setRotation(Quaternion.axisAngle(Vector3(0.0, 1.0, 0.0), turn));
      scene.add(holder);
      placed.root.removeFromParent();
      holder.add(placed.root);
    }

    for (final stone in stones) {
      put(rock, placeOf(stone), stone.size, stone.turn);
    }
    // Сосны — на дальней от камеры стороне, чтобы не заслоняли хранителя.
    final random = math.Random(11);
    for (final angle in <double>[-2.6, -2.2, -1.75, -1.2, -0.55, -0.15]) {
      final r = coast(angle) - 0.2 + random.nextDouble() * 0.5;
      put(
        pine,
        Vector2(r * math.cos(angle), r * math.sin(angle)),
        3.2 + random.nextDouble() * 1.6,
        random.nextDouble() * 2.0 * math.pi,
      );
    }
  }

  static const int _segments = 160;

  /// Кольца полярной сетки: густо у берега, реже вдали.
  static final List<double> _radii = <double>[
    for (var r = 0.0; r < 7.5; r += 1.5) r,
    for (var r = 7.5; r < 15.0; r += 0.25) r,
    for (var r = 15.0; r <= 30.0; r += 1.0) r,
  ];

  /// Земля острова: полярная сетка с цветом в вершинах. Что над водой —
  /// трава, откос и сухой песок; что под водой — дно, которое потом
  /// освещает материал движка `SeabedLook`.
  static (MeshNode, MeshNode) _ground(GraphicsDevice device) {
    final positions = <Vector3>[];
    final builder = MeshBuilder(VertexLayout.standard);
    for (final r in _radii) {
      for (var s = 0; s <= _segments; s++) {
        final angle = s / _segments * 2.0 * math.pi;
        final x = r * math.cos(angle), z = r * math.sin(angle);
        final y = height(x, z);
        positions.add(Vector3(x, y, z));
        builder.addVertex(
          position: Vector3(x, y, z),
          normal: _normal(x, z),
          texcoord: Vector2(x, z),
          color: _soil(x, y, z),
        );
      }
    }
    final data = builder.build();
    final land = <int>[], under = <int>[];
    const row = _segments + 1;
    for (var i = 0; i + 1 < _radii.length; i++) {
      for (var s = 0; s < _segments; s++) {
        final a = i * row + s, b = a + 1, c = a + row, d = c + 1;
        for (final tri in <List<int>>[
          <int>[a, b, d],
          <int>[a, d, c],
        ]) {
          final wet = tri.every((v) => positions[v].y < sea - 0.02);
          (wet ? under : land).addAll(tri);
        }
      }
    }
    MeshNode part(List<int> indices, String name) => MeshNode(
      DeviceMesh.upload(
        device,
        MeshData(
          layout: data.layout,
          vertices: data.vertices,
          indices: Uint32List.fromList(indices),
        ),
      ),
      RenderMaterial(name: name, roughness: 0.92),
      name: name,
    );
    // Плато не бросает тень на свой же берег: иначе по песку тёмное кольцо.
    return (part(land, 'island')..castsShadow = false, part(under, 'seabed'));
  }

  static Vector3 _normal(double x, double z) {
    const e = 0.05;
    final dx = height(x + e, z) - height(x - e, z);
    final dz = height(x, z + e) - height(x, z - e);
    // Откос освещается почти как плато: с настоящей нормалью он, отвернувшись
    // от низкого солнца, темнеет кольцом по краю острова.
    return Vector3(-0.3 * dx, 2.0 * e, -0.3 * dz)..normalize();
  }

  static final LinearColor _sandDeep = LinearColor.fromSrgb(0.5, 0.45, 0.36);

  /// Цвет земли в точке: по высоте и крутизне, с мелкой рябью. Под водой —
  /// просто песок: синеву ему даёт вода.
  static LinearColor _soil(double x, double y, double z) {
    final n = _noise(x * 0.7, z * 0.7);
    final grass = LinearColor.fromSrgb(0.24 + 0.05 * n, 0.45 + 0.07 * n, 0.15);
    final earth = LinearColor.fromSrgb(0.46, 0.34, 0.22);
    final sand = LinearColor.fromSrgb(0.88 + 0.03 * n, 0.78, 0.56);
    final wet = LinearColor.fromSrgb(0.72 + 0.04 * n, 0.64, 0.46);
    final r = math.sqrt(x * x + z * z);
    if (r <= plateau) return grass;
    final edge = coast(math.atan2(z, x));
    if (r <= edge) {
      // Земля видна только на крутом: последние полметра до песка.
      return LinearColor.lerp(
        grass,
        earth,
        ((r - edge + 0.5) / 0.4).clamp(0.0, 1.0),
      );
    }
    if (y > sea + 0.05) {
      return LinearColor.lerp(earth, sand, ((r - edge) / 0.3).clamp(0, 1));
    }
    return LinearColor.lerp(wet, _sandDeep, ((sea - y) / 2.5).clamp(0.0, 1.0));
  }

  static double _noise(double x, double z) =>
      0.5 * math.sin(x * 1.7 + math.sin(z * 1.3)) +
      0.5 * math.sin(z * 2.1 + math.sin(x * 0.9 + 1.0));

  /// Сетка моря: в каждой вершине то, что читает материал воды, — глубина
  /// в первой текстурной координате, течение к берегу в красном и зелёном
  /// (0,5 — стоячая вода), пена в синем: у кромки и кольцами вокруг камней.
  static MeshNode _sea(GraphicsDevice device) {
    final radii = <double>[
      for (final r in _radii)
        if (r >= plateau - 0.5) r,
      45.0,
      80.0,
      200.0,
      1200.0,
    ];
    final wet = <(Vector2, double)>[
      for (final stone in stones)
        if (_depthAt(placeOf(stone)) > 0.05) (placeOf(stone), stone.size),
    ];
    final builder = MeshBuilder(VertexLayout.standard);
    for (final r in radii) {
      for (var s = 0; s <= _segments; s++) {
        final angle = s / _segments * 2.0 * math.pi;
        final at = Vector2(r * math.cos(angle), r * math.sin(angle));
        final depth = r > 30.0 ? 30.0 : _depthAt(at);
        final edge = coast(angle);
        // Волны идут к берегу и гаснут вдали от него.
        final pull = -0.35 * math.exp(-math.max(0.0, r - edge - 1.0) / 2.5);
        var foam = depth > -0.05
            ? 0.9 * (1.0 - _smooth(0.03, 0.3, depth))
            : 0.0;
        for (final (place, size) in wet) {
          final d = at.distanceTo(place);
          foam += 0.9 * (1.0 - _smooth(0.4 * size, 0.4 * size + 0.7, d));
        }
        builder.addVertex(
          position: Vector3(at.x, sea, at.y),
          normal: Vector3(0.0, 1.0, 0.0),
          texcoord: Vector2(depth, 0.0),
          color: LinearColor(
            0.5 + pull * math.cos(angle) / 8.0,
            0.5 + pull * math.sin(angle) / 8.0,
            foam.clamp(0.0, 1.0),
          ),
        );
      }
    }
    const row = _segments + 1;
    for (var i = 0; i + 1 < radii.length; i++) {
      for (var s = 0; s < _segments; s++) {
        final a = i * row + s, b = a + 1, c = a + row, d = c + 1;
        builder
          ..addTriangle(a, b, d)
          ..addTriangle(a, d, c);
      }
    }
    return MeshNode(
      DeviceMesh.upload(device, builder.build()),
      // До материала движка (и в тестах без рендерера) — простая вода.
      RenderMaterial(
        name: 'water',
        baseColor: LinearColor.fromSrgb(0.05, 0.3, 0.45, 0.8),
        roughness: 0.05,
        alphaMode: MaterialAlphaMode.blend,
      ),
      name: 'water',
    )..castsShadow = false;
  }

  static double _depthAt(Vector2 at) => sea - height(at.x, at.y);

  static double _smooth(double from, double to, double x) {
    final t = ((x - from) / (to - from)).clamp(0.0, 1.0);
    return t * t * (3.0 - 2.0 * t);
  }

  /// Пучки травы по плато: один вызов отрисовки на все.
  static InstancedMeshNode _tufts(GraphicsDevice device) {
    final tufts = InstancedMeshNode(
      DeviceMesh.upload(
        device,
        const ConeShape(radius: 0.07, height: 0.22, segments: 4).build(),
      ),
      RenderMaterial(
        name: 'tuft',
        baseColor: LinearColor.fromSrgb(0.26, 0.48, 0.16),
        roughness: 0.9,
      ),
      capacity: 600,
      name: 'tufts',
    )..castsShadow = false;
    final random = math.Random(3);
    for (var i = 0; i < 600; i++) {
      final r = math.sqrt(random.nextDouble()) * (plateau + 0.2);
      final angle = random.nextDouble() * 2.0 * math.pi;
      final size = 0.6 + random.nextDouble() * 0.8;
      final shade = 0.75 + random.nextDouble() * 0.4;
      tufts.addInstance(
        Matrix4.compose(
          Vector3(r * math.cos(angle), 0.12 * size, r * math.sin(angle)),
          Quaternion.axisAngle(Vector3(0.0, 1.0, 0.0), angle),
          Vector3(size, size, size),
        ),
        color: LinearColor(shade, shade, shade * 0.9),
      );
    }
    return tufts;
  }

  /// Полоса прибоя вдоль неровного берега, где песок уходит под воду.
  static MeshNode _foamRing(GraphicsDevice device) {
    final builder = MeshBuilder(VertexLayout.standard);
    for (var s = 0; s <= _segments; s++) {
      final angle = s / _segments * 2.0 * math.pi;
      final edge = coast(angle) + 1.0;
      for (final (out, alpha) in <(double, double)>[
        (-0.3, 0.0),
        (0.0, 0.85),
        (0.5, 0.0),
      ]) {
        final r = edge + out;
        builder.addVertex(
          position: Vector3(
            r * math.cos(angle),
            sea + 0.03,
            r * math.sin(angle),
          ),
          normal: Vector3(0.0, 1.0, 0.0),
          color: LinearColor(1.0, 1.0, 1.0, alpha),
        );
      }
    }
    for (var s = 0; s < _segments; s++) {
      final a = s * 3;
      for (var k = 0; k < 2; k++) {
        builder
          ..addTriangle(a + k, a + 3 + k, a + 4 + k)
          ..addTriangle(a + k, a + 4 + k, a + k + 1);
      }
    }
    return MeshNode(
      DeviceMesh.upload(device, builder.build()),
      RenderMaterial(
        name: 'surf',
        baseColor: LinearColor.fromSrgb(0.95, 0.98, 1.0, 0.8),
        roughness: 0.6,
        alphaMode: MaterialAlphaMode.blend,
      ),
      name: 'surf',
    )..castsShadow = false;
  }
}

/// Занавес первых секунд: пока у моря нет материала движка, а у камней и
/// сосен — моделей, остров рисуется недостроенным. Уходит сам, плавно,
/// через полсекунды после того, как всё готово.
final class Curtain extends RectangleComponent
    with HasGameReference<EmberKeeperGame> {
  Curtain(this.island)
    : super(paint: Paint()..color = _dark, priority: 1000);

  final Island island;

  static const Color _dark = Color(0xFF14161A);

  /// Секунд, что остров уже готов.
  double _ready = 0.0;

  late final TextComponent _say = TextComponent(
    text: 'Разжигаем остров…',
    anchor: Anchor.center,
    textRenderer: TextPaint(
      style: const TextStyle(color: Color(0xFFFFE2A8), fontSize: 24.0),
    ),
  );

  @override
  void onLoad() => add(_say);

  @override
  void update(double dt) {
    super.update(dt);
    size = game.size;
    _say.position = game.size / 2;
    if (!island.ready) return;
    _ready += dt;
    final fade = (1.0 - (_ready - 0.3) / 0.4).clamp(0.0, 1.0);
    paint.color = _dark.withValues(alpha: fade);
    _say.textRenderer = TextPaint(
      style: TextStyle(
        color: const Color(0xFFFFE2A8).withValues(alpha: fade),
        fontSize: 24.0,
      ),
    );
    if (fade == 0.0) removeFromParent();
  }
}
```

</details>

#### Шаг 7. готовый код `lib/keeper.dart`

<details><summary>lib/keeper.dart · готовый код, 132 строки — Хранитель: компонент Flame, нарисованный в 3D. Flame пишет его место в</summary>

Создайте файл `lib/keeper.dart` и вставьте в него готовый код:

```dart
import 'dart:async';
import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame_flutter3d/flame_flutter3d.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter3d/flutter3d.dart';

import 'game.dart';
import 'island.dart';

/// Хранитель: компонент Flame, нарисованный в 3D. Flame пишет его место в
/// сцену (`SyncDirection.flameToScene`), а движение считается в шагах.
/// Рисуется он моделью со скелетом: бег, пока идёт, и покой, когда стоит.
final class Keeper extends Object3dComponent
    with FixedStepUpdate, HasGameReference<EmberKeeperGame>, StepFollower {
  Keeper({required this.device, required super.scene})
    : super(
        node: SceneNode(name: 'keeper'),
        plane: EmberKeeperGame.plane,
        direction: SyncDirection.flameToScene,
      );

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

  /// Куда хранитель смотрит, в радианах вокруг вертикали.
  double heading = 0.0;

  @override
  void fixedUpdate(double step) {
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
```

</details>

#### Шаг 8. готовый код `test/keeper_test.dart`

<details><summary>test/keeper_test.dart · готовый код, 53 строки — test/keeper_test.dart</summary>

Создайте файл `test/keeper_test.dart` и вставьте в него готовый код:

```dart
import 'package:ember_keeper/game.dart';
import 'package:ember_keeper/island.dart';
import 'package:ember_keeper/keeper.dart';
import 'package:flame/components.dart';
import 'package:flutter3d_game/flutter3d_game.dart' show GameAction;
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  test('sixty steps holding right move the keeper one second right', () async {
    final game = await openGame();
    game.input.press(GameAction.moveRight);
    final steps = runSteps(game, 60);
    expect(game.keeper.position.x, closeTo(Keeper.speed * steps / 60, 1e-4));
    expect(game.keeper.position.y, closeTo(0.0, 1e-9));
  });

  test('the keeper stops at the shore', () async {
    final game = await openGame();
    game.input.press(GameAction.moveRight);
    runSteps(game, 600);
    expect(game.keeper.position.length, lessThanOrEqualTo(Keeper.reach + 1e-4));
    expect(game.keeper.position.x, closeTo(Keeper.reach, 1e-4));
    expect(Keeper.reach, lessThan(EmberKeeperGame.islandRadius));
  });

  test('the chase camera keeps the keeper in frame round the island', () async {
    final game = await openGame();
    game.onGameResize(Vector2(800, 600));
    for (var i = 0; i < 72; i++) {
      final turn = i / 72 * 2 * 3.141592653589793;
      game.keeper.position = Vector2(Keeper.reach, 0)..rotate(turn);
      // Long enough for the springy camera to settle at each point.
      for (var f = 0; f < 90; f++) {
        game.update(1 / 60);
      }
      final screen = game.projector.toScreen(game.keeper.scenePosition);
      expect(screen, isNotNull, reason: 'behind the camera at step $i');
      expect(screen!.x, inInclusiveRange(0, 800), reason: 'x at step $i');
      expect(screen.y, inInclusiveRange(0, 600), reason: 'y at step $i');
    }
  });

  test('the keeper walks only on the flat of the island', () {
    for (var i = 0; i < 360; i++) {
      final turn = i / 360 * 2 * 3.141592653589793;
      final at = Vector2(Keeper.reach, 0)..rotate(turn);
      expect(Island.height(at.x, at.y), 0.0, reason: 'ground at $i°');
      expect(Island.coast(turn), greaterThan(Keeper.reach), reason: '$i°');
    }
  });
}
```

</details>

#### Шаг 9. готовый код `test/support.dart`

<details><summary>test/support.dart · готовый код, 23 строки — Игра на программном устройстве, без окна и GPU, загруженная и с</summary>

Создайте файл `test/support.dart` и вставьте в него готовый код:

```dart
import 'package:ember_keeper/game.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter3d_cpu/testing.dart';

/// Игра на программном устройстве, без окна и GPU, загруженная и с
/// открытым 3D-миром.
Future<EmberKeeperGame> openGame({int seed = 1}) async {
  final kit = cpuTestDevice(width: 64, height: 48);
  final game = await initializeGame(() => EmberKeeperGame(seed: seed));
  game.open3d(kit.device);
  await game.ready();
  return game;
}

/// Шагает игру кадрами по шестидесятой, пока не наберётся [steps] шагов.
int runSteps(EmberKeeperGame game, int steps) {
  var done = 0;
  while (done < steps) {
    game.update(1 / 60);
    done += game.stepsThisFrame;
  }
  return done;
}
```

</details>

#### Шаг 10. готовые правки `test/widget_test.dart`

<details><summary>test/widget_test.dart · 4 правки, 2 строки</summary>

В `test/widget_test.dart` найдите строку `/// The game played with no window, and the application opened on the` и замените строки «-» строками «+»:

```diff
-/// The game played with no window, and the application opened on the
-/// software device `flutter test` has.
-///
-///     flutter test
-library;
-
+import 'package:ember_keeper/main.dart';
 import 'package:flame_flutter3d/flame_flutter3d.dart';
```

Новый вариант:

```dart
import 'package:ember_keeper/main.dart';
import 'package:flame_flutter3d/flame_flutter3d.dart';
```

В `test/widget_test.dart` найдите строку `import 'package:ember_keeper/main.dart';` и удалите строки «-»:

```diff
 import 'package:flutter_test/flutter_test.dart';
-import 'package:ember_keeper/main.dart';
 
```

Новый вариант:

```dart
import 'package:flutter_test/flutter_test.dart';

```

В `test/widget_test.dart` найдите строку `testWidgets('orbs fall, and the score or the misses count them', (` и удалите строки «-»:

```diff
 void main() {
-  testWidgets('orbs fall, and the score or the misses count them', (
-    WidgetTester tester,
-  ) async {
-    tester.view
-      ..physicalSize = const Size(320, 240)
-      ..devicePixelRatio = 1;
-    addTearDown(tester.view.reset);
-    final game = ArcadeGame();
-    await tester.pumpWidget(
-      Directionality(
-        textDirection: TextDirection.ltr,
-        child: Flutter3dFlameWidget(game: game),
-      ),
-    );
-
-    // The device opens and Flame loads the game asynchronously.
-    for (var i = 0; i < 100 && !(game.has3d && game.isLoaded); i++) {
-      await tester.runAsync(
-        () => Future<void>.delayed(const Duration(milliseconds: 20)),
-      );
-      await tester.pump(const Duration(microseconds: 16667));
-    }
-    expect(game.has3d, isTrue, reason: 'the 3D layer never opened');
-    expect(game.scene.meshes, isNotEmpty);
-
-    // Five seconds of play, a sixtieth at a time.
-    for (var i = 0; i < 300; i++) {
-      game.update(1 / 60);
-    }
-    expect(game.score + game.missed, greaterThan(0));
-    expect(game.hud.text, contains('Score'));
-    await tester.pumpWidget(const SizedBox.shrink());
-  });
-
   testWidgets('the application opens', (WidgetTester tester) async {
```

Новый вариант:

```dart
void main() {
  testWidgets('the application opens', (WidgetTester tester) async {
```

В `test/widget_test.dart` найдите строку `await tester.pumpWidget(const ArcadeApp());` и замените строки «-» строками «+»:

```diff
     addTearDown(tester.view.reset);
-    await tester.pumpWidget(const ArcadeApp());
+    await tester.pumpWidget(const EmberKeeperApp());
     await tester.pump();
```

Новый вариант:

```dart
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const EmberKeeperApp());
    await tester.pump();
```

</details>

Игра целиком: остров, хранитель, камера, небо и свет; `main.dart` кладёт её в `Flutter3dFlameWidget`.

#### Шаг 11. `lib/game.dart`

Создайте файл `lib/game.dart` и вставьте в него:

```dart
/// «Хранитель огня»: игра Flame, нарисованная flutter3d.
///
/// Flame ведёт игру: компоненты, шаги, ввод. flutter3d рисует остров под
/// слоем Flame. Точка Flame `(x, y)` на плоскости `BridgePlane.ground`
/// становится точкой сцены `(x, 0, y)`: вид сверху.
library;

import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/events.dart' show KeyboardEvents;
import 'package:flame/game.dart';
import 'package:flame_flutter3d/flame_flutter3d.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/painting.dart' show EdgeInsets;
import 'package:flutter/services.dart' show KeyEvent, LogicalKeyboardKey;
import 'package:flutter/widgets.dart' show Color, KeyEventResult, Paint;
import 'package:flutter3d/flutter3d.dart';
import 'package:flutter3d_game/flutter3d_game.dart'
    show
        ActionMap,
        ActionSet,
        Bindings,
        CatchUp,
        EngineLoop,
        GameAction,
        InputSource,
        InputState,
        WorldTiming;

import 'island.dart';
import 'keeper.dart';

/// Партия на острове: всё, что решает игру, идёт фиксированными шагами
/// (`HasFixedStep`), так что секунда игры одна и та же при любой частоте
/// кадров.
class EmberKeeperGame extends FlameGame
    with HasFlutter3d, HasFixedStep, KeyboardEvents {
  /// [seed] решает всё случайное, так что тест видит одну и ту же партию.
  EmberKeeperGame({this.seed = 1}) : random = math.Random(seed);

  final int seed;

  /// Единственный источник случайностей партии.
  math.Random random;

  /// Flame `(x, y)` — это `(x, 0, y)` сцены, в метрах.
  static final BridgePlane plane = BridgePlane.ground();

  /// Радиус острова, в метрах.
  static const double islandRadius = 9.0;

  /// Что читает каждый шаг: клавиши и джойстик пишут сюда.
  final InputState input = InputState();

  /// Клавиши Flame → действия движка: стрелки и WASD.
  late final FlameInputBridge inputBridge = FlameInputBridge(
    actions: ActionMap(
      actions: ActionSet.common,
      buttons: Bindings(<InputSource, GameAction>{
        for (final (keys, action) in _keys)
          for (final key in keys) InputSource.key(key.keyId): action,
      }),
    ),
    inputState: input,
  );

  static const List<(List<LogicalKeyboardKey>, GameAction)> _keys =
      <(List<LogicalKeyboardKey>, GameAction)>[
        (
          [LogicalKeyboardKey.arrowUp, LogicalKeyboardKey.keyW],
          GameAction.moveForward,
        ),
        (
          [LogicalKeyboardKey.arrowDown, LogicalKeyboardKey.keyS],
          GameAction.moveBack,
        ),
        (
          [LogicalKeyboardKey.arrowLeft, LogicalKeyboardKey.keyA],
          GameAction.moveLeft,
        ),
        (
          [LogicalKeyboardKey.arrowRight, LogicalKeyboardKey.keyD],
          GameAction.moveRight,
        ),
      ];

  late final Keeper keeper;
  late final LightNode sun;
  late final FlameChaseCamera chase;

  /// Экранный джойстик: появляется при первом касании.
  JoystickComponent? joystick;

  @override
  EngineLoop createEngineLoop() => EngineLoop(
    input: input,
    timing: const WorldTiming(),
    catchUp: const CatchUp.announce(),
  );

  @override
  CameraNode createCamera3d() => CameraNode(
    name: 'eye',
    projection: const PerspectiveProjection(fieldOfView: 0.9, far: 1500.0),
  );

  /// От хранителя до камеры, в метрах.
  final Vector3 _behind = Vector3(0.0, 8.0, 15.0);

  /// Телефон в портрете: камера отходит и смотрит шире, чтобы все жаровни
  /// были на экране.
  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    final tall = size.y > size.x;
    camera3d.projection = PerspectiveProjection(
      fieldOfView: tall ? 1.1 : 0.9,
      far: 1500.0,
    );
    _behind
      ..setValues(0.0, 8.0, 15.0)
      ..scale(tall ? 1.3 : 1.0);
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    // Закрывает шаг ввода после каждого фиксированного шага.
    add(inputBridge.stepEnd());
    // На телефоне в браузере стик виден сразу, а не после первого касания.
    if (kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.android)) {
      showJoystick();
    }
  }

  @override
  void onOpen3d() {
    clearColor = LinearColor.fromSrgb(0.55, 0.75, 0.95);
    fog3d = const FogSettings(
      color: _haze,
      density: 0.003,
      heightFalloff: 0.08,
    );
    sun = LightNode(name: 'sun', intensity: 2.0 * LightNode.legacyUnit)
      ..setLocalForward(sunGoes);
    scene
      ..ambientIntensity = 0.6 * LightNode.legacyUnit
      ..add(sun);
    add(Island());
    keeper = Keeper(device: device, scene: scene);
    // Камера едет за хранителем, каким его видно между шагами, — без рывков.
    chase = FlameChaseCamera(
      camera: camera3d,
      target: keeper.shown,
      offset: _behind,
      lookOffset: Vector3(0.0, 0.5, -3.0),
      stiffness: 3.0,
    )..update(0.0);
    addAll(<Component>[keeper, FlameChaseCameraComponent(chase)]);
  }

  /// Куда идёт солнечный свет: солнце невысоко за островом, светит к
  /// камере — так на воде видна его дорожка.
  final Vector3 sunGoes = Vector3(0.25, -0.42, 0.87);

  /// Дымка у горизонта: цвет тумана и низа неба.
  static const LinearColor _haze = LinearColor(0.7, 0.78, 0.88);

  /// Небо проходит экспозицию кадра, туман — нет: без поправки горизонт
  /// светлее моря под ним.
  static const double _skyDim = 0.8;

  /// Небо — градиент от [clearColor] в зените к туману у горизонта, мягкие
  /// тени (радиус солнца в радианах: больше 0,05 рвёт тень на стыке
  /// каскадов) и свечение ярких мест.
  @override
  RenderSettings renderSettings() => RenderSettings(
    fog: fog3d,
    sky: SkySettings(
      enabled: true,
      zenith: clearColor.scaled(_skyDim),
      horizon: fog3d.resolvedColor.scaled(_skyDim),
      nadir: fog3d.resolvedColor.scaled(_skyDim),
      directionToSun: -sunGoes.normalized(),
    ),
    shadows: const ShadowSettings(
      directionalLightRadius: 0.02,
      viewDistance: 45.0,
    ),
    // Второй снимок сцены зеркальной камерой — для отражений в море.
    planarReflections: const PlanarReflectionSettings(enabled: true),
    // Мягкая тень в складках и у камней: GTAO по буферу глубины.
    ambientOcclusion: const AmbientOcclusionSettings(
      enabled: true,
      method: AmbientOcclusionMethod.gtao,
      radius: 0.5,
    ),
    bloom: const BloomSettings(intensity: 0.12),
  );

  /// Ставит джойстик Flame в левый нижний угол: на телефоне клавиш нет.
  void showJoystick() {
    if (joystick != null) return;
    final stick = joystick = JoystickComponent(
      knob: CircleComponent(
        radius: 26.0,
        paint: Paint()..color = const Color(0xCCFFFFFF),
      ),
      background: CircleComponent(
        radius: 66.0,
        paint: Paint()..color = const Color(0x44FFFFFF),
      ),
      margin: const EdgeInsets.only(left: 40.0, bottom: 60.0),
    );
    camera.viewport.add(stick);
    add(inputBridge.followJoystick(stick));
  }

  @override
  KeyEventResult onKeyEvent(
    KeyEvent event,
    Set<LogicalKeyboardKey> keysPressed,
  ) => inputBridge.onGameKeyEvent(event, keysPressed);
}
```

#### Шаг 12. замена в `lib/main.dart`

В `lib/main.dart` найдите строку `/// «Лови шары»: игра Flame, нарисованная flutter3d. Flame сверху,` и замените строки «-» строками «+»:

```diff
-/// «Лови шары»: игра Flame, нарисованная flutter3d. Flame сверху,
-/// flutter3d снизу, один игровой цикл на двоих.
+/// «Хранитель огня»: собери угольки и зажги жаровни, пока не пришла ночь.
+///
+///     flutter run -d macos
 library;
```

Новый вариант:

```dart
/// «Хранитель огня»: собери угольки и зажги жаровни, пока не пришла ночь.
///
///     flutter run -d macos
library;
```

#### Шаг 13. удаление в `lib/main.dart`

В `lib/main.dart` найдите строку `import 'dart:math' as math;` и удалите строки «-»:

```diff
 
-import 'dart:math' as math;
-
-import 'package:flame/components.dart';
-import 'package:flame/events.dart' show KeyboardEvents;
-import 'package:flame/game.dart';
 import 'package:flame_flutter3d/flame_flutter3d.dart';
```

Новый вариант:

```dart

import 'package:flame_flutter3d/flame_flutter3d.dart';
```

#### Шаг 14. замена в `lib/main.dart`

В `lib/main.dart` найдите строку `import 'package:flutter/services.dart';` и замените строки «-» строками «+»:

```diff
 import 'package:flame_flutter3d/flame_flutter3d.dart';
-import 'package:flutter/services.dart';
-import 'package:flutter3d/flutter3d.dart';
-import 'package:material_ui/material_ui.dart';
+import 'package:flutter/gestures.dart' show PointerDeviceKind;
+import 'package:flutter/widgets.dart';
 
```

Новый вариант:

```dart
import 'package:flame_flutter3d/flame_flutter3d.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/widgets.dart';

```

#### Шаг 15. замена в `lib/main.dart`

В `lib/main.dart` найдите строку `import 'looks.dart';` и замените строки «-» строками «+»:

```diff
 
-import 'looks.dart';
+import 'game.dart';
 
```

Новый вариант:

```dart

import 'game.dart';

```

#### Шаг 16. замена в `lib/main.dart`

В `lib/main.dart` найдите строку `void main() => runApp(const ArcadeApp());` и замените строки «-» строками «+»:

```diff
 
-void main() => runApp(const ArcadeApp());
+void main() => runApp(const EmberKeeperApp());
 
```

Новый вариант:

```dart

void main() => runApp(const EmberKeeperApp());

```

#### Шаг 17. замена в `lib/main.dart`

В `lib/main.dart` найдите строку `class ArcadeApp extends StatelessWidget {` и замените строки «-» строками «+»:

```diff
 
-class ArcadeApp extends StatelessWidget {
-  const ArcadeApp({super.key});
+class EmberKeeperApp extends StatelessWidget {
+  const EmberKeeperApp({super.key});
 
```

Новый вариант:

```dart

class EmberKeeperApp extends StatelessWidget {
  const EmberKeeperApp({super.key});

```

#### Шаг 18. замена в `lib/main.dart`

В `lib/main.dart` найдите строку `Widget build(BuildContext context) => const MaterialApp(` и замените строки «-» строками «+»:

```diff
   @override
-  Widget build(BuildContext context) => const MaterialApp(
-    title: 'ember_keeper',
+  Widget build(BuildContext context) => WidgetsApp(
+    title: 'Хранитель огня',
+    color: Color(0xFF14161A),
     debugShowCheckedModeBanner: false,
```

Новый вариант:

```dart
  @override
  Widget build(BuildContext context) => WidgetsApp(
    title: 'Хранитель огня',
    color: Color(0xFF14161A),
    debugShowCheckedModeBanner: false,
```

#### Шаг 19. замена в `lib/main.dart`

В `lib/main.dart` найдите строку `home: ArcadeScreen(),` и замените строки «-» строками «+»:

```diff
     debugShowCheckedModeBanner: false,
-    home: ArcadeScreen(),
+    home: EmberKeeperScreen(),
+    pageRouteBuilder: _route,
+  );
+
+  static PageRoute<T> _route<T>(
+    RouteSettings settings,
+    WidgetBuilder builder,
+  ) => PageRouteBuilder<T>(
+    settings: settings,
+    pageBuilder: (context, _, _) => builder(context),
   );
```

Новый вариант:

```dart
    debugShowCheckedModeBanner: false,
    home: EmberKeeperScreen(),
    pageRouteBuilder: _route,
  );

  static PageRoute<T> _route<T>(
    RouteSettings settings,
    WidgetBuilder builder,
  ) => PageRouteBuilder<T>(
    settings: settings,
    pageBuilder: (context, _, _) => builder(context),
  );
```

#### Шаг 20. замена в `lib/main.dart`

В `lib/main.dart` найдите строку `class ArcadeScreen extends StatefulWidget {` и замените строки «-» строками «+»:

```diff
 
-class ArcadeScreen extends StatefulWidget {
-  const ArcadeScreen({super.key});
+class EmberKeeperScreen extends StatefulWidget {
+  const EmberKeeperScreen({super.key});
 
```

Новый вариант:

```dart

class EmberKeeperScreen extends StatefulWidget {
  const EmberKeeperScreen({super.key});

```

#### Шаг 21. замена в `lib/main.dart`

В `lib/main.dart` найдите строку `State<ArcadeScreen> createState() => _ArcadeScreenState();` и замените строки «-» строками «+»:

```diff
   @override
-  State<ArcadeScreen> createState() => _ArcadeScreenState();
+  State<EmberKeeperScreen> createState() => _EmberKeeperScreenState();
 }
```

Новый вариант:

```dart
  @override
  State<EmberKeeperScreen> createState() => _EmberKeeperScreenState();
}
```

#### Шаг 22. замена в `lib/main.dart`

В `lib/main.dart` найдите строку `class _ArcadeScreenState extends State<ArcadeScreen> {` и замените строки «-» строками «+»:

```diff
 
-class _ArcadeScreenState extends State<ArcadeScreen> {
+class _EmberKeeperScreenState extends State<EmberKeeperScreen> {
   // Одна игра на весь экран: созданная в build, она начиналась бы заново.
```

Новый вариант:

```dart

class _EmberKeeperScreenState extends State<EmberKeeperScreen> {
  // Одна игра на весь экран: созданная в build, она начиналась бы заново.
```

#### Шаг 23. замена в `lib/main.dart`

В `lib/main.dart` найдите строку `final ArcadeGame _game = ArcadeGame();` и замените строки «-» строками «+»:

```diff
   // Одна игра на весь экран: созданная в build, она начиналась бы заново.
-  final ArcadeGame _game = ArcadeGame();
+  final EmberKeeperGame _game = EmberKeeperGame();
 
```

Новый вариант:

```dart
  // Одна игра на весь экран: созданная в build, она начиналась бы заново.
  final EmberKeeperGame _game = EmberKeeperGame();

```

#### Шаг 24. замена в `lib/main.dart`

В `lib/main.dart` найдите строку `Widget build(BuildContext context) => Scaffold(` и замените строки «-» строками «+»:

```diff
   @override
-  Widget build(BuildContext context) => Scaffold(
-    // Listener ничего не отнимает у Flame: тот сверху и слышит каждый палец.
-    body: Listener(
-      onPointerDown: (PointerDownEvent e) => _game.aimAt(e.localPosition),
-      onPointerMove: (PointerMoveEvent e) => _game.aimAt(e.localPosition),
-      child: Flutter3dFlameWidget(game: _game),
-    ),
+  void dispose() {
+    _game.close3d();
+    super.dispose();
+  }
+
+  @override
+  Widget build(BuildContext context) => Listener(
+    // Слушатель ничего не забирает у Flame: первое касание пальцем
+    // показывает джойстик.
+    onPointerDown: (PointerDownEvent event) {
+      if (event.kind == PointerDeviceKind.touch) _game.showJoystick();
+    },
+    child: Flutter3dFlameWidget(game: _game),
   );
```

Новый вариант:

```dart
  @override
  void dispose() {
    _game.close3d();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
    // Слушатель ничего не забирает у Flame: первое касание пальцем
    // показывает джойстик.
    onPointerDown: (PointerDownEvent event) {
      if (event.kind == PointerDeviceKind.touch) _game.showJoystick();
    },
    child: Flutter3dFlameWidget(game: _game),
  );
```

#### Шаг 25. удаление в `lib/main.dart`

В `lib/main.dart` найдите строку `/// Игра. Мир у неё свой: [onOpen3d] строит его на устройстве виджета,` и удалите строки «-»:

```diff
 }
-
-/// Игра. Мир у неё свой: [onOpen3d] строит его на устройстве виджета,
-/// а [update] Flame его играет.
-class ArcadeGame extends FlameGame with HasFlutter3d, KeyboardEvents {
-  /// [seed] решает, где падают шары: тест видит ту же игру дважды.
-  ArcadeGame({int seed = 1}) : _random = math.Random(seed);
-
-  /// (x, y) Flame — это (x, -y, 0) сцены: задник лицом к камере, в метрах.
-  static final BridgePlane plane = BridgePlane.backdrop();
-
-  /// Где бегает ловец и докуда, в метрах.
-  static const double catcherY = 3.0;
-  static const double halfWidth = 4.0;
-
-  late final Object3dComponent _catcher;
-  final TextComponent hud = TextComponent(
-    text: 'Catch the orbs',
-    position: Vector2(16.0, 16.0),
-  );
-  int score = 0;
-  int missed = 0;
-
-  /// -1, 0 или 1 от стрелок.
-  double _steer = 0.0;
-
-  final math.Random _random;
-  late final OrbLook _orbLook;
-  final List<Object3dComponent> orbs = <Object3dComponent>[];
-  double _untilNext = 0.0;
-
-  /// Куда палец или мышь просили ловца, в метрах.
-  double? _aim;
-
-  @override
-  CameraNode createCamera3d() => CameraNode(name: 'eye')
-    ..setPosition(0.0, 0.0, 10.0)
-    ..lookAt(Vector3.zero());
-
-  @override
-  void onOpen3d() {
-    clearColor = LinearColor.fromSrgb(0.04, 0.05, 0.09);
-    scene.add(arcadeLight());
-    // Компонент Flame, нарисованный в 3D: Flame двигает, мост переносит в сцену.
-    _catcher = Object3dComponent(
-      node: catcherNode(device),
-      scene: scene,
-      plane: plane,
-      direction: SyncDirection.flameToScene,
-      position: Vector2(0.0, catcherY),
-    );
-    addAll(<Component>[_catcher, hud]);
-    _orbLook = OrbLook(device);
-  }
-
-  /// Ловец идёт под точку [screen] холста игры.
-  void aimAt(Offset screen) {
-    if (!has3d) return;
-    _aim = projector.onPlane(Vector2(screen.dx, screen.dy), plane)?.x;
-  }
-
-  @override
-  void update(double dt) {
-    if (has3d && isLoaded) _play(dt);
-    super.update(dt);
-  }
-
-  void _play(double dt) {
-    final x = _catcher.position.x;
-    final want = _aim ?? x + _steer;
-    final step = (want - x).clamp(-8.0 * dt, 8.0 * dt);
-    _catcher.position.x = (x + step).clamp(-halfWidth, halfWidth);
-
-    _untilNext -= dt;
-    if (_untilNext <= 0.0) {
-      _untilNext = 0.9;
-      final orb = Object3dComponent(
-        node: _orbLook.node(),
-        scene: scene,
-        plane: plane,
-        direction: SyncDirection.flameToScene,
-        position: Vector2((_random.nextDouble() * 2.0 - 1.0) * 3.5, -4.5),
-      );
-      orbs.add(orb);
-      add(orb);
-    }
-    // Чем больше счёт, тем быстрее падают.
-    final fall = (3.0 + 0.1 * score) * dt;
-    for (final orb in List<Object3dComponent>.of(orbs)) {
-      orb.position.y += fall;
-      final caught =
-          (orb.position.y - catcherY).abs() <= 0.3 &&
-          (orb.position.x - _catcher.position.x).abs() < 1.0;
-      if (caught) score++;
-      if (caught || orb.position.y > catcherY + 1.5) {
-        if (!caught) missed++;
-        orbs.remove(orb);
-        orb.removeFromParent();
-      }
-    }
-    hud.text = 'Score $score    Missed $missed';
-  }
-
-  @override
-  KeyEventResult onKeyEvent(
-    KeyEvent event,
-    Set<LogicalKeyboardKey> keysPressed,
-  ) {
-    final left = keysPressed.contains(LogicalKeyboardKey.arrowLeft);
-    final right = keysPressed.contains(LogicalKeyboardKey.arrowRight);
-    _steer = (right ? 1.0 : 0.0) - (left ? 1.0 : 0.0);
-    if (_steer != 0.0) _aim = null;
-    return KeyEventResult.handled;
-  }
-}
```

Новый вариант:

```dart
}
```

#### Шаг 26. Команда: убрать `lib/looks.dart`

Выполните в корне проекта:

```sh
rm lib/looks.dart
```

Запуск:

```sh
flutter run -d macos
```

Проверить глазами: пока грузятся вода и модели — тёмная заставка «Разжигаем остров…», потом остров в синем море, рябь и дорожка солнца, пена у кромки, каустики на дне у берега, мягкие тени; хранитель бежит стрелками, камера едет следом без рывков; в узком окне (телефон в портрете) камера отходит, и все жаровни видны.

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

<a id="step-05"></a>

## 05 · ночь и огоньки

Что появится: за 90 секунд день становится ночью; огоньки крадут угольки, свет жаровен их гонит.

Ветка `ember/step-05-night` — это `ember/step-04-braziers` плюс правки ниже. Догнать готовое: `tool/goto.sh 05`.

Код вехи: <https://github.com/pleiondev/flutter3d-voronezh-meetup/tree/ember/step-05-night/ember_keeper>

Сравнить с прошлой вехой: <https://github.com/pleiondev/flutter3d-voronezh-meetup/compare/ember/step-04-braziers...ember/step-05-night>

![05 · ночь и огоньки](docs/steps/05-night.png)

Ассетов нет. Готовый код: 6 файлов (вставить). Вживую: 14 вставок, 201 строка кода игры.

Эффекты движка — что увидим:

- смена дня и ночи (`AtmosphereCycle`), луна;
- фонарь хранителя и огоньки: точечный свет и emissive;
- гало и блик объектива (`halation`, `LensFlareSettings`);
- объёмный туман в лунном свете.

### Готовый код и код игры

В нём: огоньки `lib/wisp.dart`, HUD итога, «заново» у жаровен, угольков и хранителя (фонарь), тест ночи.

#### Шаг 1. готовый код `lib/wisp.dart`

<details><summary>lib/wisp.dart · готовый код, 211 строк — Блуждающий огонёк: летит к хранителю, когда тот несёт угольки, и</summary>

Создайте файл `lib/wisp.dart` и вставьте в него готовый код:

```dart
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
```

</details>

#### Шаг 2. готовый код `test/night_test.dart`

<details><summary>test/night_test.dart · готовый код, 163 строки — test/night_test.dart</summary>

Создайте файл `test/night_test.dart` и вставьте в него готовый код:

```dart
import 'package:ember_keeper/brazier.dart';
import 'package:ember_keeper/game.dart';
import 'package:ember_keeper/hud.dart';
import 'package:ember_keeper/wisp.dart';
import 'package:flame/effects.dart';
import 'package:flame_flutter3d/flame_flutter3d.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter3d/flutter3d.dart' show Vector2;
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  test('halfway through the day the island is darker, 45 s to go', () async {
    final game = await openGame();
    final noon = game.sun.intensity;
    runSteps(game, 45 * 60);
    expect(game.elapsed, closeTo(45.0, 1e-6));
    expect(game.sun.intensity, lessThan(noon * 0.7));
    expect(game.scene.ambientIntensity, lessThan(0.6 * 5790.583578 * 0.7));
    final hud = game.camera.viewport.children.whereType<Hud>().single;
    expect(hud.text, contains('До ночи 45 с'));
  });

  testWidgets('the night timer stands still while the game is paused', (
    WidgetTester tester,
  ) async {
    // Маленький кадр: тест про таймер, а каждый кадр рисует программный
    // растеризатор со всеми эффектами сцены.
    tester.view
      ..physicalSize = const Size(64, 48)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final game = EmberKeeperGame();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Flutter3dFlameWidget(game: game),
      ),
    );
    for (var i = 0; i < 100 && !(game.has3d && game.isLoaded); i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 16));
    }
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(game.elapsed, greaterThan(0.0));

    game.lifecycleStateChange(AppLifecycleState.inactive);
    final before = game.elapsed;
    for (var i = 0; i < 120; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(game.paused, isTrue);
    expect(game.elapsed, before);

    game.lifecycleStateChange(AppLifecycleState.resumed);
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(game.elapsed, greaterThan(before));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test(
    'a wisp touching a keeper with two embers takes one and flies off',
    () async {
      final game = await openGame();
      game.keeper.carried = 2;
      final wisp = game.wisps.spawn(game.keeper.position + Vector2(0.3, 0));
      runSteps(game, 3);
      expect(game.keeper.carried, 1);
      expect(wisp.children.whereType<MoveEffect>(), hasLength(1));
      final at = wisp.position.clone();
      for (var i = 0; i < 40; i++) {
        game.update(1 / 60);
      }
      expect(
        wisp.position.distanceTo(game.keeper.position),
        greaterThan(at.distanceTo(game.keeper.position) + 2),
      );
      expect(game.keeper.carried, 1, reason: 'one theft per touch');
    },
  );

  test('wisps keep out of a lit brazier\'s circle of light', () async {
    final game = await openGame();
    final brazier = game.braziers3d.first..feed(3);
    game.keeper
      ..carried = 2
      ..position = brazier.position * 0.9;
    final wisps = <Wisp>[
      for (final at in <Vector2>[
        Vector2(8, 0),
        Vector2(-8, 0),
        Vector2(0, 8),
        Vector2(8.4, -3),
      ])
        game.wisps.spawn(at),
    ];
    for (var i = 0; i < 20 * 60; i++) {
      runSteps(game, 1);
      for (final wisp in wisps) {
        expect(
          wisp.position.distanceTo(brazier.position),
          greaterThanOrEqualTo(Brazier.glow - 1e-3),
          reason: 'step $i',
        );
      }
    }
    expect(game.keeper.carried, 2);
  });

  test(
    'the fifth brazier lit: the island glows, with the time taken',
    () async {
      final game = await openGame();
      runSteps(game, 600);
      for (final brazier in game.braziers3d) {
        brazier.feed(3);
      }
      runSteps(game, 2);
      expect(game.phase, Phase.won);
      expect(ResultBanner.say(game), 'Остров светится · 10 с');
    },
  );

  test('night falls with three of five lit', () async {
    final game = await openGame();
    for (final brazier in game.braziers3d.take(3)) {
      brazier.feed(3);
    }
    runSteps(game, 90 * 60 + 5);
    expect(game.phase, Phase.lost);
    expect(ResultBanner.say(game), 'Ночь наступила: 3 из 5');
  });

  test('again after the end starts over from the same seed', () async {
    final fresh = await openGame(seed: 3);
    runSteps(fresh, 300);
    final laid = [for (final e in fresh.embers.embers) e.position.clone()];

    final game = await openGame(seed: 3);
    runSteps(game, 90 * 60 + 5);
    expect(game.phase, Phase.lost);
    // Сразу после конца итог не сбросить: случайное касание его не сотрёт.
    game.again();
    runSteps(game, 1);
    expect(game.phase, Phase.lost);
    runSteps(game, (EmberKeeperGame.againAfter * 60).round());
    game.again();
    runSteps(game, 1);
    expect(game.phase, Phase.playing);
    expect(game.elapsed, closeTo(1 / 60, 1e-9));
    expect(game.litBraziers, 0);
    expect(game.wisps.wisps, isEmpty);
    runSteps(game, 299);
    expect([for (final e in game.embers.embers) e.position], laid);
  });
}
```

</details>

#### Шаг 3. готовые правки `lib/ember.dart`

<details><summary>lib/ember.dart · 2 правки, 7 строк</summary>

В `lib/ember.dart` найдите строку `void fixedUpdate(double step) {` и вставьте после неё строки «+»:

```diff
   void fixedUpdate(double step) {
+    if (!game.playing) return;
     _untilNext -= step;
```

Новый вариант:

```dart
  void fixedUpdate(double step) {
    if (!game.playing) return;
    _untilNext -= step;
```

В `lib/ember.dart` найдите строку `/// Забирает [ember] с земли. Из обработчика столкновения: тело уходит из` и вставьте перед ней строки «+»:

```diff
 
+  /// Убирает все угольки: новая партия.
+  void clear() {
+    List<Ember>.of(embers).forEach(take);
+    _untilNext = 0.0;
+  }
+
   /// Забирает [ember] с земли. Из обработчика столкновения: тело уходит из
```

Новый вариант:

```dart

  /// Убирает все угольки: новая партия.
  void clear() {
    List<Ember>.of(embers).forEach(take);
    _untilNext = 0.0;
  }

  /// Забирает [ember] с земли. Из обработчика столкновения: тело уходит из
```

</details>

#### Шаг 4. готовые правки `lib/brazier.dart`

<details><summary>lib/brazier.dart · 1 правка, 11 строк</summary>

В `lib/brazier.dart` найдите строку `/// Розжиг: эффекты Flame на трёхмерной жаровне.` и вставьте перед ней строки «+»:

```diff
 
+  /// Снова холодная: новая партия.
+  void reset() {
+    fed = 0;
+    _steps = 0;
+    light.intensity = 0.0;
+    coals.emissive = LinearColor.black;
+    tint = LinearColor.white;
+    scale.setValues(1.0, 1.0);
+    children.whereType<Effect>().toList().forEach(remove);
+  }
+
   /// Розжиг: эффекты Flame на трёхмерной жаровне.
```

Новый вариант:

```dart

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
```

</details>

#### Шаг 5. готовые правки `lib/keeper.dart`

<details><summary>lib/keeper.dart · 4 правки, 22 строки</summary>

В `lib/keeper.dart` найдите строку `);` и замените строки «-» строками «+»:

```diff
         direction: SyncDirection.flameToScene,
-      );
+      ) {
+    node.add(lantern);
+  }
 
```

Новый вариант:

```dart
        direction: SyncDirection.flameToScene,
      ) {
    node.add(lantern);
  }

```

В `lib/keeper.dart` найдите строку `/// Куда хранитель смотрит, в радианах вокруг вертикали.` и вставьте перед ней строки «+»:

```diff
 
+  /// Фонарь: разгорается, пока темнеет.
+  final LightNode lantern = LightNode(
+    type: LightType.point,
+    color: const LinearColor(1.0, 0.8, 0.55),
+    intensity: 0.0,
+    range: 5.0,
+    name: 'lantern',
+  )..setPosition(0.0, 2.2, 0.0);
+
+  /// В центр острова, с пустыми руками: новая партия.
+  void reset() {
+    position.setZero();
+    _before.setZero();
+    carried = 0;
+    heading = 0.0;
+  }
+
   /// Куда хранитель смотрит, в радианах вокруг вертикали.
```

Новый вариант:

```dart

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
```

В `lib/keeper.dart` найдите строку `void fixedUpdate(double step) {` и вставьте после неё строки «+»:

```diff
   void fixedUpdate(double step) {
+    if (!game.playing) return;
     final axis = game.input.moveAxis;
```

Новый вариант:

```dart
  void fixedUpdate(double step) {
    if (!game.playing) return;
    final axis = game.input.moveAxis;
```

В `lib/keeper.dart` найдите строку `super.update(dt);` и вставьте после неё строки «+»:

```diff
     super.update(dt);
+    lantern.intensity = 2.5 * LightNode.legacyUnit * game.dusk;
     final a = game.alpha;
```

Новый вариант:

```dart
    super.update(dt);
    lantern.intensity = 2.5 * LightNode.legacyUnit * game.dusk;
    final a = game.alpha;
```

</details>

#### Шаг 6. готовый код `lib/hud.dart`

<details><summary>lib/hud.dart · готовый код, 125 строк — счётчики, подсказка на первые секунды, итог и пауза</summary>

Сотрите всё в `lib/hud.dart` и вставьте готовый код:

```dart
import 'package:flame/components.dart';
import 'package:flutter/painting.dart' show Shadow, TextStyle;
import 'package:flutter/widgets.dart' show Color, FontWeight;

import 'brazier.dart';
import 'game.dart';
import 'keeper.dart';

/// Надпись Flame: светлая, с тенью, чтобы читалась и на небе, и на траве.
TextPaint _paint(double size, {Color color = const Color(0xFFFFF3D6)}) =>
    TextPaint(
      style: TextStyle(
        color: color,
        fontSize: size,
        fontWeight: FontWeight.w700,
        shadows: const <Shadow>[
          Shadow(blurRadius: 6.0, color: Color(0xDD000000)),
        ],
      ),
    );

/// Телефон в портрете: строки короче, шрифт мельче.
bool _narrow(EmberKeeperGame game) => game.size.x < 600.0;

/// Счётчики поверх 3D: их рисует Flame, в своём слое.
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
    final narrow = _narrow(game);
    textRenderer = narrow ? _small : _wide;
    // Огонёк только что отнял уголёк: счётчик говорит об этом.
    final robbed = game.elapsed - game.wisps.stolenAt < 1.5;
    // Хранитель у холодной жаровни: сколько в ней уже угольков.
    final near = game.braziers3d.where(
      (b) => !b.lit && b.position.distanceTo(game.keeper.position) < 2.2,
    );
    text = <String>[
      'Угольки ${game.keeper.carried}/${Keeper.hands}'
          '${robbed ? ' · огонёк украл!' : ''}',
      'Жаровни ${game.litBraziers}/${EmberKeeperGame.braziers}'
          '${near.isEmpty ? '' : ' · здесь ${near.first.fed}/${Brazier.needs}'}',
      'До ночи ${(left - 1e-6).ceil()} с',
    ].join(narrow ? '\n' : '    ');
  }
}

/// Подсказка на первые секунды: цель и управление.
final class Hint extends TextComponent with HasGameReference<EmberKeeperGame> {
  Hint() : super(anchor: Anchor.bottomCenter, textRenderer: _wide);

  static final TextPaint _wide = _paint(20.0);
  static final TextPaint _small = _paint(15.0);

  /// Сколько секунд партии она видна.
  static const double shown = 8.0;

  static const String _wideSay =
      'Собери угольки (в руках до трёх) и неси к жаровням\n'
      'Три уголька зажигают жаровню, до ночи нужно все пять\n'
      'Огоньки крадут угольки, а света жаровен боятся\n'
      'WASD или стрелки, на телефоне стик · Esc или P — пауза';

  static const String _narrowSay =
      'Собери угольки (в руках до трёх)\n'
      'и неси к жаровням: три уголька —\n'
      'и жаровня горит. Зажги все пять.\n'
      'Огоньки крадут угольки,\n'
      'а света жаровен боятся.\n'
      'Стик — слева внизу';

  @override
  void update(double dt) {
    super.update(dt);
    final narrow = _narrow(game);
    textRenderer = narrow ? _small : _wide;
    position = Vector2(game.size.x / 2, game.size.y - (narrow ? 230.0 : 40.0));
    text = game.playing && game.elapsed < shown
        ? (narrow ? _narrowSay : _wideSay)
        : '';
  }
}

/// Итог партии посреди экрана: его тоже рисует Flame.
final class ResultBanner extends TextComponent
    with HasGameReference<EmberKeeperGame> {
  ResultBanner() : super(anchor: Anchor.center, textRenderer: _wide);

  static final TextPaint _wide = _paint(34.0, color: const Color(0xFFFFE2A8));
  static final TextPaint _small = _paint(24.0, color: const Color(0xFFFFE2A8));

  /// Что сказать, когда партия кончилась: [Phase.playing] — ничего.
  static String say(EmberKeeperGame game) => switch (game.phase) {
    Phase.playing => '',
    Phase.won => 'Остров светится · ${game.elapsed.round()} с',
    Phase.lost =>
      'Ночь наступила: ${game.litBraziers} из ${EmberKeeperGame.braziers}',
  };

  @override
  void update(double dt) {
    super.update(dt);
    position = game.size / 2;
    textRenderer = _narrow(game) ? _small : _wide;
    final said = say(game);
    text = switch ((game.held, said, game.canAgain)) {
      (true, _, _) => 'Пауза\nEsc или P — дальше',
      (_, '', _) => '',
      (_, _, false) => said,
      _ => '$said\nПробел или касание — ещё раз',
    };
    // Пауза: движок встаёт, когда надпись уже выставлена, и этот кадр
    // её покажет.
    if (game.held && !game.paused) game.pauseEngine();
  }
}
```

</details>

Сутки идут шагами игры: атмосфера, луна, огоньки с 30-й секунды, победа и поражение; ночью — гало, блик объектива и объёмный туман.

#### Шаг 7. вставка в `lib/main.dart`

В `lib/main.dart` найдите строку `if (event.kind == PointerDeviceKind.touch) _game.showJoystick();` и вставьте после неё строки «+»:

```diff
       if (event.kind == PointerDeviceKind.touch) _game.showJoystick();
+      _game.again();
     },
```

Новый вариант:

```dart
      if (event.kind == PointerDeviceKind.touch) _game.showJoystick();
      _game.again();
    },
```

#### Шаг 8. замена в `lib/game.dart`

В `lib/game.dart` найдите строку `import 'package:flutter/services.dart' show KeyEvent, LogicalKeyboardKey;` и замените строки «-» строками «+»:

```diff
 import 'package:flutter/painting.dart' show EdgeInsets;
-import 'package:flutter/services.dart' show KeyEvent, LogicalKeyboardKey;
-import 'package:flutter/widgets.dart' show Color, KeyEventResult, Paint;
+import 'package:flutter/services.dart'
+    show KeyDownEvent, KeyEvent, LogicalKeyboardKey;
+import 'package:flutter/widgets.dart'
+    show AppLifecycleState, Color, KeyEventResult, Paint;
 import 'package:flutter3d/flutter3d.dart';
```

Новый вариант:

```dart
import 'package:flutter/painting.dart' show EdgeInsets;
import 'package:flutter/services.dart'
    show KeyDownEvent, KeyEvent, LogicalKeyboardKey;
import 'package:flutter/widgets.dart'
    show AppLifecycleState, Color, KeyEventResult, Paint;
import 'package:flutter3d/flutter3d.dart';
```

#### Шаг 9. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `import 'keeper.dart';` и вставьте после неё строки «+»:

```diff
 import 'keeper.dart';
+import 'wisp.dart';
+
+/// Чем кончилась партия, или что она ещё идёт.
+enum Phase { playing, won, lost }
 
```

Новый вариант:

```dart
import 'keeper.dart';
import 'wisp.dart';

/// Чем кончилась партия, или что она ещё идёт.
enum Phase { playing, won, lost }

```

#### Шаг 10. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `/// Сколько жаровен горит.` и вставьте перед ней строки «+»:

```diff
 
+  Phase phase = Phase.playing;
+  bool get playing => phase == Phase.playing;
+
+  /// Насколько стемнело: от нуля днём до единицы ночью.
+  double get dusk => (elapsed / nightLength).clamp(0.0, 1.0);
+
+  bool _againAsked = false;
+  bool _pausedForFocus = false;
+
+  /// Секунд с конца партии: раньше [againAfter] итог не сбросить.
+  double _over = 0.0;
+  static const double againAfter = 1.5;
+  bool get canAgain => !playing && _over >= againAfter;
+
+  /// Пауза клавишей Esc или P.
+  bool held = false;
+
+  late final WispSwarm wisps;
+  late final AtmosphereComponent atmosphere;
+
   /// Сколько жаровен горит.
```

Новый вариант:

```dart

  Phase phase = Phase.playing;
  bool get playing => phase == Phase.playing;

  /// Насколько стемнело: от нуля днём до единицы ночью.
  double get dusk => (elapsed / nightLength).clamp(0.0, 1.0);

  bool _againAsked = false;
  bool _pausedForFocus = false;

  /// Секунд с конца партии: раньше [againAfter] итог не сбросить.
  double _over = 0.0;
  static const double againAfter = 1.5;
  bool get canAgain => !playing && _over >= againAfter;

  /// Пауза клавишей Esc или P.
  bool held = false;

  late final WispSwarm wisps;
  late final AtmosphereComponent atmosphere;

  /// Сколько жаровен горит.
```

#### Шаг 11. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `..setLocalForward(sunGoes);` и вставьте после неё строки «+»:

```diff
       ..setLocalForward(sunGoes);
+    // День за 90 секунд игры: время ставят шаги, не часы.
+    atmosphere = AtmosphereComponent(cycle: _day, sun: sun, rate: 0.0);
+    wisps = WispSwarm(device);
     scene
```

Новый вариант:

```dart
      ..setLocalForward(sunGoes);
    // День за 90 секунд игры: время ставят шаги, не часы.
    atmosphere = AtmosphereComponent(cycle: _day, sun: sun, rate: 0.0);
    wisps = WispSwarm(device);
    scene
```

#### Шаг 12. замена в `lib/game.dart`

В `lib/game.dart` найдите строку `afterStep: keeper.placeSensor,` и замените строки «-» строками «+»:

```diff
         world: collisionWorld,
-        afterStep: keeper.placeSensor,
+        afterStep: () {
+          keeper.placeSensor();
+          wisps.placeBodies();
+        },
       ),
```

Новый вариант:

```dart
        world: collisionWorld,
        afterStep: () {
          keeper.placeSensor();
          wisps.placeBodies();
        },
      ),
```

#### Шаг 13. замена в `lib/game.dart`

В `lib/game.dart` найдите строку `camera.viewport.add(Hud());` и замените строки «-» строками «+»:

```diff
     );
-    camera.viewport.add(Hud());
+    camera.viewport.addAll(<Component>[Hud(), Hint(), ResultBanner()]);
     fire = Fire(device);
```

Новый вариант:

```dart
    );
    camera.viewport.addAll(<Component>[Hud(), Hint(), ResultBanner()]);
    fire = Fire(device);
```

#### Шаг 14. замена в `lib/game.dart`

В `lib/game.dart` найдите строку `addAll(<Component>[keeper, embers, FlameChaseCameraComponent(chase)]);` и замените строки «-» строками «+»:

```diff
     )..update(0.0);
-    addAll(<Component>[keeper, embers, FlameChaseCameraComponent(chase)]);
+    addAll(<Component>[
+      atmosphere,
+      keeper,
+      embers,
+      wisps,
+      FlameChaseCameraComponent(chase),
+    ]);
   }
```

Новый вариант:

```dart
    )..update(0.0);
    addAll(<Component>[
      atmosphere,
      keeper,
      embers,
      wisps,
      FlameChaseCameraComponent(chase),
    ]);
  }
```

#### Шаг 15. две правки в `lib/game.dart`

В `lib/game.dart` найдите строку `directionToSun: -sunGoes.normalized(),` и вставьте после неё строки «+»:

```diff
       directionToSun: -sunGoes.normalized(),
+      // Ореол солнца у горизонта гаснет к ночи, иначе небо над морем светлое.
+      glowStrength: 0.3 * (1.0 - dusk),
     ),
```

Новый вариант:

```dart
      directionToSun: -sunGoes.normalized(),
      // Ореол солнца у горизонта гаснет к ночи, иначе небо над морем светлое.
      glowStrength: 0.3 * (1.0 - dusk),
    ),
```

В `lib/game.dart` найдите строку `bloom: const BloomSettings(intensity: 0.12),` и замените строки «-» строками «+»:

```diff
     ),
-    bloom: const BloomSettings(intensity: 0.12),
+    // Ночью у ярких огней — гало и блик объектива, а воздух светится:
+    // объёмный туман ловит свет жаровен, огоньков и луны.
+    bloom: BloomSettings(
+      intensity: 0.12,
+      halation: 1.0,
+      lensFlare: LensFlareSettings(
+        enabled: dusk > 0.4,
+        intensity: 0.12 * dusk,
+        ghosts: 3,
+        halo: 0.15,
+      ),
+    ),
+    volumetricFog: VolumetricFogSettings(
+      enabled: dusk > 0.3,
+      density: 0.012 * dusk,
+      anisotropy: 0.5,
+      distance: 50.0,
+    ),
   );
```

Новый вариант:

```dart
    ),
    // Ночью у ярких огней — гало и блик объектива, а воздух светится:
    // объёмный туман ловит свет жаровен, огоньков и луны.
    bloom: BloomSettings(
      intensity: 0.12,
      halation: 1.0,
      lensFlare: LensFlareSettings(
        enabled: dusk > 0.4,
        intensity: 0.12 * dusk,
        ghosts: 3,
        halo: 0.15,
      ),
    ),
    volumetricFog: VolumetricFogSettings(
      enabled: dusk > 0.3,
      density: 0.012 * dusk,
      anisotropy: 0.5,
      distance: 50.0,
    ),
  );
```

#### Шаг 16. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `fire.flames.burstAt(Fire.spark, at, elevation: 1.0);` и вставьте после неё строки «+»:

```diff
       fire.flames.burstAt(Fire.spark, at, elevation: 1.0);
 
+  /// Хвост огонька.
+  void trail(Vector2 at) => fire.flames.burstAt(wispTrail, at, elevation: 1.1);
+
+  static final AtmosphereCycle _day = AtmosphereCycle(<AtmosphereKey>[
+    AtmosphereKey(
+      time: 0.0,
+      atmosphere: _air(
+        const LinearColor(0.26, 0.52, 0.88),
+        haze: const LinearColor(0.7, 0.78, 0.88),
+        sun: 2.0,
+        ambient: 0.6,
+      ),
+    ),
+    AtmosphereKey(
+      time: 45.0,
+      atmosphere: _air(
+        const LinearColor(0.24, 0.36, 0.6),
+        haze: const LinearColor(0.62, 0.64, 0.7),
+        sun: 1.3,
+        ambient: 0.4,
+      ),
+    ),
+    AtmosphereKey(
+      time: 70.0,
+      atmosphere: _air(
+        const LinearColor(0.2, 0.12, 0.2),
+        haze: const LinearColor(0.62, 0.34, 0.26),
+        sun: 0.45,
+        ambient: 0.18,
+        light: const LinearColor(1.0, 0.5, 0.25),
+      ),
+    ),
+    for (final time in <double>[nightLength, 199.0])
+      AtmosphereKey(
+        time: time,
+        atmosphere: _air(
+          const LinearColor(0.004, 0.008, 0.025),
+          haze: const LinearColor(0.02, 0.035, 0.07),
+          sun: 0.1,
+          ambient: 0.06,
+          light: const LinearColor(0.55, 0.7, 1.0),
+        ),
+      ),
+  ], period: 200.0);
+
+  /// Воздух одного часа: небо в зените, дымка у горизонта (она же туман),
+  /// солнце (ночью — луна) и рассеянный свет.
+  static Atmosphere _air(
+    LinearColor sky, {
+    required LinearColor haze,
+    required double sun,
+    required double ambient,
+    LinearColor light = const LinearColor(1.0, 0.97, 0.9),
+  }) => Atmosphere(
+    sky: sky,
+    fogColor: haze,
+    fogDensity: 0.003,
+    fogHeightFalloff: 0.08,
+    sunColor: light,
+    sunIntensity: sun * LightNode.legacyUnit,
+    ambientColor: const LinearColor(0.6, 0.7, 1.0),
+    ambientIntensity: ambient * LightNode.legacyUnit,
+  );
+
   @override
   void fixedUpdate(double step) {
```

Новый вариант:

```dart
      fire.flames.burstAt(Fire.spark, at, elevation: 1.0);

  /// Хвост огонька.
  void trail(Vector2 at) => fire.flames.burstAt(wispTrail, at, elevation: 1.1);

  static final AtmosphereCycle _day = AtmosphereCycle(<AtmosphereKey>[
    AtmosphereKey(
      time: 0.0,
      atmosphere: _air(
        const LinearColor(0.26, 0.52, 0.88),
        haze: const LinearColor(0.7, 0.78, 0.88),
        sun: 2.0,
        ambient: 0.6,
      ),
    ),
    AtmosphereKey(
      time: 45.0,
      atmosphere: _air(
        const LinearColor(0.24, 0.36, 0.6),
        haze: const LinearColor(0.62, 0.64, 0.7),
        sun: 1.3,
        ambient: 0.4,
      ),
    ),
    AtmosphereKey(
      time: 70.0,
      atmosphere: _air(
        const LinearColor(0.2, 0.12, 0.2),
        haze: const LinearColor(0.62, 0.34, 0.26),
        sun: 0.45,
        ambient: 0.18,
        light: const LinearColor(1.0, 0.5, 0.25),
      ),
    ),
    for (final time in <double>[nightLength, 199.0])
      AtmosphereKey(
        time: time,
        atmosphere: _air(
          const LinearColor(0.004, 0.008, 0.025),
          haze: const LinearColor(0.02, 0.035, 0.07),
          sun: 0.1,
          ambient: 0.06,
          light: const LinearColor(0.55, 0.7, 1.0),
        ),
      ),
  ], period: 200.0);

  /// Воздух одного часа: небо в зените, дымка у горизонта (она же туман),
  /// солнце (ночью — луна) и рассеянный свет.
  static Atmosphere _air(
    LinearColor sky, {
    required LinearColor haze,
    required double sun,
    required double ambient,
    LinearColor light = const LinearColor(1.0, 0.97, 0.9),
  }) => Atmosphere(
    sky: sky,
    fogColor: haze,
    fogDensity: 0.003,
    fogHeightFalloff: 0.08,
    sunColor: light,
    sunIntensity: sun * LightNode.legacyUnit,
    ambientColor: const LinearColor(0.6, 0.7, 1.0),
    ambientIntensity: ambient * LightNode.legacyUnit,
  );

  @override
  void fixedUpdate(double step) {
```

#### Шаг 17. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `void fixedUpdate(double step) {` и вставьте после неё строки «+»:

```diff
   void fixedUpdate(double step) {
+    if (_againAsked) {
+      _againAsked = false;
+      _restart();
+    }
+    if (!playing) {
+      _over += step;
+      return;
+    }
     elapsed += step;
```

Новый вариант:

```dart
  void fixedUpdate(double step) {
    if (_againAsked) {
      _againAsked = false;
      _restart();
    }
    if (!playing) {
      _over += step;
      return;
    }
    elapsed += step;
```

#### Шаг 18. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `elapsed += step;` и вставьте после неё строки «+»:

```diff
     elapsed += step;
+    atmosphere.time = elapsed;
+    // Солнце клонится: к ночи тени длиннее, а свет — косой лунный.
+    sun.setLocalForward(sunGoes..y = -0.42 + 0.3 * dusk);
+    if (litBraziers == braziers) {
+      phase = Phase.won;
+    } else if (elapsed >= nightLength) {
+      phase = Phase.lost;
+    }
+  }
+
+  /// Пробел или касание после конца: новая партия с того же зерна.
+  /// Ждёт [againAfter]: случайное касание не сотрёт итог, его успеют прочесть.
+  void again() {
+    if (canAgain) _againAsked = true;
+  }
+
+  /// Esc или P: пауза и обратно. Встаёт движок, когда надпись «Пауза» уже
+  /// выставлена ([ResultBanner]).
+  void hold() {
+    if (held) {
+      held = false;
+      resumeEngine();
+    } else if (playing) {
+      held = true;
+    }
+  }
+
+  void _restart() {
+    random = math.Random(seed);
+    elapsed = 0.0;
+    atmosphere.time = 0.0;
+    phase = Phase.playing;
+    _over = 0.0;
+    keeper.reset();
+    embers.clear();
+    wisps.clear();
+    for (final brazier in braziers3d) {
+      brazier.reset();
+    }
+    fire.flames.system.clear();
+    fire.soot.system.clear();
+  }
+
+  /// Окно или вкладка без фокуса — игра стоит, а с ней и таймер ночи.
+  @override
+  void lifecycleStateChange(AppLifecycleState state) {
+    super.lifecycleStateChange(state);
+    if (state == AppLifecycleState.resumed) {
+      if (_pausedForFocus) resumeEngine();
+      _pausedForFocus = false;
+    } else if (!paused) {
+      pauseEngine();
+      _pausedForFocus = true;
+    }
   }
```

Новый вариант:

```dart
    elapsed += step;
    atmosphere.time = elapsed;
    // Солнце клонится: к ночи тени длиннее, а свет — косой лунный.
    sun.setLocalForward(sunGoes..y = -0.42 + 0.3 * dusk);
    if (litBraziers == braziers) {
      phase = Phase.won;
    } else if (elapsed >= nightLength) {
      phase = Phase.lost;
    }
  }

  /// Пробел или касание после конца: новая партия с того же зерна.
  /// Ждёт [againAfter]: случайное касание не сотрёт итог, его успеют прочесть.
  void again() {
    if (canAgain) _againAsked = true;
  }

  /// Esc или P: пауза и обратно. Встаёт движок, когда надпись «Пауза» уже
  /// выставлена ([ResultBanner]).
  void hold() {
    if (held) {
      held = false;
      resumeEngine();
    } else if (playing) {
      held = true;
    }
  }

  void _restart() {
    random = math.Random(seed);
    elapsed = 0.0;
    atmosphere.time = 0.0;
    phase = Phase.playing;
    _over = 0.0;
    keeper.reset();
    embers.clear();
    wisps.clear();
    for (final brazier in braziers3d) {
      brazier.reset();
    }
    fire.flames.system.clear();
    fire.soot.system.clear();
  }

  /// Окно или вкладка без фокуса — игра стоит, а с ней и таймер ночи.
  @override
  void lifecycleStateChange(AppLifecycleState state) {
    super.lifecycleStateChange(state);
    if (state == AppLifecycleState.resumed) {
      if (_pausedForFocus) resumeEngine();
      _pausedForFocus = false;
    } else if (!paused) {
      pauseEngine();
      _pausedForFocus = true;
    }
  }
```

#### Шаг 19. замена в `lib/game.dart`

В `lib/game.dart` найдите строку `) => inputBridge.onGameKeyEvent(event, keysPressed);` и замените строки «-» строками «+»:

```diff
     Set<LogicalKeyboardKey> keysPressed,
-  ) => inputBridge.onGameKeyEvent(event, keysPressed);
+  ) {
+    if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.space) {
+      again();
+    }
+    if (event is KeyDownEvent &&
+        (event.logicalKey == LogicalKeyboardKey.escape ||
+            event.logicalKey == LogicalKeyboardKey.keyP)) {
+      hold();
+    }
+    return inputBridge.onGameKeyEvent(event, keysPressed);
+  }
 }
```

Новый вариант:

```dart
    Set<LogicalKeyboardKey> keysPressed,
  ) {
    if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.space) {
      again();
    }
    if (event is KeyDownEvent &&
        (event.logicalKey == LogicalKeyboardKey.escape ||
            event.logicalKey == LogicalKeyboardKey.keyP)) {
      hold();
    }
    return inputBridge.onGameKeyEvent(event, keysPressed);
  }
}
```

Запуск:

```sh
flutter run -d macos
```

Проверить глазами: к 70-й секунде закат, к 90-й синяя ночь, огни с ореолом и бликом линзы, воздух светится; огоньки уносят угольки — у хранителя сноп искр, в счётчике «огонёк украл!»; первые 8 секунд внизу подсказка, Esc или P — пауза; итог партии не сбросить раньше чем через полторы секунды.

<a id="step-06"></a>

## 06 · тест партии и web

Что появится: лента ввода, тест целой партии без окна и GPU, автопилот и web-сборка.

Ветка `ember/step-06-ship` — это `ember/step-05-night` плюс правки ниже. Догнать готовое: `tool/goto.sh 06`.

Код вехи: <https://github.com/pleiondev/flutter3d-voronezh-meetup/tree/ember/step-06-ship/ember_keeper>

Сравнить с прошлой вехой: <https://github.com/pleiondev/flutter3d-voronezh-meetup/compare/ember/step-05-night...ember/step-06-ship>

![06 · тест партии и web](docs/steps/06-ship.png)

Ассеты: одна команда. Готовый код: 8 файлов (вставить). Вживую: 9 вставок, 39 строк кода игры.

### Ассеты

Модели и ленты — файлы, их не набирают.

#### Шаг 1. Команда: ассеты вехи

Выполните в корне проекта:

```sh
git checkout ember/step-06-ship -- \
  test/tapes/lose.json \
  test/tapes/win.json
```

### Готовый код и код игры

В нём: автопилот `lib/pilot.dart`, лента `lib/tape.dart`, тесты партии, `tool/build_web.sh`, `web/index.html` (без WebGPU и WebGL2 — понятный текст вместо исключения) и `tool/record_win_test.dart` — он перезаписывает ленты `test/tapes/*.json` (`flutter test tool/record_win_test.dart`).

#### Шаг 2. готовый код `lib/pilot.dart`

<details><summary>lib/pilot.dart · готовый код, 67 строк — Автопилот для видео и для записи ленты победы: к ближайшему угольку,</summary>

Создайте файл `lib/pilot.dart` и вставьте в него готовый код:

```dart
import 'package:flame/components.dart';
import 'package:flutter3d/flutter3d.dart' show Registration;

import 'brazier.dart';
import 'game.dart';
import 'keeper.dart';

/// Автопилот для видео и для записи ленты победы: к ближайшему угольку,
/// а с полными руками (или когда угольков нет) — к ближайшей холодной
/// жаровне. Пишет туда же, куда стик, перед каждым шагом.
final class Pilot extends Component with HasGameReference<EmberKeeperGame> {
  /// Зажигает не больше [braziers] жаровен: с тремя пилот дожидается ночи
  /// и огоньков.
  Pilot({this.braziers = EmberKeeperGame.braziers});

  final int braziers;
  Registration? _listening;

  @override
  void onMount() {
    super.onMount();
    _listening = game.beforeEachStep(() {
      final axis = steer(game, braziers: braziers);
      game.input.setStickAxis(axis.x, axis.y);
    });
  }

  @override
  void onRemove() {
    _listening?.cancel();
    super.onRemove();
  }

  /// Куда вести хранителя сейчас: x вправо, y вперёд, длиной не больше 1.
  static Vector2 steer(
    EmberKeeperGame game, {
    int braziers = EmberKeeperGame.braziers,
  }) {
    if (!game.playing) return Vector2.zero();
    final keeper = game.keeper;
    final at = keeper.position;
    final embers = game.embers.embers;
    final cold = game.litBraziers >= braziers
        ? const <Brazier>[]
        : game.braziers3d.where((b) => !b.lit);
    final toBrazier =
        keeper.carried == Keeper.hands ||
        (keeper.carried > 0 && embers.isEmpty);
    final targets = <Vector2>[
      if (toBrazier)
        for (final b in cold) b.position
      else
        for (final e in embers) e.position,
    ];
    // С полными руками и без цели — стоять и ждать огоньков.
    if (targets.isEmpty || (keeper.carried == Keeper.hands && cold.isEmpty)) {
      return Vector2.zero();
    }
    final goal = targets.reduce(
      (a, b) => a.distanceTo(at) <= b.distanceTo(at) ? a : b,
    );
    final toward = goal - at;
    if (toward.length < 0.05) return Vector2.zero();
    toward.normalize();
    return Vector2(toward.x, -toward.y);
  }
}
```

</details>

#### Шаг 3. готовый код `lib/tape.dart`

<details><summary>lib/tape.dart · готовый код, 111 строк — Записанный ввод партии: отклонение стика на каждом шаге, сжатое в</summary>

Создайте файл `lib/tape.dart` и вставьте в него готовый код:

```dart
import 'dart:convert';

import 'package:flame/components.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter3d/flutter3d.dart' show Registration;

import 'game.dart';

/// Записанный ввод партии: отклонение стика на каждом шаге, сжатое в
/// отрезки одинаковых значений. Зерно — часть ленты.
final class Tape {
  const Tape({required this.seed, required this.moves});

  factory Tape.fromJson(Map<String, Object?> json) => Tape(
    seed: json['seed']! as int,
    moves: <(int, double, double)>[
      for (final move in json['moves']! as List<Object?>)
        if (move case [final int count, final num x, final num y])
          (count, x.toDouble(), y.toDouble()),
    ],
  );

  final int seed;

  /// (сколько шагов, x, y): x вправо, y вперёд, как `InputState.moveAxis`.
  final List<(int, double, double)> moves;

  int get steps => moves.fold(0, (sum, move) => sum + move.$1);

  /// Отклонение на шаге [step] по порядку; после конца ленты — ноль.
  Vector2 at(int step) {
    var left = step;
    for (final (count, x, y) in moves) {
      if (left < count) return Vector2(x, y);
      left -= count;
    }
    return Vector2.zero();
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'seed': seed,
    'moves': <Object?>[
      for (final (count, x, y) in moves) <Object?>[count, x, y],
    ],
  };

  /// Лента из отклонений по шагам, округлённых до тысячных.
  static Tape record(int seed, Iterable<Vector2> axes) => Tape(
    seed: seed,
    moves: axes.fold(<(int, double, double)>[], (moves, axis) {
      final x = (axis.x * 1000).round() / 1000;
      final y = (axis.y * 1000).round() / 1000;
      final last = moves.isEmpty ? null : moves.last;
      if (last != null && last.$2 == x && last.$3 == y) {
        moves.last = (last.$1 + 1, x, y);
      } else {
        moves.add((1, x, y));
      }
      return moves;
    }),
  );
}

/// Отладочная запись: F8 начинает, второе F8 кладёт ленту в буфер обмена.
/// Пишет то, что прочтёт шаг, до шага.
final class TapeRecorder extends Component
    with HasGameReference<EmberKeeperGame> {
  final List<Vector2> _axes = <Vector2>[];
  Registration? _listening;

  bool get recording => _listening != null;

  void toggle() {
    final listening = _listening;
    if (listening == null) {
      _axes.clear();
      _listening = game.beforeEachStep(() => _axes.add(game.input.moveAxis));
      return;
    }
    listening.cancel();
    _listening = null;
    final tape = jsonEncode(Tape.record(game.seed, _axes).toJson());
    Clipboard.setData(ClipboardData(text: tape));
  }
}

/// Ведёт хранителя по ленте: перед каждым шагом ставит её отклонение
/// туда, куда пишет стик.
final class TapePlayer extends Component
    with HasGameReference<EmberKeeperGame> {
  TapePlayer(this.tape);

  final Tape tape;
  int step = 0;
  Registration? _listening;

  @override
  void onMount() {
    super.onMount();
    _listening = game.beforeEachStep(() {
      final axis = tape.at(step++);
      game.input.setStickAxis(axis.x, axis.y);
    });
  }

  @override
  void onRemove() {
    _listening?.cancel();
    super.onRemove();
  }
}
```

</details>

#### Шаг 4. готовый код `test/playthrough_test.dart`

<details><summary>test/playthrough_test.dart · готовый код, 50 строк — Партия целиком, без окна и GPU: записанный ввод до победы и пустой ввод</summary>

Создайте файл `test/playthrough_test.dart` и вставьте в него готовый код:

```dart
/// Партия целиком, без окна и GPU: записанный ввод до победы и пустой ввод
/// до ночи. Лента пишется `flutter test tool/record_win_test.dart`.
library;

import 'dart:convert';
import 'dart:io';

import 'package:ember_keeper/game.dart';
import 'package:ember_keeper/tape.dart';
import 'package:flame_flutter3d/testing.dart';
import 'package:flutter3d/flutter3d.dart' show Registration;
import 'package:flutter3d_cpu/testing.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

Map<String, Object?> _load(String name) =>
    jsonDecode(File('test/tapes/$name.json').readAsStringSync())
        as Map<String, Object?>;

void main() {
  // Всё, что в игре открывает устройство само, открывает программное.
  late final Registration opener;
  setUpAll(
    () => opener = overrideSharedDeviceOpener(
      (request) async => cpuTestDevice().device,
    ),
  );
  tearDownAll(() => opener.cancel());

  for (final (name, ends) in <(String, Phase)>[
    ('win', Phase.won),
    ('lose', Phase.lost),
  ]) {
    test(
      'the $name tape ends the same way at the same step, three times',
      () async {
        final json = _load(name);
        final tape = Tape.fromJson(json);
        final at = <int>[];
        for (var run = 0; run < 3; run++) {
          final game = await play(tape);
          expect(game.phase, ends);
          at.add(game.stepCount);
        }
        expect(at, everyElement(json['endsAtStep']));
      },
    );
  }
}
```

</details>

#### Шаг 5. готовый код `tool/build_web.sh`

<details><summary>tool/build_web.sh · готовый код, 9 строк — Web-сборка для meetup.pleion.dev/flame/: build/web</summary>

Создайте файл `tool/build_web.sh` и вставьте в него готовый код:

```sh
#!/usr/bin/env bash
# Web-сборка для meetup.pleion.dev/flame/: build/web.
#   bash tool/build_web.sh                       — игра
#   bash tool/build_web.sh --dart-define=EMBER_PILOT=5  — с автопилотом
set -euo pipefail
cd "$(dirname "$0")/.."
mise exec flutter@3.50.2 -- flutter build web --release \
  --base-href /flame/ --pwa-strategy=none "$@"
echo "build/web готов: $(du -sh build/web | cut -f1)"
```

</details>

#### Шаг 6. готовый код `tool/record_win_test.dart`

<details><summary>tool/record_win_test.dart · готовый код, 56 строк — Пишет ленты для test/playthrough_test.dart</summary>

Создайте файл `tool/record_win_test.dart` и вставьте в него готовый код:

```dart
/// Пишет ленты для test/playthrough_test.dart:
///
///     flutter test tool/record_win_test.dart
///
/// Победу проходит автопилот, его отклонения по шагам и есть лента; затем
/// лента проигрывается заново, и шаг победы берётся из проигрыша.
library;

import 'dart:convert';
import 'dart:io';

import 'package:ember_keeper/game.dart';
import 'package:ember_keeper/pilot.dart';
import 'package:ember_keeper/tape.dart';
import 'package:flutter3d/flutter3d.dart' show Vector2;
import 'package:flutter_test/flutter_test.dart';

import '../test/support.dart';

void main() {
  test('record the winning and the losing tape', () async {
    final game = await openGame();
    final axes = <Vector2>[];
    while (game.playing) {
      final axis = Pilot.steer(game);
      axes.add(axis);
      game.input.setStickAxis(axis.x, axis.y);
      runSteps(game, 1);
    }
    expect(game.phase, Phase.won);
    final win = Tape.record(game.seed, axes);
    final replay = await play(win);
    expect(replay.phase, Phase.won);
    // С переводом строки в конце: лента — текстовый файл, как любой в репозитории.
    File('test/tapes/win.json').writeAsStringSync(
      '${const JsonEncoder.withIndent(' ').convert(<String, Object?>{
        ...win.toJson(),
        'ends': 'won',
        'endsAtStep': replay.stepCount,
      })}\n',
    );
    const lose = Tape(
      seed: 1,
      moves: <(int, double, double)>[(90 * 60 + 60, 0, 0)],
    );
    final lost = await play(lose);
    expect(lost.phase, Phase.lost);
    File('test/tapes/lose.json').writeAsStringSync(
      '${const JsonEncoder.withIndent(' ').convert(<String, Object?>{
        ...lose.toJson(),
        'ends': 'lost',
        'endsAtStep': lost.stepCount,
      })}\n',
    );
  });
}
```

</details>

#### Шаг 7. готовый код `web/index.html`

<details><summary>web/index.html · готовый код, 89 строк — без WebGPU и WebGL2 страница говорит по-русски, что нужно, а не показывает исключение движка</summary>

Сотрите всё в `web/index.html` и вставьте готовый код:

```html
<!DOCTYPE html>
<html lang="ru">
<head>
  <!--
    If you are serving your web app in a path other than the root, change the
    href value below to reflect the base path you are serving from.

    The path provided below has to start and end with a slash "/" in order for
    it to work correctly.

    For more details:
    * https://developer.mozilla.org/en-US/docs/Web/HTML/Element/base

    This is a placeholder for base href that will be replaced by the value of
    the `--base-href` argument provided to `flutter build`.
  -->
  <base href="$FLUTTER_BASE_HREF">

  <meta charset="UTF-8">
  <meta content="IE=Edge" http-equiv="X-UA-Compatible">
  <meta name="description" content="A new Flutter project.">

  <!--
    Uncomment the tag below to lay the app out underneath the parts of the
    screen that the device obstructs, such as a display cutout, the rounded
    corners of the screen, or a home indicator.

    Without it, the browser keeps the app clear of them, and `SafeArea` and
    `MediaQuery.paddingOf` report no padding. With it, the app covers the whole
    screen, and it is up to the app to keep its own content out of the way,
    which is what `SafeArea` is for.
  -->
  <!-- <meta name="viewport" content="width=device-width, initial-scale=1.0, viewport-fit=cover"> -->

  <!-- iOS meta tags & icons -->
  <meta name="mobile-web-app-capable" content="yes">
  <meta name="apple-mobile-web-app-status-bar-style" content="black">
  <meta name="apple-mobile-web-app-title" content="ember_keeper">
  <link rel="apple-touch-icon" href="icons/Icon-192.png">

  <!-- Favicon -->
  <link rel="icon" type="image/png" href="favicon.png"/>

  <title>Хранитель огня</title>
  <link rel="manifest" href="manifest.json">
</head>
<body style="margin:0;background:#14161a">
  <!--
    You can customize the "flutter_bootstrap.js" script.
    This is useful to provide a custom configuration to the Flutter loader
    or to give the user feedback during the initialization process.

    For more details:
    * https://docs.flutter.dev/platform-integration/web/initialization
  -->
  <!--
    Before the engine loads: a browser with neither WebGPU nor WebGL2 (with
    float colour targets) cannot draw the game, so it is told so in words,
    not with the engine's exception.
  -->
  <div id="no-gpu" style="position:fixed;inset:0;display:none;align-items:center;justify-content:center;padding:32px;background:#14161a;color:#ffe2a8;font:18px/1.5 system-ui,sans-serif;text-align:center">
    <div>
      <p style="font-size:24px;margin:0 0 12px">Игре нужна видеокарта</p>
      <p style="margin:0">Этот браузер не даёт странице ни WebGPU, ни WebGL2, поэтому 3D не запустится.<br>
      Откройте игру в свежем Chrome, Edge или Safari или включите в настройках браузера аппаратное ускорение.</p>
    </div>
  </div>
  <script>
    (async () => {
      let ok = false;
      try {
        ok = !!(navigator.gpu && await navigator.gpu.requestAdapter());
      } catch (_) {}
      if (!ok) {
        const gl = document.createElement('canvas').getContext('webgl2');
        ok = !!(gl && gl.getExtension('EXT_color_buffer_float'));
      }
      if (!ok) {
        const note = document.getElementById('no-gpu');
        note.style.display = 'flex';
        return;
      }
      const script = document.createElement('script');
      script.src = 'flutter_bootstrap.js';
      document.body.append(script);
    })();
  </script>
</body>
</html>
```

</details>

#### Шаг 8. готовые правки `lib/ember.dart`

<details><summary>lib/ember.dart · 1 правка, 1 строка</summary>

В `lib/ember.dart` найдите строку `static const double every = 1.2;` и замените строки «-» строками «+»:

```diff
   /// Секунд между угольками.
-  static const double every = 1.2;
+  static const double every = 2.2;
 
```

Новый вариант:

```dart
  /// Секунд между угольками.
  static const double every = 2.2;

```

</details>

#### Шаг 9. готовые правки `test/support.dart`

<details><summary>test/support.dart · 2 правки, 14 строк</summary>

В `test/support.dart` найдите строку `import 'package:ember_keeper/game.dart';` и вставьте после неё строки «+»:

```diff
 import 'package:ember_keeper/game.dart';
+import 'package:ember_keeper/tape.dart';
 import 'package:flame_test/flame_test.dart';
```

Новый вариант:

```dart
import 'package:ember_keeper/game.dart';
import 'package:ember_keeper/tape.dart';
import 'package:flame_test/flame_test.dart';
```

В `test/support.dart` найдите строку `}` и вставьте после неё строки «+»:

```diff
   return done;
 }
+
+/// Проигрывает [tape] с её зерна, шаг за шагом, пока партия не кончится или
+/// лента не выйдет на минуту за свой конец.
+Future<EmberKeeperGame> play(Tape tape) async {
+  final game = await openGame(seed: tape.seed);
+  var step = 0;
+  while (game.playing && step < tape.steps + 3600) {
+    final axis = tape.at(step++);
+    game.input.setStickAxis(axis.x, axis.y);
+    runSteps(game, 1);
+  }
+  return game;
+}
```

Новый вариант:

```dart
  return done;
}

/// Проигрывает [tape] с её зерна, шаг за шагом, пока партия не кончится или
/// лента не выйдет на минуту за свой конец.
Future<EmberKeeperGame> play(Tape tape) async {
  final game = await openGame(seed: tape.seed);
  var step = 0;
  while (game.playing && step < tape.steps + 3600) {
    final axis = tape.at(step++);
    game.input.setStickAxis(axis.x, axis.y);
    runSteps(game, 1);
  }
  return game;
}
```

</details>

Игра пишет ввод на ленту (F8) и играет с ленты; автопилот включается `--dart-define`.

#### Шаг 10. вставка в `lib/main.dart`

В `lib/main.dart` найдите строку `import 'game.dart';` и вставьте после неё строки «+»:

```diff
 import 'game.dart';
+import 'pilot.dart';
 
```

Новый вариант:

```dart
import 'game.dart';
import 'pilot.dart';

```

#### Шаг 11. вставка в `lib/main.dart`

В `lib/main.dart` найдите строку `final EmberKeeperGame _game = EmberKeeperGame();` и вставьте после неё строки «+»:

```diff
   final EmberKeeperGame _game = EmberKeeperGame();
 
+  /// `--dart-define=EMBER_PILOT=5` ведёт хранителя сам: для видео и проверок
+  /// без рук. С тремя он зажигает три жаровни и дожидается ночи.
+  static const int _pilot = int.fromEnvironment('EMBER_PILOT');
+
+  @override
+  void initState() {
+    super.initState();
+    if (_pilot > 0) _game.add(Pilot(braziers: _pilot));
+  }
+
   @override
   void dispose() {
```

Новый вариант:

```dart
  final EmberKeeperGame _game = EmberKeeperGame();

  /// `--dart-define=EMBER_PILOT=5` ведёт хранителя сам: для видео и проверок
  /// без рук. С тремя он зажигает три жаровни и дожидается ночи.
  static const int _pilot = int.fromEnvironment('EMBER_PILOT');

  @override
  void initState() {
    super.initState();
    if (_pilot > 0) _game.add(Pilot(braziers: _pilot));
  }

  @override
  void dispose() {
```

#### Шаг 12. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `import 'keeper.dart';` и вставьте после неё строки «+»:

```diff
 import 'keeper.dart';
+import 'tape.dart';
 import 'wisp.dart';
```

Новый вариант:

```dart
import 'keeper.dart';
import 'tape.dart';
import 'wisp.dart';
```

#### Шаг 13. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `Phase phase = Phase.playing;` и вставьте перед ней строки «+»:

```diff
 
+  /// Шагов партии: по нему тест сверяет, когда она кончилась.
+  int stepCount = 0;
+
+  /// F8 — записать ленту ввода (отладка).
+  final TapeRecorder recorder = TapeRecorder();
+
   Phase phase = Phase.playing;
```

Новый вариант:

```dart

  /// Шагов партии: по нему тест сверяет, когда она кончилась.
  int stepCount = 0;

  /// F8 — записать ленту ввода (отладка).
  final TapeRecorder recorder = TapeRecorder();

  Phase phase = Phase.playing;
```

#### Шаг 14. замена в `lib/game.dart`

В `lib/game.dart` найдите строку `add(inputBridge.stepEnd());` и замените строки «-» строками «+»:

```diff
     // Закрывает шаг ввода после каждого фиксированного шага.
-    add(inputBridge.stepEnd());
+    addAll(<Component>[inputBridge.stepEnd(), recorder]);
```

Новый вариант:

```dart
    // Закрывает шаг ввода после каждого фиксированного шага.
    addAll(<Component>[inputBridge.stepEnd(), recorder]);
```

#### Шаг 15. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `elapsed += step;` и вставьте после неё строки «+»:

```diff
     elapsed += step;
+    stepCount++;
     atmosphere.time = elapsed;
```

Новый вариант:

```dart
    elapsed += step;
    stepCount++;
    atmosphere.time = elapsed;
```

#### Шаг 16. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `/// Пробел или касание после конца: новая партия с того же зерна.` и вставьте перед ней строки «+»:

```diff
 
+  /// `--dart-define=EMBER_FLAME_LAYER=true`: камера 3D смотрит в пустое
+  /// небо, и на экране остаётся один слой Flame — для слайда «два слоя».
+  static const bool flameLayerOnly = bool.fromEnvironment('EMBER_FLAME_LAYER');
+
+  @override
+  void update(double dt) {
+    super.update(dt);
+    if (flameLayerOnly && has3d) {
+      camera3d
+        ..setPosition(0.0, 5000.0, 0.0)
+        ..lookAt(Vector3(0.0, 6000.0, 1.0));
+      clearColor = const LinearColor(0.02, 0.02, 0.03);
+    }
+  }
+
   /// Пробел или касание после конца: новая партия с того же зерна.
```

Новый вариант:

```dart

  /// `--dart-define=EMBER_FLAME_LAYER=true`: камера 3D смотрит в пустое
  /// небо, и на экране остаётся один слой Flame — для слайда «два слоя».
  static const bool flameLayerOnly = bool.fromEnvironment('EMBER_FLAME_LAYER');

  @override
  void update(double dt) {
    super.update(dt);
    if (flameLayerOnly && has3d) {
      camera3d
        ..setPosition(0.0, 5000.0, 0.0)
        ..lookAt(Vector3(0.0, 6000.0, 1.0));
      clearColor = const LinearColor(0.02, 0.02, 0.03);
    }
  }

  /// Пробел или касание после конца: новая партия с того же зерна.
```

#### Шаг 17. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `elapsed = 0.0;` и вставьте после неё строки «+»:

```diff
     elapsed = 0.0;
+    stepCount = 0;
     atmosphere.time = 0.0;
```

Новый вариант:

```dart
    elapsed = 0.0;
    stepCount = 0;
    atmosphere.time = 0.0;
```

#### Шаг 18. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `}` и вставьте после неё строки «+»:

```diff
     }
+    if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.f8) {
+      recorder.toggle();
+    }
     return inputBridge.onGameKeyEvent(event, keysPressed);
```

Новый вариант:

```dart
    }
    if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.f8) {
      recorder.toggle();
    }
    return inputBridge.onGameKeyEvent(event, keysPressed);
```

Запуск:

```sh
flutter run -d macos --dart-define=EMBER_PILOT=5
```

Проверить глазами: автопилот собирает угольки и зажигает жаровни сам; `flutter test` — «All tests passed!».
