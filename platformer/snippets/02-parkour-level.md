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
