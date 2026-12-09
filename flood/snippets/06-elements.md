<a id="step-06"></a>

## 06 · вода, огонь, свет

Что появится: вода в шахте башни с плавающими ящиками (прозрачная бирюзовая вода, небо в ней по Френелю, рябь), три костра на площадках, брызги; каустика на дне.

Ветка `flood/step-06-elements` — это `flood/step-05-crowd` плюс правки ниже. Догнать готовое: `tool/goto.sh 06`.

Код вехи: <https://github.com/pleiondev/flutter3d-voronezh-meetup/tree/flood/step-06-elements/flood>

Сравнить с прошлой вехой: <https://github.com/pleiondev/flutter3d-voronezh-meetup/compare/flood/step-05-crowd...flood/step-06-elements>

![06 · вода, огонь, свет](docs/steps/06-elements.png)

Вода и огонь — физическое ядро движка (в браузере тот же код через wasm). В шахте башни стоит вода с плавающими ящиками, на площадках горят три костра, лягушка поднимает брызги. Затем свет для воды: каустика — светлые линии ряби на дне, вода отражает небо по Френелю (своей оптикой: бирюзовая, у края прозрачная). На телефоне и там, где браузер рисует через WebGL2, вода и огонь рисуются облегчённо (на телефоне ядро стоит кадров, под WebGL2 его брызги — белые облака на пол-экрана), на ноутбуке с WebGPU — физическим ядром; вручную: `?elements=full` или `?elements=lite` в адресе. Пока вода стоит на месте: подниматься она начнёт на шаге 07.

Ассеты: одна команда. Готовый код: 2 файла (вставить). Вживую: 12 вставок, 51 строка.

### Пакеты стихий

#### Шаг 1. вставка в `pubspec.yaml`

В `pubspec.yaml` найдите строку `flutter3d_net: ^1.0.0-rc.4` и вставьте после неё строки «+»:

```diff
   flutter3d_net: ^1.0.0-rc.4
 
+  # Water, fire and splashes on the physics core, in a browser too.
+  flutter3d_effects: ^1.0.0-rc.4
+  flutter3d_elements: ^1.0.0-rc.4
+  flutter3d_physics_native: ^1.0.0-rc.4
+
   # The name taken on meetup.pleion.dev/join/, asked of the relay's host.
   http: ^1.6.0
```

Новый вариант:

```yaml
  flutter3d_net: ^1.0.0-rc.4

  # Water, fire and splashes on the physics core, in a browser too.
  flutter3d_effects: ^1.0.0-rc.4
  flutter3d_elements: ^1.0.0-rc.4
  flutter3d_physics_native: ^1.0.0-rc.4

  # The name taken on meetup.pleion.dev/join/, asked of the relay's host.
  http: ^1.6.0
```

#### Шаг 2. Команда: пакеты стихий

Выполните в корне проекта:

```sh
flutter pub get
```

### Готовый код: стихии

#### Шаг 3. готовый код `lib/kinds.dart`

Создайте файл `lib/kinds.dart` и вставьте в него готовый код:

<details><summary>lib/kinds.dart · готовый код, 36 строк — слова стихий в реестре уровня</summary>

```dart
/// What this game's levels may contain: the platformer's kinds, and the
/// words the elements read — pond, campfire, floater — which the genre
/// takes without meaning anything by them.
library;

import 'package:flutter3d_game_platformer/flutter3d_game_platformer.dart';
import 'package:flutter3d_sim/flutter3d_sim.dart';

/// The entity types the elements read from a level.
abstract final class ElementEntities {
  /// Water in a pit: at the middle of its floor, size across, level the
  /// height of its surface.
  static const String pond = 'pond';

  /// A fire on the ground.
  static const String campfire = 'campfire';

  /// A wooden crate the water lifts.
  static const String floater = 'floater';
}

/// A kind that spawns nothing: the level may name it, and the game reads it.
final class _Read extends EntityKind {
  const _Read(super.type);
}

/// The platformer's registry with the element words added.
EntityRegistry gameRegistry() {
  final base = platformerRegistry();
  return EntityRegistry(<EntityKind>[
    for (final type in base.types) base[type]!,
    const _Read(ElementEntities.pond),
    const _Read(ElementEntities.campfire),
    const _Read(ElementEntities.floater),
  ]);
}
```

