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
