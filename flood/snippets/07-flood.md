<a id="step-07"></a>

## 07 · «Потоп»

Что появится: вода по общим часам, гаснущие костры, «Вы утонули на высоте N м», таблица комнаты.

Ветка `flood/step-07-flood` — это `flood/step-06-elements` плюс правки ниже. Догнать готовое: `tool/goto.sh 07`.

Код вехи: <https://github.com/pleiondev/flutter3d-voronezh-meetup/tree/flood/step-07-flood/flood>

Сравнить с прошлой вехой: <https://github.com/pleiondev/flutter3d-voronezh-meetup/compare/flood/step-06-elements...flood/step-07-flood>

![07 · «Потоп»](docs/steps/07-flood.png)

«Потоп» для всего зала: вода в шахте поднимается по часам раунда — у всех одна, потому что это функция времени; костры гаснут под водой, голова под водой 1,5 с — выбывание с облётом камеры и «Вы утонули на высоте N м». Каустика из шага 06 работает и здесь: рябь ложится светом на стены шахты.

Ассеты: одна команда. Готовый код: 2 файла (вставить). Вживую: 17 вставок, 171 строка.

### Подсказка про воду

#### Шаг 1. замена в `lib/controls.dart`

В `lib/controls.dart` найдите строку `String hintFor({required bool touch}) {` и ниже замените строки «-» строками «+»:

```diff
 String hintFor({required bool touch}) {
-  const goal = 'Заберитесь на башню по площадкам вдоль стен.';
+  const goal = 'Вода поднимается: лезьте на башню, пока не накрыло.';
   final keys = touch
```

Новый вариант:

```dart
String hintFor({required bool touch}) {
  const goal = 'Вода поднимается: лезьте на башню, пока не накрыло.';
  final keys = touch
```

### Правило воды

Вода — функция времени от старта раунда: у всего зала одна и та же, ничего не синхронизируется.

#### Шаг 2. новый файл `lib/flood.dart`

Создайте файл `lib/flood.dart` и вставьте в него:

```dart
/// The rule of the flood, with no Flutter and no engine in it: how high the
/// water stands at a moment of the round, who has been under it too long, and
/// how the round's results are ordered.
///
/// The water's height is a function of time since the round's start, the
/// same on every client by construction; nothing here is simulated.
library;

import 'dart:math' as math;

/// How the water rises: it stands at [base] for [delay] seconds after the
/// start, then climbs [risePerSecond] metres a second up to [top].
final class FloodRule {
  /// The water of one round.
  const FloodRule({
    required this.base,
    required this.top,
    this.risePerSecond = 0.35,
    this.delay = 5.0,
  }) : assert(top >= base, 'water rises, it does not fall');

  /// Where the water stands before it starts to rise, in metres.
  final double base;

  /// Where it stops: just under the exit.
  final double top;

  /// How fast it climbs, metres a second.
  final double risePerSecond;

  /// How long it waits after the start, in seconds.
  final double delay;

  /// The water's height [seconds] after the round's start.
  double levelAt(double seconds) {
    if (seconds <= delay) return base;
    return math.min(top, base + (seconds - delay) * risePerSecond);
  }

  /// Whether the water has reached [top] by [seconds].
  bool isFullAt(double seconds) => levelAt(seconds) >= top;

  /// When the water reaches [height]: the moment a fire there goes out.
  double reaches(double height) {
    if (height <= base) return 0.0;
    return delay + (height - base) / risePerSecond;
  }
}
```

### Готовый код: выбывание

#### Шаг 3. готовый код `lib/flood.dart`, дальше

Допишите в конец `lib/flood.dart`, после части 1 (FloodRule):

<details><summary>lib/flood.dart · готовый код, 67 строк — сколько голова под водой, кто выбыл и порядок результатов</summary>

