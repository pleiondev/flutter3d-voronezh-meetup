<a id="step-02"></a>

## 02 · башня

Что появится: башня — шахта 46 м и 33 площадки по спирали вдоль стен, 8 монет, выход наверху; R — заново.

Ветка `flood/step-02-tower` — это `flood/step-01-platformer` плюс правки ниже. Догнать готовое: `tool/goto.sh 02`.

Код вехи: <https://github.com/pleiondev/flutter3d-voronezh-meetup/tree/flood/step-02-tower/flood>

Сравнить с прошлой вехой: <https://github.com/pleiondev/flutter3d-voronezh-meetup/compare/flood/step-01-platformer...flood/step-02-tower>

![02 · башня](docs/steps/02-tower.png)

Башня — ассет `assets/levels/flood.json`; вживую — то, как игра её открывает и начинает заново. Воды, костров и ящиков в ней пока нет: они придут со стихиями на шаге 06.

Ассеты: одна команда. Готовый код: 1 файл (вставить). Вживую: 6 вставок, 41 строка.

### Ассеты: башня

#### Шаг 1. ассеты из ветки вехи (1 файл)

Выполните в корне проекта:

```sh
git checkout flood/step-02-tower -- \
  assets/levels/flood.json
```

### Башня по умолчанию и R — заново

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
+  defaultValue: 'assets/levels/flood.json',
 );
 
```

Новый вариант:

```dart
const String levelAsset = String.fromEnvironment(
  'level',
  defaultValue: 'assets/levels/flood.json',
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

#### Шаг 8. готовый код `test/flood_level_test.dart`

Создайте файл `test/flood_level_test.dart` и вставьте в него готовый код:

<details><summary>test/flood_level_test.dart · готовый код, 35 строк — тест башни</summary>

```dart
/// The Flood's tower, read the way the game reads it: it loads with the
/// genre's rules, has one start at its foot, the way out at the top and
/// coins on the way up.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter3d_game_platformer/flutter3d_game_platformer.dart';
import 'package:flutter3d_sim/flutter3d_sim.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final level = Level.fromJson(
    jsonDecode(File('assets/levels/flood.json').readAsStringSync())
        as Map<String, Object?>,
  );
  Iterable<EntityDef> of(String type) =>
      level.entities.where((EntityDef it) => it.type == type);

  test('the tower loads with the genre rules and breaks none', () {
    final issues = LevelValidator(
      registry: platformerRegistry(),
      rules: platformerRules(),
    ).validate(level);
    expect(issues.where((LevelIssue it) => it.isError), isEmpty);
  });

  test('one start at the foot, the way out at the top', () {
    final spawn = of(EntityTypes.playerSpawn).single;
    final exit = of(EntityTypes.exit).single;
    expect(exit.position.y - spawn.position.y, greaterThan(30.0));
    expect(of(PlatformerEntities.collectible).length, greaterThanOrEqualTo(8));
  });
}
```

</details>

Запуск:

```sh
mise exec flutter@3.50.2 -- flutter test test/flood_level_test.dart
mise exec flutter@3.50.2 -- flutter run -d macos
```

Проверить глазами: лягушка у подножия башни; по площадкам вдоль стен можно забраться наверх, R начинает заново.