</details>

#### Шаг 4. готовый код `lib/elements.dart`

Создайте файл `lib/elements.dart` и вставьте в него готовый код:

<details><summary>lib/elements.dart · готовый код, 520 строк — вода, огонь и брызги на физическом ядре</summary>

```dart
/// Water, fire and splashes in the level, on the engine's physics core: a
/// pond in the course's pit, campfires, crates that float, and the runner
/// followed into the core's world so that falling into water splashes.
///
/// The elements draw and say; the run's rules stay the genre's. They open
/// after the level is up, so the level is playable at once and the water and
/// fire arrive when the core has loaded (in a browser it is fetched as
/// WebAssembly). When the core cannot open, or the build asks for
/// --dart-define=elements=lite, a lighter stand-in draws water as a plane and
/// fire as particles, and says why in the console.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter3d_effects/flutter3d_effects.dart';
import 'package:flutter3d_elements/flutter3d_elements.dart';
import 'package:flutter3d_game/flutter3d_game.dart';
import 'package:flutter3d_game_platformer/flutter3d_game_platformer.dart' show Runner;
import 'package:flutter3d_physics_native/flutter3d_physics_native.dart';

import 'kinds.dart';

/// How water and fire are drawn: `?elements=full` or `?elements=lite` in
/// the address, else `--dart-define=elements=…`, else the light way on a
/// phone or in a browser drawing with [webgl] (WebGL2), and the physics core
/// everywhere else: on a phone the core costs frames, under WebGL2 its spray
/// is drawn as white clouds the size of the screen, on a laptop with WebGPU
/// neither.
String elementsModeFor({required bool phone, bool webgl = false}) {
  const built = String.fromEnvironment('elements');
  return Uri.base.queryParameters['elements'] ??
      (built.isNotEmpty ? built : (phone || webgl ? 'lite' : 'full'));
}

/// A pond as a level says it.
typedef Pond = ({Vector3 at, Vector3 size, double level});

/// A crate as a level says it.
typedef Floater = ({Vector3 at, Vector3 size});

Vector3 _at(EntityDef entity) =>
    entity.position.toVector3Relative(WorldPosition.origin);

/// The ponds [level] declares.
List<Pond> pondsOf(Level level) => <Pond>[
  for (final e in level.entities)
    if (e.type == ElementEntities.pond)
      (
        at: _at(e),
        size: e.vector('size') ?? Vector3(4.0, 1.0, 4.0),
        level: e.number('level') ?? _at(e).y + 1.0,
      ),
];

/// Where [level]'s campfires stand.
List<Vector3> campfiresOf(Level level) => <Vector3>[
  for (final e in level.entities)
    if (e.type == ElementEntities.campfire) _at(e),
];

/// The crates [level] puts in.
List<Floater> floatersOf(Level level) => <Floater>[
  for (final e in level.entities)
    if (e.type == ElementEntities.floater)
      (at: _at(e), size: e.vector('size') ?? Vector3.all(0.8)),
];

/// The stand-in's particles: flame, smoke, splash.
abstract final class ElementBursts {
  /// A campfire's flame, emitted all the time.
  static final ParticleEffect flame = ParticleEffect(
    count: 1,
    lifetime: const Range(0.3, 0.6),
    size: const Range(0.18, 0.34),
    color: LinearColor(2.2, 1.1, 0.35, 1.0),
    emitter: const ConeEmitter(halfAngle: 0.25, speed: Range(0.6, 1.4)),
    affectors: <ParticleAffector>[
      const ParticleGravity(acceleration: 2.0),
      const ParticleTurbulence(strength: 0.6, scale: 2.5),
      const ParticleSizeOverLife(from: 1.0, to: 0.3),
      const ParticleFade(),
    ],
  );

  /// Smoke over a fire, and what is left when one goes out.
  static final ParticleEffect smoke = ParticleEffect(
    count: 1,
    lifetime: const Range(1.2, 2.2),
    size: const Range(0.3, 0.6),
    color: LinearColor(0.12, 0.12, 0.12, 0.5),
    emitter: const ConeEmitter(halfAngle: 0.3, speed: Range(0.5, 1.0)),
    affectors: <ParticleAffector>[
      const ParticleGravity(acceleration: 0.8),
      const ParticleTurbulence(strength: 0.4, scale: 2.0),
      const ParticleSizeOverLife(from: 0.8, to: 2.2),
      const ParticleFade(),
    ],
  );

  /// Water thrown up where something fell in.
  static final ParticleEffect splash = ParticleEffect(
    count: 36,
    lifetime: const Range(0.4, 0.8),
    size: const Range(0.06, 0.14),
    color: LinearColor(0.7, 0.85, 1.0, 0.8),
    emitter: const ConeEmitter(halfAngle: 0.6, speed: Range(2.5, 5.5)),
    affectors: <ParticleAffector>[
      const ParticleGravity(acceleration: -12.0),
      const ParticleFade(startsAt: 0.5),
    ],
  );
}

/// The level's water and fire, whichever way they are drawn.
abstract base class LevelElements {
  /// For the two ways below.
  LevelElements();

  /// Opens the elements for [level] in [engine]'s scene: the core's, or the
  /// stand-in when lite is asked for or the core will not open. The run's
  /// [runner] is followed; [particles] is the game's pool.
  static Future<LevelElements> open(
    Flutter3dEngine engine,
    Level level,
    Scene scene, {
    required Runner runner,
    required ParticleSystem particles,
    required bool phone,
  }) async {
    final webgl = engine.device.backendName == 'WebGL2';
    if (elementsModeFor(phone: phone, webgl: webgl) != 'lite') {
      try {
        return await CoreElements.open(
          engine,
          level,
          scene,
          runner: runner,
          phone: phone,
        );
      } on Object catch (error) {
        debugPrint('elements: the physics core did not open ($error); '
            'drawing water and fire the light way');
      }
    }
    return LiteElements(level, scene, engine.device, runner, particles);
  }

  /// Where each fire is, in the order the level gives them.
  List<Vector3> get fires;

  /// Whether fire [index] still burns.
  bool burning(int index);

  /// Puts fire [index] out for the rest of the run: the flame and the light
  /// go, smoke stays a while.
  void putOut(int index);

  /// Sets every pond's surface to [height]: the flood's water.
  void setLevel(double height);

  /// [dt] seconds on, seen through [eye] into a view of [aspect].
  void update(double dt, CameraNode eye, double aspect);

  /// Lets everything go.
  void dispose();
}

/// The elements on the physics core.
final class CoreElements extends LevelElements {
  CoreElements._(
    this.elements,
    this._ponds,
    this._fires,
    this.fires,
    this._runner,
  );

  /// Opens the core and fills it from [level]; throws if it cannot.
  static Future<CoreElements> open(
    Flutter3dEngine engine,
    Level level,
    Scene scene, {
    required Runner runner,
    required bool phone,
  }) async {
    // In a browser this fetches the core; without it NativeWorld() throws
    // "the physics core is not loaded".
    await preparePhysics();
    final elements = await Elements.open(
      device: engine.device,
      renderer: engine.renderer,
      scene: scene,
      load: rootBundle.load,
      quality: ElementsQuality.of(phone: phone),
    );
    for (final light in level.lights) {
      if (light.type != LightType.directional) continue;
      final k = light.intensity / LevelLight.absentIntensity;
      elements.sun(
        along: light.direction,
        color: LinearColor(light.color.r * k, light.color.g * k, light.color.b * k),
        illuminance: LightNode.legacyUnit,
      );
      break;
    }
    // The sky the water mirrors, the colours of scenery.dart's, and a breeze
    // that ripples it: the glints come from the sun on the ripples.
    elements
      ..sky(
        zenith: const LinearColor(0.12, 0.30, 0.70),
        horizon: const LinearColor(0.62, 0.74, 0.90),
        luminance: 6000.0,
      )
      ..wind = Vector3(3.6, 0.0, 1.8);

    // The level's floors and walls, for the crates to land on. The runner
    // collides with the level's own collision, not with these.
    final vertices = <Vector3>[];
    final indices = <int>[];
    for (final brush in level.brushes) {
      if (!brush.solid) continue;
      final c = brush.center.toVector3Relative(WorldPosition.origin);
      final h = brush.size * 0.5;
      final base = vertices.length;
      for (var i = 0; i < 8; i++) {
        vertices.add(
          Vector3(
            c.x + (i & 1 == 0 ? -h.x : h.x),
            c.y + (i & 2 == 0 ? -h.y : h.y),
            c.z + (i & 4 == 0 ? -h.z : h.z),
          ),
        );
      }
      for (final face in _boxFaces) {
        indices.add(base + face);
      }
    }
    if (indices.isNotEmpty) {
      elements.addGround(vertices, indices, material: NativeMaterial.stone());
    }

    final meshes = SharedMeshes(engine.device);
    final ponds = <(WaterBody, Pond)>[
      for (final pond in pondsOf(level)) (_pond(elements, pond), pond),
    ];

    final wood = RenderMaterial(
      name: 'logs',
      baseColor: LinearColor.fromSrgb(0.36, 0.22, 0.12),
      roughness: 0.9,
    );
    final fires = <TrackedBody>[];
    final at = campfiresOf(level);
    for (final place in at) {
      final logs = MeshNode(meshes.box(Vector3(0.9, 0.3, 0.9)), wood, name: 'campfire');
      scene.add(logs);
      final body = elements.addBody(
        Solid.box(
          Vector3(0.45, 0.15, 0.45),
          material: NativeMaterial.pine(),
          density: 500.0,
        ),
        at: place + Vector3(0.0, 0.15, 0.0),
        type: NativeBodyType.fixed,
        look: logs,
      );
      elements.fires.setBurner(body, NativeBurner.campfire());
      fires.add(body);
    }

    final crate = RenderMaterial(
      name: 'crate',
      baseColor: LinearColor.fromSrgb(0.62, 0.45, 0.25),
      roughness: 0.8,
    );
    for (final floater in floatersOf(level)) {
      final node = MeshNode(meshes.box(floater.size), crate, name: 'crate');
      scene.add(node);
      elements.addBody(
        Solid.box(
          floater.size * 0.5,
          material: NativeMaterial.wood(),
          density: 450.0,
        ),
        at: floater.at,
        look: node,
      );
    }

    // The runner as the core sees it: a box carried to where the genre put
    // it, so that it pushes crates and splashes into water.
    final follower = elements.follow(
      () => RigidPose(
        position: runner.body.position.clone(),
        orientation: Quaternion.identity(),
      ),
      shape: NativeShape.box(runner.body.halfExtents),
    );
    return CoreElements._(elements, ponds, fires, at, follower);
  }

  /// Clear water with a little in it, as the sea is in ember_keeper: blue
  /// where it is deep, turquoise in the shallows, the floor seen at the edge.
  static final Liquid pondWater = Liquid(
    properties: Liquid.water().properties,
    optics: LiquidOptics(
      absorb: Vector3(0.45, 0.11, 0.06),
      backscatter: Vector3(0.0012, 0.0045, 0.0062),
    ),
    heat: Liquid.water().heat,
    atAirTemperature: true,
  );

  static WaterBody _pond(Elements elements, Pond pond) {
    const cell = 0.25;
    final origin = Vector3(
      pond.at.x - pond.size.x / 2,
      pond.at.y,
      pond.at.z - pond.size.z / 2,
    );
    final water = elements.addWater(
      ground: ElementHeightfield.flat(
        origin: origin,
        cell: cell,
        nx: (pond.size.x / cell).round(),
        nz: (pond.size.z / cell).round(),
      ),
      liquid: pondWater,
      bed: const Bed(roughness: Bed.concrete),
    );
    water.fill(
      from: origin,
      to: origin + Vector3(pond.size.x, 0.0, pond.size.z),
      level: pond.level,
    );
    return water;
  }

  static const List<int> _boxFaces = <int>[
    0, 2, 1, 1, 2, 3, // -z
    4, 5, 6, 5, 7, 6, // +z
    0, 1, 4, 1, 5, 4, // -y
    2, 6, 3, 3, 6, 7, // +y
    0, 4, 2, 2, 4, 6, // -x
    1, 3, 5, 3, 7, 5, // +x
  ];

  /// The core's elements.
  final Elements elements;

  final List<(WaterBody, Pond)> _ponds;
  final List<TrackedBody> _fires;
  final Set<int> _out = <int>{};

  /// The runner in the core, until a flood takes it out: see [setLevel].
  Follower? _runner;

  @override
  final List<Vector3> fires;

  @override
  bool burning(int index) => !_out.contains(index);

  @override
  void putOut(int index) {
    if (!_out.add(index)) return;
    final body = _fires[index];
    elements.fires.setBurner(body, null);
    elements.fires.douse(body, 50.0);
  }

  @override
  void setLevel(double height) {
    // Water held at a height by the rule does not flow round a body standing
    // in it: the runner's box emptied its own columns, and a staircase of dry
    // quarter-metre cells opened round wherever it stood. Under the flood the
    // runner leaves the core; the flood's own watch says who is under water.
    if (_runner case final runner?) {
      elements.remove(runner);
      _runner = null;
    }
    for (final (water, pond) in _ponds) {
      final origin = water.ground.origin;
      water.fill(
        from: origin,
        to: origin + Vector3(pond.size.x, 0.0, pond.size.z),
        level: height,
      );
    }
  }

  @override
  void update(double dt, CameraNode eye, double aspect) => elements.update(
    dt,
    eye: eye.readScenePosition(),
    camera: eye,
    aspect: aspect,
  );

  @override
  void dispose() => elements.dispose();
}

/// The stand-in with no core: a plane for water, particles and a light for
/// fire, a burst where the runner falls in.
final class LiteElements extends LevelElements {
  /// The stand-in for [level], in [scene].
  LiteElements(
    Level level,
    this._scene,
    GraphicsDevice device,
    this._runner,
    this._particles,
  ) : _ponds = pondsOf(level),
      fires = campfiresOf(level) {
    final meshes = SharedMeshes(device);
    final water = RenderMaterial(
      name: 'water',
      baseColor: LinearColor.fromSrgb(0.18, 0.42, 0.62, 0.72),
      roughness: 0.08,
      alphaMode: MaterialAlphaMode.blend,
      depthWrite: false,
    );
    for (final pond in _ponds) {
      final node = MeshNode(
        meshes.box(Vector3(pond.size.x, 0.04, pond.size.z)),
        water,
        name: 'pond',
      )..setPosition(pond.at.x, pond.level, pond.at.z);
      _scene.add(node);
      _planes.add(node);
    }
    for (final place in fires) {
      final light = LightNode(
        type: LightType.point,
        color: LinearColor(1.0, 0.62, 0.3),
        intensity: 30000.0,
        range: 8.0,
        castsShadow: false,
        name: 'campfire light',
      )..setPosition(place.x, place.y + 0.8, place.z);
      _scene.add(light);
      _lights.add(light);
    }
  }

  final Scene _scene;
  final Runner _runner;
  final ParticleSystem _particles;
  final List<Pond> _ponds;
  final List<MeshNode> _planes = <MeshNode>[];
  final List<LightNode> _lights = <LightNode>[];
  final Set<int> _out = <int>{};
  double _clock = 0.0;
  double _wasY = double.infinity;

  @override
  final List<Vector3> fires;

  @override
  bool burning(int index) => !_out.contains(index);

  @override
  void putOut(int index) {
    if (!_out.add(index)) return;
    _lights[index].removeFromParent();
    _particles.emitTimed(
      ('smoke out', index),
      ElementBursts.smoke,
      fires[index] + Vector3(0.0, 0.4, 0.0),
      perSecond: 20.0,
      seconds: 2.0,
    );
  }

  @override
  void setLevel(double height) {
    for (final plane in _planes) {
      final at = plane.readPosition();
      plane.setPosition(at.x, height, at.z);
    }
  }

  @override
  void update(double dt, CameraNode eye, double aspect) {
    _clock += dt;
    for (final (i, place) in fires.indexed) {
      if (_out.contains(i)) continue;
      final up = place + Vector3(0.0, 0.25, 0.0);
      _particles
        ..emitTimed(('flame', i), ElementBursts.flame, up, perSecond: 45.0, seconds: 0.25)
        ..emitTimed(('smoke', i), ElementBursts.smoke, up + Vector3(0.0, 0.6, 0.0), perSecond: 6.0, seconds: 0.25);
      final flicker = 0.85 + 0.15 * (((_clock * 13.0 + i) % 1.0) - 0.5).abs() * 2.0;
      _lights[i].intensity = 30000.0 * flicker;
    }
    final feet = _runner.position.y - 0.9;
    final at = _runner.position;
    for (final (i, pond) in _ponds.indexed) {
      final surface = _planes[i].readPosition().y;
      final inside =
          (at.x - pond.at.x).abs() < pond.size.x / 2 &&
          (at.z - pond.at.z).abs() < pond.size.z / 2;
      if (inside && _wasY > surface && feet <= surface) {
        _particles.burst(
          ElementBursts.splash,
          Vector3(at.x, surface, at.z),
          direction: Vector3(0.0, 1.0, 0.0),
        );
      }
    }
    _wasY = feet;
  }

  @override
  void dispose() {
    for (final node in <SceneNode>[..._planes, ..._lights]) {
      node.removeFromParent();
    }
  }
}
```