```dart
/// One player against the water: how long the head has been under, the
/// highest the feet have been, and whether that is the end of it.
final class FloodWatch {
  /// A watch that calls a player drowned after [drownAfter] seconds under.
  FloodWatch({this.drownAfter = 1.5});

  /// How long a head may stay under, in seconds.
  final double drownAfter;

  double _under = 0.0;
  double _highest = double.negativeInfinity;
  bool _drowned = false;

  /// The highest the feet have been this round.
  double get highest => _highest;

  /// How long the head has been under, without coming up.
  double get under => _under;

  /// Whether the player is out.
  bool get drowned => _drowned;

  /// One step of [dt] seconds with the feet at [feet], the head at [head]
  /// and the water at [water]. True on the one step the player drowns.
  bool watch({
    required double feet,
    required double head,
    required double water,
    required double dt,
  }) {
    if (_drowned) return false;
    _highest = math.max(_highest, feet);
    _under = head < water ? _under + dt : 0.0;
    if (_under < drownAfter) return false;
    _drowned = true;
    return true;
  }
}

/// A player's result in a flood round.
final class FloodResult {
  /// [name] reached [height]; [seconds] is the time to the exit for one who
  /// got there, null for one who did not.
  const FloodResult({required this.name, required this.height, this.seconds});

  /// Who.
  final String name;

  /// The highest the player got, in metres.
  final double height;

  /// The time to the exit, or null.
  final double? seconds;

  /// Whether the player reached the exit.
  bool get finished => seconds != null;

  /// Finishers first, fastest first; then the rest, highest first.
  static int compare(FloodResult a, FloodResult b) {
    final at = a.seconds;
    final bt = b.seconds;
    if (at != null && bt != null) return at.compareTo(bt);
    if (at != null) return -1;
    if (bt != null) return 1;
    return b.height.compareTo(a.height);
  }
}
```

</details>

### Код игры: `lib/game.dart`

Вода по общим часам раунда, костры гаснут под водой, голова под водой 1,5 с — выбывание с облётом камеры.

#### Шаг 4. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `import 'package:flutter/gestures.dart' show PointerDeviceKind;` и вставьте после неё строки «+»:

```diff
 
 import 'package:flutter/gestures.dart' show PointerDeviceKind;
+import 'dart:math' as math;
+
 import 'package:flutter/material.dart';
 import 'package:flutter/services.dart';
```

Новый вариант:

```dart

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
```

#### Шаг 5. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `import 'elements.dart';` и вставьте после неё строки «+»:

```diff
 import 'crowd.dart';
 import 'elements.dart';
+import 'flood.dart';
 import 'frog.dart';
 import 'juice.dart';
```

Новый вариант:

```dart
import 'crowd.dart';
import 'elements.dart';
import 'flood.dart';
import 'frog.dart';
import 'juice.dart';
```

#### Шаг 6. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `/// [GameScreen], started again from nothing whenever it asks…` и вставьте перед ней строки «+»:

```diff
 }
 
+/// The flood of [level]: the water stands at the tower's floor and stops
+/// just under the exit. Alone it starts six seconds into the run, time to
+/// look round and find the stair; in a room, five after the host's start.
+FloodRule floodRuleOf(Level level, {required bool inRoom}) {
+  final exit = level.entities.firstWhere(
+    (EntityDef it) => it.type == EntityTypes.exit,
+  );
+  final size = exit.vector('size') ?? Vector3.all(3.0);
+  final exitFloor = exit.position.y - size.y / 2;
+  return FloodRule(
+    base: 0.2,
+    top: exitFloor - 0.4,
+    // Faster than the 0.35 first planned: the tower is climbed in under
+    // thirty seconds, and the water has to be felt on the way up.
+    risePerSecond: 0.5,
+    delay: inRoom ? 5.0 : 6.0,
+  );
+}
+
+
 /// [GameScreen], started again from nothing whenever it asks: a new key is a
 /// new state, so the level, the runner, the coins and the clock are all new.
```

Новый вариант:

```dart
}

/// The flood of [level]: the water stands at the tower's floor and stops
/// just under the exit. Alone it starts six seconds into the run, time to
/// look round and find the stair; in a room, five after the host's start.
FloodRule floodRuleOf(Level level, {required bool inRoom}) {
  final exit = level.entities.firstWhere(
    (EntityDef it) => it.type == EntityTypes.exit,
  );
  final size = exit.vector('size') ?? Vector3.all(3.0);
  final exitFloor = exit.position.y - size.y / 2;
  return FloodRule(
    base: 0.2,
    top: exitFloor - 0.4,
    // Faster than the 0.35 first planned: the tower is climbed in under
    // thirty seconds, and the water has to be felt on the way up.
    risePerSecond: 0.5,
    delay: inRoom ? 5.0 : 6.0,
  );
}


/// [GameScreen], started again from nothing whenever it asks: a new key is a
/// new state, so the level, the runner, the coins and the clock are all new.
```

