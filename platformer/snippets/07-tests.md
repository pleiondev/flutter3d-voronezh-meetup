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