</details>

### Ассеты: башня с водой и кострами

Та же башня, теперь с водой в шахте (0,2 м над полом), тремя кострами на площадках и тремя ящиками.

#### Шаг 5. ассеты из ветки вехи (1 файл)

Выполните в корне проекта:

```sh
git checkout flood/step-06-elements -- \
  assets/levels/flood.json
```

### Стихии в игре

Реестр со словами стихий, стихии открываются с уровнем и шагают в цикле.

#### Шаг 6. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `import 'crowd.dart';` и вставьте после неё строки «+»:

```diff
 import 'controls.dart';
 import 'crowd.dart';
+import 'elements.dart';
 import 'frog.dart';
 import 'juice.dart';
+import 'kinds.dart';
 import 'looks.dart';
 import 'props.dart';
```

Новый вариант:

```dart
import 'controls.dart';
import 'crowd.dart';
import 'elements.dart';
import 'frog.dart';
import 'juice.dart';
import 'kinds.dart';
import 'looks.dart';
import 'props.dart';
```

#### Шаг 7. замена в `lib/game.dart`

В `lib/game.dart` найдите строку `final level = await loadDressedLevel(asset);` и ниже замените строки «-» строками «+»:

```diff
   try {
     final level = await loadDressedLevel(asset);
-    final kinds = platformerRegistry();
+    final kinds = gameRegistry();
     final loaded = await LevelLoader().build(
       level,
```