#### Шаг 7. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `LevelElements? _elements;` и вставьте после неё строки «+»:

```diff
   CrowdAvatars? _avatars;
   LevelElements? _elements;
+  FloodRule? _flood;
+  final FloodWatch _watch = FloodWatch();
+  double _water = 0.0;
+  double _orbit = 0.0;
+  bool _drowned = false;
+  final ValueNotifier<String?> _drownedSays = ValueNotifier<String?>(null);
   Size _view = Size.zero;
   List<({String name, Offset at})> _labels = const <({String name, Offset at})>[];
```

Новый вариант:

```dart
  CrowdAvatars? _avatars;
  LevelElements? _elements;
  FloodRule? _flood;
  final FloodWatch _watch = FloodWatch();
  double _water = 0.0;
  double _orbit = 0.0;
  bool _drowned = false;
  final ValueNotifier<String?> _drownedSays = ValueNotifier<String?>(null);
  Size _view = Size.zero;
  List<({String name, Offset at})> _labels = const <({String name, Offset at})>[];
```

#### Шаг 8. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `}).ignore();` и вставьте после неё строки «+»:

```diff
         }
       }).ignore();
+      _flood = floodRuleOf(level.level, inRoom: widget.startsAt != null);
       engine.scene = level.loaded.scene;
       // In a room the run waits for the host's start; a latecomer watches.
```

Новый вариант:

```dart
        }
      }).ignore();
      _flood = floodRuleOf(level.level, inRoom: widget.startsAt != null);
      engine.scene = level.loaded.scene;
      // In a room the run waits for the host's start; a latecomer watches.
```

#### Шаг 9. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `..addSystem('flood.scene', LoopPhase.render, _frameScene)` и вставьте перед ней строки «+»:

```diff
           ),
         )
+        ..addSystem('flood.flood', LoopPhase.animate, _frameFlood)
         ..addSystem('flood.scene', LoopPhase.render, _frameScene)
         ..addSystem('flood.hud', LoopPhase.ui, _frameHud)
```

Новый вариант:

```dart
          ),
        )
        ..addSystem('flood.flood', LoopPhase.animate, _frameFlood)
        ..addSystem('flood.scene', LoopPhase.render, _frameScene)
        ..addSystem('flood.hud', LoopPhase.ui, _frameHud)
```

#### Шаг 10. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `if (level == null || camera == null || node == null) return;` и вставьте после неё строки «+»:

```diff
     final node = _runnerNode;
     if (level == null || camera == null || node == null) return;
+    if (_drowned) {
+      // Out: the camera circles the tower above the water.
+      _orbit += frame.dt * 0.3;
+      _eye
+        ..setPosition(
+          math.sin(_orbit) * 4.0,
+          _water + 7.0,
+          math.cos(_orbit) * 4.0,
+        )
+        ..lookAt(Vector3(0.0, _water + 2.0, 0.0));
+      return;
+    }
     final runner = level.run.runner;
 
```

Новый вариант:

```dart
    final node = _runnerNode;
    if (level == null || camera == null || node == null) return;
    if (_drowned) {
      // Out: the camera circles the tower above the water.
      _orbit += frame.dt * 0.3;
      _eye
        ..setPosition(
          math.sin(_orbit) * 4.0,
          _water + 7.0,
          math.cos(_orbit) * 4.0,
        )
        ..lookAt(Vector3(0.0, _water + 2.0, 0.0));
      return;
    }
    final runner = level.run.runner;

```

#### Шаг 11. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `void _frameScene(LoopContext frame) {` и вставьте перед ней строки «+»:

