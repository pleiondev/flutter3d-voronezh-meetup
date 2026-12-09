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