Новый вариант:

```dart
  try {
    final level = await loadDressedLevel(asset);
    final kinds = gameRegistry();
    final loaded = await LevelLoader().build(
      level,
```

#### Шаг 8. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `CrowdAvatars? _avatars;` и вставьте после неё строки «+»:

```diff
 
   CrowdAvatars? _avatars;
+  LevelElements? _elements;
   Size _view = Size.zero;
   List<({String name, Offset at})> _labels = const <({String name, Offset at})>[];
```

Новый вариант:

```dart

  CrowdAvatars? _avatars;
  LevelElements? _elements;
  Size _view = Size.zero;
  List<({String name, Offset at})> _labels = const <({String name, Offset at})>[];
```

#### Шаг 9. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `_level = level;` и вставьте после неё строки «+»:

```diff
       _level = level;
 
+      LevelElements.open(
+        engine,
+        level.level,
+        level.loaded.scene,
+        runner: runner,
+        particles: _juice.particles,
+        phone: _touch,
+      ).then((LevelElements it) {
+        if (mounted) {
+          _elements = it;
+        } else {
+          it.dispose();
+        }
+      }).ignore();
       engine.scene = level.loaded.scene;
       // In a room the run waits for the host's start; a latecomer watches.
```

Новый вариант:

```dart
      _level = level;

      LevelElements.open(
        engine,
        level.level,
        level.loaded.scene,
        runner: runner,
        particles: _juice.particles,
        phone: _touch,
      ).then((LevelElements it) {
        if (mounted) {
          _elements = it;
        } else {
          it.dispose();
        }
      }).ignore();
      engine.scene = level.loaded.scene;
      // In a room the run waits for the host's start; a latecomer watches.
```