```diff
   }
 
+  /// The flood, once a frame: the water where the rule says for this moment
+  /// of the round, the fires under it out, and the runner out after a second
+  /// and a half with the head under.
+  void _frameFlood(LoopContext frame) {
+    final rule = _flood;
+    final level = _level;
+    if (rule == null || level == null) return;
+    final startsAt = widget.startsAt;
+    final seconds = startsAt == null
+        ? level.run.sim.elapsedSeconds
+        : (DateTime.now().millisecondsSinceEpoch - startsAt) / 1000.0;
+    _water = rule.levelAt(seconds);
+    final elements = _elements;
+    if (elements != null) {
+      elements.setLevel(_water);
+      for (final (i, fire) in elements.fires.indexed) {
+        if (elements.burning(i) && _water > fire.y) elements.putOut(i);
+      }
+    }
+    final run = level.run;
+    if (_drowned || widget.watching || run.sim.state == RunState.finished) {
+      return;
+    }
+    if (startsAt != null && !_started) return;
+    final body = run.runner.body;
+    final y = body.position.y;
+    final half = body.halfExtents.y;
+    if (!_watch.watch(feet: y - half, head: y + half, water: _water, dt: frame.dt)) {
+      return;
+    }
+    _drowned = true;
+    _platformer.simulation = null;
+    final height = _watch.highest.toStringAsFixed(1);
+    _drownedSays.value = 'Вы утонули на высоте $height м';
+    widget.crowd?.report(
+      Res(
+        round: widget.crowd?.start?.round ?? 0,
+        height: _watch.highest,
+        coins: run.runner.purse['coin'],
+        out: true,
+        name: widget.player.name,
+      ),
+    );
+  }
+
   void _frameScene(LoopContext frame) {
     _elapsed += frame.dt;
```

Новый вариант:

```dart
  }

  /// The flood, once a frame: the water where the rule says for this moment
  /// of the round, the fires under it out, and the runner out after a second
  /// and a half with the head under.
  void _frameFlood(LoopContext frame) {
    final rule = _flood;
    final level = _level;
    if (rule == null || level == null) return;
    final startsAt = widget.startsAt;
    final seconds = startsAt == null
        ? level.run.sim.elapsedSeconds
        : (DateTime.now().millisecondsSinceEpoch - startsAt) / 1000.0;
    _water = rule.levelAt(seconds);
    final elements = _elements;
    if (elements != null) {
      elements.setLevel(_water);
      for (final (i, fire) in elements.fires.indexed) {
        if (elements.burning(i) && _water > fire.y) elements.putOut(i);
      }
    }
    final run = level.run;
    if (_drowned || widget.watching || run.sim.state == RunState.finished) {
      return;
    }
    if (startsAt != null && !_started) return;
    final body = run.runner.body;
    final y = body.position.y;
    final half = body.halfExtents.y;
    if (!_watch.watch(feet: y - half, head: y + half, water: _water, dt: frame.dt)) {
      return;
    }
    _drowned = true;
    _platformer.simulation = null;
    final height = _watch.highest.toStringAsFixed(1);
    _drownedSays.value = 'Вы утонули на высоте $height м';
    widget.crowd?.report(
      Res(
        round: widget.crowd?.start?.round ?? 0,
        height: _watch.highest,
        coins: run.runner.purse['coin'],
        out: true,
        name: widget.player.name,
      ),
    );
  }

  void _frameScene(LoopContext frame) {
    _elapsed += frame.dt;
```

#### Шаг 12. замена в `lib/game.dart`

В `lib/game.dart` найдите строку `final time = seconds.toStringAsFixed(1);` и ниже замените строки «-» строками «+»:

```diff
     final seconds = run.sim.elapsedSeconds;
     final time = seconds.toStringAsFixed(1);
-    _hud.value = 'монеты $coins из ${_level?.coins ?? 0} · $time с';
+    _hud.value = _flood == null
+        ? 'монеты $coins из ${_level?.coins ?? 0} · $time с'
+        // From the feet, as the card at the end counts it.
+        : 'высота ${(run.runner.position.y - run.runner.body.halfExtents.y).toStringAsFixed(1)} м · '
+              'вода ${_water.toStringAsFixed(1)} м · $time с';
     if (run.sim.state == RunState.finished && _finish.value == null) {
       _finish.value = (seconds: seconds, coins: coins);
```

Новый вариант:

