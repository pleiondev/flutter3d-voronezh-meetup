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