#### Шаг 10. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `(LoopContext frame) => _juice.frame(frame.dt, _follow),` и вставьте после неё строки «+»:

```diff
           (LoopContext frame) => _juice.frame(frame.dt, _follow),
         )
+        ..addSystem(
+          'flood.elements',
+          LoopPhase.animate,
+          (LoopContext frame) => _elements?.update(
+            frame.dt,
+            _eye,
+            _view.isEmpty ? 16 / 9 : _view.width / _view.height,
+          ),
+        )
         ..addSystem('flood.scene', LoopPhase.render, _frameScene)
         ..addSystem('flood.hud', LoopPhase.ui, _frameHud)
```

Новый вариант:

```dart
          (LoopContext frame) => _juice.frame(frame.dt, _follow),
        )
        ..addSystem(
          'flood.elements',
          LoopPhase.animate,
          (LoopContext frame) => _elements?.update(
            frame.dt,
            _eye,
            _view.isEmpty ? 16 / 9 : _view.width / _view.height,
          ),
        )
        ..addSystem('flood.scene', LoopPhase.render, _frameScene)
        ..addSystem('flood.hud', LoopPhase.ui, _frameHud)
```

#### Шаг 11. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `_level?.fixtures.dispose();` и вставьте после неё строки «+»:

```diff
     _keys.close().ignore();
     _level?.fixtures.dispose();
+    _elements?.dispose();
     _status.dispose();
     _hud.dispose();
```