```dart
    final seconds = run.sim.elapsedSeconds;
    final time = seconds.toStringAsFixed(1);
    _hud.value = _flood == null
        ? 'монеты $coins из ${_level?.coins ?? 0} · $time с'
        // From the feet, as the card at the end counts it.
        : 'высота ${(run.runner.position.y - run.runner.body.halfExtents.y).toStringAsFixed(1)} м · '
              'вода ${_water.toStringAsFixed(1)} м · $time с';
    if (run.sim.state == RunState.finished && _finish.value == null) {
      _finish.value = (seconds: seconds, coins: coins);
```

#### Шаг 13. замена в `lib/game.dart`

В `lib/game.dart` найдите строку `run.runner.yaw,` и ниже замените строки «-» строками «+»:

```diff
       run.runner.position,
       run.runner.yaw,
-      finished ? RunStand.finished : RunStand.running,
+      _drowned
+          ? RunStand.out
+          : finished
+          ? RunStand.finished
+          : RunStand.running,
     );
     if (finished && !_reported && !widget.watching) {
```

Новый вариант:

```dart
      run.runner.position,
      run.runner.yaw,
      _drowned
          ? RunStand.out
          : finished
          ? RunStand.finished
          : RunStand.running,
    );
    if (finished && !_reported && !widget.watching) {
```

#### Шаг 14. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `_labelsMoved.dispose();` и вставьте после неё строки «+»:

```diff
     _finish.dispose();
     _labelsMoved.dispose();
+    _drownedSays.dispose();
     super.dispose();
   }
```

Новый вариант:

```dart
    _finish.dispose();
    _labelsMoved.dispose();
    _drownedSays.dispose();
    super.dispose();
  }
```

#### Шаг 15. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `if (upright) const RotateHint(),` и вставьте перед ней строки «+»:

```diff
                 },
           ),
+          ValueListenableBuilder<String?>(
+            valueListenable: _drownedSays,
+            builder: (_, String? says, _) => switch (says) {
+              null => const SizedBox.shrink(),
+              final String says => FinishCard(
+                title: says,
+                seconds: _level?.run.sim.elapsedSeconds ?? 0.0,
+                coins: _level?.run.runner.purse['coin'] ?? 0,
+                coinsInLevel: _level?.coins ?? 0,
+                again: () => widget.onRestart?.call(),
+                place: _place(),
+              ),
+            },
+          ),
           if (upright) const RotateHint(),
         ],
```

Новый вариант:

```dart
                },
          ),
          ValueListenableBuilder<String?>(
            valueListenable: _drownedSays,
            builder: (_, String? says, _) => switch (says) {
              null => const SizedBox.shrink(),
              final String says => FinishCard(
                title: says,
                seconds: _level?.run.sim.elapsedSeconds ?? 0.0,
                coins: _level?.run.runner.purse['coin'] ?? 0,
                coinsInLevel: _level?.coins ?? 0,
                again: () => widget.onRestart?.call(),
                place: _place(),
              ),
            },
          ),
          if (upright) const RotateHint(),
        ],
```

#### Шаг 16. замена в `lib/game.dart`

В `lib/game.dart` найдите строку `` и рядом замените строки «-» строками «+»:

```diff
     );
   }
-}
+}
```

Новый вариант:

```dart
    );
  }
}
```

### Готовые тесты

#### Шаг 17. готовый код `test/flood_test.dart`

Создайте файл `test/flood_test.dart` и вставьте в него готовый код:

<details><summary>test/flood_test.dart · готовый код, 80 строк — тест правила воды</summary>

