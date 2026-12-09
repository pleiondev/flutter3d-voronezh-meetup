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
