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