```dart
/// The flood's rule, with no device and no engine: the water before the
/// start, while it climbs and at the top; drowning after a second and a half
/// under and not after one; and the order of a round's results.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:flood/flood.dart';

void main() {
  const rule = FloodRule(base: 0.2, top: 39.2, risePerSecond: 0.35, delay: 5.0);
  const dt = 1.0 / 60.0;

  group('the water', () {
    test('stands at the base until the delay is over', () {
      expect(rule.levelAt(-3.0), 0.2);
      expect(rule.levelAt(0.0), 0.2);
      expect(rule.levelAt(5.0), 0.2);
    });

    test('climbs at its rate once it starts', () {
      expect(rule.levelAt(15.0), closeTo(0.2 + 3.5, 1e-9));
      expect(rule.levelAt(25.0) - rule.levelAt(15.0), closeTo(3.5, 1e-9));
    });

    test('and stops at the top mark', () {
      expect(rule.levelAt(1000.0), 39.2);
      expect(rule.isFullAt(1000.0), isTrue);
      expect(rule.isFullAt(60.0), isFalse);
    });

    test('says when it reaches a height: when a fire there goes out', () {
      expect(rule.levelAt(rule.reaches(8.4)), closeTo(8.4, 1e-9));
    });
  });

  group('drowning', () {
    test('a second under and up again is not the end', () {
      final watch = FloodWatch();
      for (var i = 0; i < 60; i++) {
        expect(watch.watch(feet: 0, head: 1.8, water: 2.0, dt: dt), isFalse);
      }
      watch.watch(feet: 1.0, head: 2.8, water: 2.0, dt: dt);
      expect(watch.under, 0.0);
      expect(watch.drowned, isFalse);
    });

    test('a second and a half under is', () {
      final watch = FloodWatch();
      var steps = 0;
      while (!watch.watch(feet: 0, head: 1.8, water: 2.0, dt: dt)) {
        steps++;
        expect(steps, lessThan(200), reason: 'it never drowned');
      }
      expect(steps * dt, closeTo(1.5, 2 * dt));
      expect(watch.drowned, isTrue);
      expect(
        watch.watch(feet: 0, head: 1.8, water: 2.0, dt: dt),
        isFalse,
        reason: 'once',
      );
    });

    test('the height counted is the highest the feet got', () {
      final watch = FloodWatch()
        ..watch(feet: 12.0, head: 13.8, water: 0.0, dt: dt)
        ..watch(feet: 3.0, head: 4.8, water: 0.0, dt: dt);
      expect(watch.highest, 12.0);
    });
  });

  test('finishers first and fastest first, then the rest by height', () {
    final results = <FloodResult>[
      const FloodResult(name: 'a', height: 10.0),
      const FloodResult(name: 'b', height: 39.0, seconds: 80.0),
      const FloodResult(name: 'c', height: 20.0),
      const FloodResult(name: 'd', height: 39.0, seconds: 70.0),
    ]..sort(FloodResult.compare);
    expect(results.map((FloodResult it) => it.name), <String>['d', 'b', 'c', 'a']);
  });
}
```

</details>

#### Шаг 18. вставка в `test/flood_level_test.dart`

В `test/flood_level_test.dart` найдите строку `import 'package:flutter_test/flutter_test.dart';` и вставьте после неё строки «+»:

```diff
 import 'package:flutter_test/flutter_test.dart';
+import 'package:flood/game.dart' show floodRuleOf;
 import 'package:flood/kinds.dart';
```

Новый вариант:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:flood/game.dart' show floodRuleOf;
import 'package:flood/kinds.dart';
```

#### Шаг 19. вставка в `test/flood_level_test.dart`

В `test/flood_level_test.dart` найдите строку `});` и вставьте после неё строки «+»:

```diff
     expect(of(PlatformerEntities.collectible).length, greaterThanOrEqualTo(8));
   });
+
+  test('the water stops under the exit', () {
+    final rule = floodRuleOf(level, inRoom: false);
+    final exit = of(EntityTypes.exit).single;
+    expect(rule.top, lessThan(exit.position.y));
+    expect(rule.top, greaterThan(30.0));
+  });
 }
```

Новый вариант:

```dart
    expect(of(PlatformerEntities.collectible).length, greaterThanOrEqualTo(8));
  });

  test('the water stops under the exit', () {
    final rule = floodRuleOf(level, inRoom: false);
    final exit = of(EntityTypes.exit).single;
    expect(rule.top, lessThan(exit.position.y));
    expect(rule.top, greaterThan(30.0));
  });
}
```

Запуск:

```sh
mise exec flutter@3.50.2 -- flutter test test/flood_test.dart test/flood_level_test.dart
mise exec flutter@3.50.2 -- flutter run -d macos
```

Проверить глазами: постоять у старта: через 6 с вода поднимается, затопленный костёр гаснет, после 1,5 с под водой — «Вы утонули на высоте N м».