Новый вариант:

```dart
    _keys.close().ignore();
    _level?.fixtures.dispose();
    _elements?.dispose();
    _status.dispose();
    _hud.dispose();
```

### Каустика

Что увидим: на дне шахты под водой светлые линии каустики. Экранные отражения (SSR) здесь выключены: на воде они давали блочные края, а небо вода отражает сама.

#### Шаг 12. замена в `lib/scenery.dart`

В `lib/scenery.dart` найдите строку `/// then light as a film has it: a halo and lens ghosts round…` и ниже замените строки «-» строками «+»:

```diff
 /// soft shadows, ambient occlusion in the corners and bloom on what glows;
 /// then light as a film has it: a halo and lens ghosts round the sun,
-/// contact shadows and smoothed edges.
+/// contact shadows and smoothed edges; and for the
+/// water, caustics on the pond's floor.
 library;
 
```

Новый вариант:

```dart
/// soft shadows, ambient occlusion in the corners and bloom on what glows;
/// then light as a film has it: a halo and lens ghosts round the sun,
/// contact shadows and smoothed edges; and for the
/// water, caustics on the pond's floor.
library;

```

#### Шаг 13. вставка в `lib/scenery.dart`

В `lib/scenery.dart` найдите строку `directionalLightRadius: 0.04,` и вставьте после неё строки «+»:

```diff
     resolution: 2048,
     directionalLightRadius: 0.04,
+    // Lamps are bulbs of 5 cm: their shadows sharpen where they touch.
+    pointLightRadius: 0.05,
+    // Light through water: the ripples drawn as bright lines on the floor.
+    translucentCasters: true,
+    caustics: true,
   ),
   ambientOcclusion: const AmbientOcclusionSettings(
```

Новый вариант:

```dart
    resolution: 2048,
    directionalLightRadius: 0.04,
    // Lamps are bulbs of 5 cm: their shadows sharpen where they touch.
    pointLightRadius: 0.05,
    // Light through water: the ripples drawn as bright lines on the floor.
    translucentCasters: true,
    caustics: true,
  ),
  ambientOcclusion: const AmbientOcclusionSettings(
```

#### Шаг 14. вставка в `test/flood_level_test.dart`

В `test/flood_level_test.dart` найдите строку `import 'package:flutter_test/flutter_test.dart';` и вставьте после неё строки «+»:

```diff
 import 'package:flutter3d_sim/flutter3d_sim.dart';
 import 'package:flutter_test/flutter_test.dart';
+import 'package:flood/kinds.dart';
 
 void main() {
```

Новый вариант:

```dart
import 'package:flutter3d_sim/flutter3d_sim.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flood/kinds.dart';

void main() {
```

#### Шаг 15. замена в `test/flood_level_test.dart`

В `test/flood_level_test.dart` найдите строку `final issues = LevelValidator(` и ниже замените строки «-» строками «+»:

```diff
   test('the tower loads with the genre rules and breaks none', () {
     final issues = LevelValidator(
-      registry: platformerRegistry(),
+      registry: gameRegistry(),
       rules: platformerRules(),
     ).validate(level);
```

Новый вариант:

```dart
  test('the tower loads with the genre rules and breaks none', () {
    final issues = LevelValidator(
      registry: gameRegistry(),
      rules: platformerRules(),
    ).validate(level);
```

#### Шаг 16. вставка в `test/flood_level_test.dart`

В `test/flood_level_test.dart` найдите строку `});` и вставьте после неё строки «+»:

```diff
     expect(issues.where((LevelIssue it) => it.isError), isEmpty);
   });
 
+  test('three fires at three heights, crates, and water in the shaft', () {
+    final heights = of(ElementEntities.campfire)
+        .map((EntityDef it) => it.position.y)
+        .toSet();
+    expect(heights.length, greaterThanOrEqualTo(3));
+    expect(of(ElementEntities.floater), isNotEmpty);
+    expect(of(ElementEntities.pond), hasLength(1));
+  });
+
   test('one start at the foot, the way out at the top', () {
```

Новый вариант:

```dart
    expect(issues.where((LevelIssue it) => it.isError), isEmpty);
  });

  test('three fires at three heights, crates, and water in the shaft', () {
    final heights = of(ElementEntities.campfire)
        .map((EntityDef it) => it.position.y)
        .toSet();
    expect(heights.length, greaterThanOrEqualTo(3));
    expect(of(ElementEntities.floater), isNotEmpty);
    expect(of(ElementEntities.pond), hasLength(1));
  });

  test('one start at the foot, the way out at the top', () {
```

Запуск:

```sh
mise exec flutter@3.50.2 -- flutter test test/flood_level_test.dart
mise exec flutter@3.50.2 -- flutter run -d macos
```

Проверить глазами: в логе нет «physics core is not loaded», видны вода, пламя, брызги.
