<a id="step-02"></a>

## 02 · остров и хранитель

Что появится: остров в море, хранитель — модель со скелетом — бежит стрелками, камера плавно едет следом.

Ветка `ember/step-02-island` — это `ember/step-01-arcade` плюс правки ниже. Догнать готовое: `tool/goto.sh 02`.

Код вехи: <https://github.com/pleiondev/flutter3d-voronezh-meetup/tree/ember/step-02-island/ember_keeper>

Сравнить с прошлой вехой: <https://github.com/pleiondev/flutter3d-voronezh-meetup/compare/ember/step-01-arcade...ember/step-02-island>

![02 · остров и хранитель](docs/steps/02-island.png)

Ассеты: одна команда. Готовый код: 5 файлов (вставить). Вживую: 15 вставок, 268 строк кода игры.

Эффекты движка — что увидим:

- небо и туман с дымкой у горизонта;
- мягкие тени солнца (`directionalLightRadius`, радианы);
- ambient occlusion (GTAO) в складках и у камней;
- вода `LiquidLook`: рябь, небо по Френелю, дорожка солнца, пена;
- каустики на дне — `SeabedLook`;
- отражения в море — `PlanarReflectorNode`;
- скелетная анимация хранителя и bloom.

### Ассеты

Модели и ленты — файлы, их не набирают.

#### Шаг 1. Команда: ассеты вехи

Выполните в корне проекта:

```sh
git checkout ember/step-02-island -- \
  assets/CREDITS.md \
  assets/models/keeper.glb \
  assets/models/pine.glb \
  assets/models/rock.glb
```

### Пакеты

Новые пакеты и ассеты в pubspec.

#### Шаг 2. вставка в `pubspec.yaml`

В `pubspec.yaml` найдите строку `flutter3d: ^1.0.0-rc.4` и вставьте после неё строки «+»:

```diff
   flutter3d: ^1.0.0-rc.4
+  # Материал воды и дна: LiquidLook и SeabedLook.
+  flutter3d_effects: ^1.0.0-rc.4
+  flutter3d_game: ^1.0.0-rc.4
 
```

Новый вариант:

```yaml
  flutter3d: ^1.0.0-rc.4
  # Материал воды и дна: LiquidLook и SeabedLook.
  flutter3d_effects: ^1.0.0-rc.4
  flutter3d_game: ^1.0.0-rc.4

```

#### Шаг 3. вставка в `pubspec.yaml`

В `pubspec.yaml` найдите строку `flutter_lints: ^6.0.0` и вставьте после неё строки «+»:

```diff
   flutter_lints: ^6.0.0
+  flame_test: ^2.3.1
+  flutter3d_cpu: ^1.0.0-rc.4
   flutter3d_build: ^1.0.0-rc.4
```

Новый вариант:

```yaml
  flutter_lints: ^6.0.0
  flame_test: ^2.3.1
  flutter3d_cpu: ^1.0.0-rc.4
  flutter3d_build: ^1.0.0-rc.4
```

#### Шаг 4. вставка в `pubspec.yaml`

В `pubspec.yaml` найдите строку `assets:` и вставьте после неё строки «+»:

```diff
   assets:
+    - assets/models/
     - flutter3d_generated/
```

Новый вариант:

```yaml
  assets:
    - assets/models/
    - flutter3d_generated/
```

#### Шаг 5. Команда: пакеты с pub.dev

Выполните в корне проекта:

```sh
flutter pub get
```

### Готовый код и код игры

В нём: остров `lib/island.dart` (рельеф, песок, трава, вода `LiquidLook`, дно `SeabedLook`), хранитель `lib/keeper.dart` и тесты.

#### Шаг 6. готовый код `lib/island.dart`

<details><summary>lib/island.dart · готовый код, 552 строки — Модель из `assets/models/[name].glb`, загруженная на [device]</summary>

Создайте файл `lib/island.dart` и вставьте в него готовый код:

```dart
import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data' show Uint32List;

import 'package:flame/components.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/painting.dart' show TextStyle;
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/widgets.dart' show Color, Paint;
import 'package:flutter3d/flutter3d.dart';
import 'package:flutter3d_effects/flutter3d_effects.dart'
    show LiquidLook, LiquidOptics, SeabedLook;

import 'game.dart';

/// Модель из `assets/models/[name].glb`, загруженная на [device].
Future<ModelAsset> loadModel(GraphicsDevice device, String name) async {
  final path = 'assets/models/$name.glb';
  final document = await decodeModelInIsolate(
    ModelLoadRequest(source: BundleAssetSource(path)),
  );
  return ModelAsset.fromDocument(document, device: device, name: path);
}

/// Камень у берега: где стоит и какой величины.
typedef Stone = ({double angle, double out, double size, double turn});

/// Остров, каким его видно: травяное плато, земляной откос, песчаный
/// берег, уходящий под воду, камни и сосны по кромке, море вокруг. Игра
/// знает о нём одно число, [EmberKeeperGame.islandRadius]; всё остальное —
/// картинка.
///
/// Вода — материал движка `LiquidLook` (`flutter3d_effects`): рябь, небо
/// в ней по Френелю, блик солнца, цвет по глубине и пена. Симуляции нет:
/// это неподвижная сетка, в вершинах которой записано то, что материал
/// читает, — глубина, течение и пена.
final class Island extends Component with HasGameReference<EmberKeeperGame> {
  /// Уровень воды, в метрах: чуть ниже травы.
  static const double sea = -0.7;

  /// Плато, по которому ходит хранитель, ровное до этого радиуса.
  static const double plateau = EmberKeeperGame.islandRadius - 0.4;

  /// Кромка берега на угле [angle]: неровная, но не ближе плато.
  static double coast(double angle) =>
      EmberKeeperGame.islandRadius +
      0.35 +
      0.3 * math.sin(3.0 * angle + 0.4) +
      0.18 * math.sin(5.0 * angle + 1.3) +
      0.1 * math.sin(11.0 * angle);

  /// Высота земли в точке сцены (x, z).
  static double height(double x, double z) {
    final r = math.sqrt(x * x + z * z);
    if (r <= plateau) return 0.0;
    final edge = coast(math.atan2(z, x));
    if (r <= edge) {
      // Земляной откос от плато до песка.
      final t = ((r - plateau) / (edge - plateau)).clamp(0.0, 1.0);
      return -0.55 * t * t * (3.0 - 2.0 * t);
    }
    if (r <= edge + 2.0) return -0.55 - 0.125 * (r - edge);
    // Дно уходит вниз, к тёмной воде.
    final t = ((r - edge - 2.0) / 8.0).clamp(0.0, 1.0);
    return -0.8 - 2.6 * t * t * (3.0 - 2.0 * t);
  }

  /// Камни по берегу, со своим зерном: случайностей партии не трогают.
  static final List<Stone> stones = () {
    final random = math.Random(7);
    return <Stone>[
      for (var i = 0; i < 14; i++)
        (
          angle: i / 14 * 2.0 * math.pi + random.nextDouble() * 0.3,
          out: 0.4 + random.nextDouble() * 2.2,
          size: 0.45 + random.nextDouble() * 0.9,
          turn: random.nextDouble() * 2.0 * math.pi,
        ),
    ];
  }();

  /// Где стоит камень [stone] на плоскости сцены (x, z).
  static Vector2 placeOf(Stone stone) {
    final r = coast(stone.angle) + stone.out;
    return Vector2(r * math.cos(stone.angle), r * math.sin(stone.angle));
  }

  late final MeshNode _water;
  late final MeshNode _seabed;
  late final MeshNode _deep;
  final List<MeshNode> _surf = <MeshNode>[];
  LiquidLook? _look;
  SeabedLook? _floor;
  bool _dressing = false;
  bool _dressed = false;
  bool _decorated = false;
  double _time = 0.0;

  /// Вода в своём материале, камни и сосны на местах: остров можно показать.
  bool get ready => _dressed && _decorated;

  @override
  void onLoad() {
    final device = game.device;
    final scene = game.scene;
    final (land, under) = _ground(device);
    _seabed = under;
    _water = _sea(device);
    _deep =
        MeshNode(
            DeviceMesh.upload(
              device,
              const DiscShape(radius: 1200.0, segments: 48).build(),
            ),
            RenderMaterial(name: 'deep', baseColor: _sandDeep),
            name: 'deep',
          )
          ..castsShadow = false
          ..setPosition(0.0, -3.4, 0.0);
    scene
      ..add(land)
      ..add(_seabed)
      ..add(_deep)
      ..add(_tufts(device))
      ..add(_water)
      // Зеркало в плоскости моря: остров, хранитель и огни отражаются в воде,
      // слабо сверху и почти целиком у горизонта (F0 воды — 0,02).
      ..add(
        PlanarReflectorNode(surfaces: <MeshNode>[_water], reflectance: 0.02)
          ..setPosition(0.0, sea, 0.0),
      );
    // Прибой: две полосы пены у кромки, набегают по очереди.
    for (var i = 0; i < 2; i++) {
      final surf = _foamRing(device);
      _surf.add(surf);
      scene.add(surf);
    }
    // Камни и сосны догружаются сами: остров уже есть, они появятся.
    unawaited(_decorate(device, scene).whenComplete(() => _decorated = true));
    game.camera.viewport.add(Curtain(this));
  }

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;
    // Материал воды ставят шейдеры рендерера: ждём, пока он появится.
    final drawing = game.renderer;
    if (drawing != null && !_dressing) {
      _dressing = true;
      unawaited(_dressWater(drawing));
    }
    for (var i = 0; i < _surf.length; i++) {
      final phase = (_time / 3.2 + i / _surf.length) % 1.0;
      _surf[i]
        ..setScale(1.0 + 0.05 * phase, 1.0, 1.0 + 0.05 * phase)
        ..tint = LinearColor(1.0, 1.0, 1.0, math.sin(math.pi * phase));
    }
    final look = _look, floor = _floor;
    if (look == null || floor == null) return;
    final eye = game.camera3d.readScenePosition();
    final sun = game.sun;
    look
      ..update(seconds: _time, eye: eye, pixel: 0.95 / game.size.y)
      ..sun(along: game.sunGoes, color: sun.color, illuminance: sun.intensity)
      // Небо в воде — то же, что над ней: днём светлое, ночью почти чёрное.
      // Отражённое небо приглушено: море должно быть темнее неба над ним.
      ..sky(
        zenith: game.clearColor,
        horizon: LinearColor.lerp(
          game.clearColor,
          game.fog3d.resolvedColor,
          0.5,
        ),
        luminance: 1200.0 * game.scene.ambientIntensity / LightNode.legacyUnit,
      );
    floor
      ..update(seconds: _time, eye: eye, level: sea)
      ..sun(along: game.sunGoes, color: sun.color, illuminance: sun.intensity);
  }

  /// Морская вода: синее на глубине, бирюзовое на мелководье.
  static final LiquidOptics _optics = LiquidOptics(
    absorb: Vector3(0.45, 0.11, 0.06),
    backscatter: Vector3(0.0012, 0.0045, 0.0062),
  );

  /// Вода и дно под ней — материалами движка, когда шейдеры загружены.
  Future<void> _dressWater(Renderer drawing) async {
    try {
      final look = await LiquidLook.load(
        device: game.device,
        renderer: drawing,
        bundle: await rootBundle.load(LiquidLook.asset),
      );
      final floor = await SeabedLook.load(
        device: game.device,
        renderer: drawing,
        bundle: await rootBundle.load(SeabedLook.asset),
      );
      look
        ..optics = _optics
        ..wind = 4.0;
      floor
        ..optics = _optics
        ..wind = 4.0;
      _water.material = look.material;
      _seabed.material = floor.under('seabed', LinearColor.white);
      _deep.material = floor.under('deep', _sandDeep);
      _look = look;
      _floor = floor;
    } on Object catch (error) {
      debugPrint('island: воды движка нет: ${'$error'.split('\n').first}');
    }
    _dressed = true;
  }

  /// Камни и сосны по берегу.
  Future<void> _decorate(GraphicsDevice device, Scene scene) async {
    final ModelAsset rock, pine;
    try {
      rock = await loadModel(device, 'rock');
      pine = await loadModel(device, 'pine');
    } on Object catch (error) {
      debugPrint('island: моделей берега нет: ${'$error'.split('\n').first}');
      return;
    }
    void put(ModelAsset model, Vector2 at, double size, double turn) {
      final placed = model.instantiateFitted(
        scene,
        length: size,
        axis: 1,
        onGround: true,
      );
      final holder = SceneNode(name: 'shore')
        ..setPosition(at.x, height(at.x, at.y) - 0.15, at.y)
        ..setRotation(Quaternion.axisAngle(Vector3(0.0, 1.0, 0.0), turn));
      scene.add(holder);
      placed.root.removeFromParent();
      holder.add(placed.root);
    }

    for (final stone in stones) {
      put(rock, placeOf(stone), stone.size, stone.turn);
    }
    // Сосны — на дальней от камеры стороне, чтобы не заслоняли хранителя.
    final random = math.Random(11);
    for (final angle in <double>[-2.6, -2.2, -1.75, -1.2, -0.55, -0.15]) {
      final r = coast(angle) - 0.2 + random.nextDouble() * 0.5;
      put(
        pine,
        Vector2(r * math.cos(angle), r * math.sin(angle)),
        3.2 + random.nextDouble() * 1.6,
        random.nextDouble() * 2.0 * math.pi,
      );
    }
  }

  static const int _segments = 160;

  /// Кольца полярной сетки: густо у берега, реже вдали.
  static final List<double> _radii = <double>[
    for (var r = 0.0; r < 7.5; r += 1.5) r,
    for (var r = 7.5; r < 15.0; r += 0.25) r,
    for (var r = 15.0; r <= 30.0; r += 1.0) r,
  ];

  /// Земля острова: полярная сетка с цветом в вершинах. Что над водой —
  /// трава, откос и сухой песок; что под водой — дно, которое потом
  /// освещает материал движка `SeabedLook`.
  static (MeshNode, MeshNode) _ground(GraphicsDevice device) {
    final positions = <Vector3>[];
    final builder = MeshBuilder(VertexLayout.standard);
    for (final r in _radii) {
      for (var s = 0; s <= _segments; s++) {
        final angle = s / _segments * 2.0 * math.pi;
        final x = r * math.cos(angle), z = r * math.sin(angle);
        final y = height(x, z);
        positions.add(Vector3(x, y, z));
        builder.addVertex(
          position: Vector3(x, y, z),
          normal: _normal(x, z),
          texcoord: Vector2(x, z),
          color: _soil(x, y, z),
        );
      }
    }
    final data = builder.build();
    final land = <int>[], under = <int>[];
    const row = _segments + 1;
    for (var i = 0; i + 1 < _radii.length; i++) {
      for (var s = 0; s < _segments; s++) {
        final a = i * row + s, b = a + 1, c = a + row, d = c + 1;
        for (final tri in <List<int>>[
          <int>[a, b, d],
          <int>[a, d, c],
        ]) {
          final wet = tri.every((v) => positions[v].y < sea - 0.02);
          (wet ? under : land).addAll(tri);
        }
      }
    }
    MeshNode part(List<int> indices, String name) => MeshNode(
      DeviceMesh.upload(
        device,
        MeshData(
          layout: data.layout,
          vertices: data.vertices,
          indices: Uint32List.fromList(indices),
        ),
      ),
      RenderMaterial(name: name, roughness: 0.92),
      name: name,
    );
    // Плато не бросает тень на свой же берег: иначе по песку тёмное кольцо.
    return (part(land, 'island')..castsShadow = false, part(under, 'seabed'));
  }

  static Vector3 _normal(double x, double z) {
    const e = 0.05;
    final dx = height(x + e, z) - height(x - e, z);
    final dz = height(x, z + e) - height(x, z - e);
    // Откос освещается почти как плато: с настоящей нормалью он, отвернувшись
    // от низкого солнца, темнеет кольцом по краю острова.
    return Vector3(-0.3 * dx, 2.0 * e, -0.3 * dz)..normalize();
  }

  static final LinearColor _sandDeep = LinearColor.fromSrgb(0.5, 0.45, 0.36);

  /// Цвет земли в точке: по высоте и крутизне, с мелкой рябью. Под водой —
  /// просто песок: синеву ему даёт вода.
  static LinearColor _soil(double x, double y, double z) {
    final n = _noise(x * 0.7, z * 0.7);
    final grass = LinearColor.fromSrgb(0.24 + 0.05 * n, 0.45 + 0.07 * n, 0.15);
    final earth = LinearColor.fromSrgb(0.46, 0.34, 0.22);
    final sand = LinearColor.fromSrgb(0.88 + 0.03 * n, 0.78, 0.56);
    final wet = LinearColor.fromSrgb(0.72 + 0.04 * n, 0.64, 0.46);
    final r = math.sqrt(x * x + z * z);
    if (r <= plateau) return grass;
    final edge = coast(math.atan2(z, x));
    if (r <= edge) {
      // Земля видна только на крутом: последние полметра до песка.
      return LinearColor.lerp(
        grass,
        earth,
        ((r - edge + 0.5) / 0.4).clamp(0.0, 1.0),
      );
    }
    if (y > sea + 0.05) {
      return LinearColor.lerp(earth, sand, ((r - edge) / 0.3).clamp(0, 1));
    }
    return LinearColor.lerp(wet, _sandDeep, ((sea - y) / 2.5).clamp(0.0, 1.0));
  }

  static double _noise(double x, double z) =>
      0.5 * math.sin(x * 1.7 + math.sin(z * 1.3)) +
      0.5 * math.sin(z * 2.1 + math.sin(x * 0.9 + 1.0));

  /// Сетка моря: в каждой вершине то, что читает материал воды, — глубина
  /// в первой текстурной координате, течение к берегу в красном и зелёном
  /// (0,5 — стоячая вода), пена в синем: у кромки и кольцами вокруг камней.
  static MeshNode _sea(GraphicsDevice device) {
    final radii = <double>[
      for (final r in _radii)
        if (r >= plateau - 0.5) r,
      45.0,
      80.0,
      200.0,
      1200.0,
    ];
    final wet = <(Vector2, double)>[
      for (final stone in stones)
        if (_depthAt(placeOf(stone)) > 0.05) (placeOf(stone), stone.size),
    ];
    final builder = MeshBuilder(VertexLayout.standard);
    for (final r in radii) {
      for (var s = 0; s <= _segments; s++) {
        final angle = s / _segments * 2.0 * math.pi;
        final at = Vector2(r * math.cos(angle), r * math.sin(angle));
        final depth = r > 30.0 ? 30.0 : _depthAt(at);
        final edge = coast(angle);
        // Волны идут к берегу и гаснут вдали от него.
        final pull = -0.35 * math.exp(-math.max(0.0, r - edge - 1.0) / 2.5);
        var foam = depth > -0.05
            ? 0.9 * (1.0 - _smooth(0.03, 0.3, depth))
            : 0.0;
        for (final (place, size) in wet) {
          final d = at.distanceTo(place);
          foam += 0.9 * (1.0 - _smooth(0.4 * size, 0.4 * size + 0.7, d));
        }
        builder.addVertex(
          position: Vector3(at.x, sea, at.y),
          normal: Vector3(0.0, 1.0, 0.0),
          texcoord: Vector2(depth, 0.0),
          color: LinearColor(
            0.5 + pull * math.cos(angle) / 8.0,
            0.5 + pull * math.sin(angle) / 8.0,
            foam.clamp(0.0, 1.0),
          ),
        );
      }
    }
    const row = _segments + 1;
    for (var i = 0; i + 1 < radii.length; i++) {
      for (var s = 0; s < _segments; s++) {
        final a = i * row + s, b = a + 1, c = a + row, d = c + 1;
        builder
          ..addTriangle(a, b, d)
          ..addTriangle(a, d, c);
      }
    }
    return MeshNode(
      DeviceMesh.upload(device, builder.build()),
      // До материала движка (и в тестах без рендерера) — простая вода.
      RenderMaterial(
        name: 'water',
        baseColor: LinearColor.fromSrgb(0.05, 0.3, 0.45, 0.8),
        roughness: 0.05,
        alphaMode: MaterialAlphaMode.blend,
      ),
      name: 'water',
    )..castsShadow = false;
  }

  static double _depthAt(Vector2 at) => sea - height(at.x, at.y);

  static double _smooth(double from, double to, double x) {
    final t = ((x - from) / (to - from)).clamp(0.0, 1.0);
    return t * t * (3.0 - 2.0 * t);
  }

  /// Пучки травы по плато: один вызов отрисовки на все.
  static InstancedMeshNode _tufts(GraphicsDevice device) {
    final tufts = InstancedMeshNode(
      DeviceMesh.upload(
        device,
        const ConeShape(radius: 0.07, height: 0.22, segments: 4).build(),
      ),
      RenderMaterial(
        name: 'tuft',
        baseColor: LinearColor.fromSrgb(0.26, 0.48, 0.16),
        roughness: 0.9,
      ),
      capacity: 600,
      name: 'tufts',
    )..castsShadow = false;
    final random = math.Random(3);
    for (var i = 0; i < 600; i++) {
      final r = math.sqrt(random.nextDouble()) * (plateau + 0.2);
      final angle = random.nextDouble() * 2.0 * math.pi;
      final size = 0.6 + random.nextDouble() * 0.8;
      final shade = 0.75 + random.nextDouble() * 0.4;
      tufts.addInstance(
        Matrix4.compose(
          Vector3(r * math.cos(angle), 0.12 * size, r * math.sin(angle)),
          Quaternion.axisAngle(Vector3(0.0, 1.0, 0.0), angle),
          Vector3(size, size, size),
        ),
        color: LinearColor(shade, shade, shade * 0.9),
      );
    }
    return tufts;
  }

  /// Полоса прибоя вдоль неровного берега, где песок уходит под воду.
  static MeshNode _foamRing(GraphicsDevice device) {
    final builder = MeshBuilder(VertexLayout.standard);
    for (var s = 0; s <= _segments; s++) {
      final angle = s / _segments * 2.0 * math.pi;
      final edge = coast(angle) + 1.0;
      for (final (out, alpha) in <(double, double)>[
        (-0.3, 0.0),
        (0.0, 0.85),
        (0.5, 0.0),
      ]) {
        final r = edge + out;
        builder.addVertex(
          position: Vector3(
            r * math.cos(angle),
            sea + 0.03,
            r * math.sin(angle),
          ),
          normal: Vector3(0.0, 1.0, 0.0),
          color: LinearColor(1.0, 1.0, 1.0, alpha),
        );
      }
    }
    for (var s = 0; s < _segments; s++) {
      final a = s * 3;
      for (var k = 0; k < 2; k++) {
        builder
          ..addTriangle(a + k, a + 3 + k, a + 4 + k)
          ..addTriangle(a + k, a + 4 + k, a + k + 1);
      }
    }
    return MeshNode(
      DeviceMesh.upload(device, builder.build()),
      RenderMaterial(
        name: 'surf',
        baseColor: LinearColor.fromSrgb(0.95, 0.98, 1.0, 0.8),
        roughness: 0.6,
        alphaMode: MaterialAlphaMode.blend,
      ),
      name: 'surf',
    )..castsShadow = false;
  }
}

/// Занавес первых секунд: пока у моря нет материала движка, а у камней и
/// сосен — моделей, остров рисуется недостроенным. Уходит сам, плавно,
/// через полсекунды после того, как всё готово.
final class Curtain extends RectangleComponent
    with HasGameReference<EmberKeeperGame> {
  Curtain(this.island)
    : super(paint: Paint()..color = _dark, priority: 1000);

  final Island island;

  static const Color _dark = Color(0xFF14161A);

  /// Секунд, что остров уже готов.
  double _ready = 0.0;

  late final TextComponent _say = TextComponent(
    text: 'Разжигаем остров…',
    anchor: Anchor.center,
    textRenderer: TextPaint(
      style: const TextStyle(color: Color(0xFFFFE2A8), fontSize: 24.0),
    ),
  );

  @override
  void onLoad() => add(_say);

  @override
  void update(double dt) {
    super.update(dt);
    size = game.size;
    _say.position = game.size / 2;
    if (!island.ready) return;
    _ready += dt;
    final fade = (1.0 - (_ready - 0.3) / 0.4).clamp(0.0, 1.0);
    paint.color = _dark.withValues(alpha: fade);
    _say.textRenderer = TextPaint(
      style: TextStyle(
        color: const Color(0xFFFFE2A8).withValues(alpha: fade),
        fontSize: 24.0,
      ),
    );
    if (fade == 0.0) removeFromParent();
  }
}
```

</details>

#### Шаг 7. готовый код `lib/keeper.dart`

<details><summary>lib/keeper.dart · готовый код, 132 строки — Хранитель: компонент Flame, нарисованный в 3D. Flame пишет его место в</summary>

Создайте файл `lib/keeper.dart` и вставьте в него готовый код:

```dart
import 'dart:async';
import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame_flutter3d/flame_flutter3d.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter3d/flutter3d.dart';

import 'game.dart';
import 'island.dart';

/// Хранитель: компонент Flame, нарисованный в 3D. Flame пишет его место в
/// сцену (`SyncDirection.flameToScene`), а движение считается в шагах.
/// Рисуется он моделью со скелетом: бег, пока идёт, и покой, когда стоит.
final class Keeper extends Object3dComponent
    with FixedStepUpdate, HasGameReference<EmberKeeperGame>, StepFollower {
  Keeper({required this.device, required super.scene})
    : super(
        node: SceneNode(name: 'keeper'),
        plane: EmberKeeperGame.plane,
        direction: SyncDirection.flameToScene,
      );

  final GraphicsDevice device;

  /// Хранитель, каким его видно: между прошлым шагом и этим, на долю
  /// `alpha` кадра. Шаги идут 60 раз в секунду, кадры — как получится;
  /// нарисованный по шагам, он дёргался бы, а камера за ним.
  late final Object3dComponent shown = Object3dComponent(
    node: SceneNode(name: 'keeper shown'),
    scene: scene,
    plane: plane,
    direction: SyncDirection.flameToScene,
  );

  static const String _idle = 'CharacterArmature|Idle';
  static const String _run = 'CharacterArmature|Run';

  final Vector2 _before = Vector2.zero();
  Registration? _following;
  ModelAnimationComponent? _animation;
  double _facing = 0.0;

  @override
  void onLoad() {
    add(shown);
    // Модель догружается сама: до неё хранитель невидим, но уже ходит.
    unawaited(_dress());
  }

  Future<void> _dress() async {
    final ModelAsset model;
    try {
      model = await loadModel(device, 'keeper');
    } on Object catch (error) {
      debugPrint('keeper: модели нет: ${'$error'.split('\n').first}');
      return;
    }
    final drawn = model.instantiate(
      scene,
      parent: shown.visual,
      name: 'keeper model',
    );
    // Синюю куртку модели — в рыжую шубку: хранитель огня.
    for (final mesh in drawn.meshes) {
      switch (mesh.material.name) {
        case 'Main':
          mesh.material.baseColor = LinearColor.fromSrgb(0.9, 0.4, 0.12);
        case 'Main2':
          mesh.material.baseColor = LinearColor.fromSrgb(0.28, 0.18, 0.12);
      }
    }
    if (drawn.player case final player?) {
      add(_animation = ModelAnimationComponent(player, start: _idle));
    }
  }

  @override
  void onMount() {
    super.onMount();
    _following = game.follow(this);
  }

  @override
  void onRemove() {
    _following?.cancel();
    super.onRemove();
  }

  /// Перед каждым шагом: где хранитель был.
  @override
  void rememberPlace() => _before.setFrom(position);

  /// Метров в секунду.
  static const double speed = 4.0;

  /// Дальше от центра хранитель не заходит: там берег.
  static const double reach = EmberKeeperGame.islandRadius - 0.6;

  /// Куда хранитель смотрит, в радианах вокруг вертикали.
  double heading = 0.0;

  @override
  void fixedUpdate(double step) {
    final axis = game.input.moveAxis;
    // Вперёд — вверх по экрану, а это минус y Flame.
    final move = Vector2(axis.x, -axis.y)..scale(speed * step);
    if (move.length2 > 0.0) heading = math.atan2(move.x, move.y);
    position.add(move);
    if (position.length > reach) position.scaleTo(reach);
  }

  @override
  void update(double dt) {
    super.update(dt);
    final a = game.alpha;
    shown.position.setValues(
      (_before.x - position.x) * (1.0 - a),
      (_before.y - position.y) * (1.0 - a),
    );
    // Поворот догоняет курс за доли секунды, а не рывком.
    final turn = _wrap(heading - _facing);
    _facing += turn * math.min(1.0, 14.0 * dt);
    shown.visual.setRotation(
      Quaternion.axisAngle(Vector3(0.0, 1.0, 0.0), _facing),
    );
    _animation?.play(position == _before ? _idle : _run);
  }

  static double _wrap(double angle) =>
      (angle + math.pi) % (2.0 * math.pi) - math.pi;
}
```

</details>

#### Шаг 8. готовый код `test/keeper_test.dart`

<details><summary>test/keeper_test.dart · готовый код, 53 строки — test/keeper_test.dart</summary>

Создайте файл `test/keeper_test.dart` и вставьте в него готовый код:

```dart
import 'package:ember_keeper/game.dart';
import 'package:ember_keeper/island.dart';
import 'package:ember_keeper/keeper.dart';
import 'package:flame/components.dart';
import 'package:flutter3d_game/flutter3d_game.dart' show GameAction;
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  test('sixty steps holding right move the keeper one second right', () async {
    final game = await openGame();
    game.input.press(GameAction.moveRight);
    final steps = runSteps(game, 60);
    expect(game.keeper.position.x, closeTo(Keeper.speed * steps / 60, 1e-4));
    expect(game.keeper.position.y, closeTo(0.0, 1e-9));
  });

  test('the keeper stops at the shore', () async {
    final game = await openGame();
    game.input.press(GameAction.moveRight);
    runSteps(game, 600);
    expect(game.keeper.position.length, lessThanOrEqualTo(Keeper.reach + 1e-4));
    expect(game.keeper.position.x, closeTo(Keeper.reach, 1e-4));
    expect(Keeper.reach, lessThan(EmberKeeperGame.islandRadius));
  });

  test('the chase camera keeps the keeper in frame round the island', () async {
    final game = await openGame();
    game.onGameResize(Vector2(800, 600));
    for (var i = 0; i < 72; i++) {
      final turn = i / 72 * 2 * 3.141592653589793;
      game.keeper.position = Vector2(Keeper.reach, 0)..rotate(turn);
      // Long enough for the springy camera to settle at each point.
      for (var f = 0; f < 90; f++) {
        game.update(1 / 60);
      }
      final screen = game.projector.toScreen(game.keeper.scenePosition);
      expect(screen, isNotNull, reason: 'behind the camera at step $i');
      expect(screen!.x, inInclusiveRange(0, 800), reason: 'x at step $i');
      expect(screen.y, inInclusiveRange(0, 600), reason: 'y at step $i');
    }
  });

  test('the keeper walks only on the flat of the island', () {
    for (var i = 0; i < 360; i++) {
      final turn = i / 360 * 2 * 3.141592653589793;
      final at = Vector2(Keeper.reach, 0)..rotate(turn);
      expect(Island.height(at.x, at.y), 0.0, reason: 'ground at $i°');
      expect(Island.coast(turn), greaterThan(Keeper.reach), reason: '$i°');
    }
  });
}
```

</details>

#### Шаг 9. готовый код `test/support.dart`

<details><summary>test/support.dart · готовый код, 23 строки — Игра на программном устройстве, без окна и GPU, загруженная и с</summary>

Создайте файл `test/support.dart` и вставьте в него готовый код:

```dart
import 'package:ember_keeper/game.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter3d_cpu/testing.dart';

/// Игра на программном устройстве, без окна и GPU, загруженная и с
/// открытым 3D-миром.
Future<EmberKeeperGame> openGame({int seed = 1}) async {
  final kit = cpuTestDevice(width: 64, height: 48);
  final game = await initializeGame(() => EmberKeeperGame(seed: seed));
  game.open3d(kit.device);
  await game.ready();
  return game;
}

/// Шагает игру кадрами по шестидесятой, пока не наберётся [steps] шагов.
int runSteps(EmberKeeperGame game, int steps) {
  var done = 0;
  while (done < steps) {
    game.update(1 / 60);
    done += game.stepsThisFrame;
  }
  return done;
}
```

</details>

#### Шаг 10. готовые правки `test/widget_test.dart`

<details><summary>test/widget_test.dart · 4 правки, 2 строки</summary>

В `test/widget_test.dart` найдите строку `/// The game played with no window, and the application opened on the` и замените строки «-» строками «+»:

```diff
-/// The game played with no window, and the application opened on the
-/// software device `flutter test` has.
-///
-///     flutter test
-library;
-
+import 'package:ember_keeper/main.dart';
 import 'package:flame_flutter3d/flame_flutter3d.dart';
```

Новый вариант:

```dart
import 'package:ember_keeper/main.dart';
import 'package:flame_flutter3d/flame_flutter3d.dart';
```

В `test/widget_test.dart` найдите строку `import 'package:ember_keeper/main.dart';` и удалите строки «-»:

```diff
 import 'package:flutter_test/flutter_test.dart';
-import 'package:ember_keeper/main.dart';
 
```

Новый вариант:

```dart
import 'package:flutter_test/flutter_test.dart';

```

В `test/widget_test.dart` найдите строку `testWidgets('orbs fall, and the score or the misses count them', (` и удалите строки «-»:

```diff
 void main() {
-  testWidgets('orbs fall, and the score or the misses count them', (
-    WidgetTester tester,
-  ) async {
-    tester.view
-      ..physicalSize = const Size(320, 240)
-      ..devicePixelRatio = 1;
-    addTearDown(tester.view.reset);
-    final game = ArcadeGame();
-    await tester.pumpWidget(
-      Directionality(
-        textDirection: TextDirection.ltr,
-        child: Flutter3dFlameWidget(game: game),
-      ),
-    );
-
-    // The device opens and Flame loads the game asynchronously.
-    for (var i = 0; i < 100 && !(game.has3d && game.isLoaded); i++) {
-      await tester.runAsync(
-        () => Future<void>.delayed(const Duration(milliseconds: 20)),
-      );
-      await tester.pump(const Duration(microseconds: 16667));
-    }
-    expect(game.has3d, isTrue, reason: 'the 3D layer never opened');
-    expect(game.scene.meshes, isNotEmpty);
-
-    // Five seconds of play, a sixtieth at a time.
-    for (var i = 0; i < 300; i++) {
-      game.update(1 / 60);
-    }
-    expect(game.score + game.missed, greaterThan(0));
-    expect(game.hud.text, contains('Score'));
-    await tester.pumpWidget(const SizedBox.shrink());
-  });
-
   testWidgets('the application opens', (WidgetTester tester) async {
```

Новый вариант:

```dart
void main() {
  testWidgets('the application opens', (WidgetTester tester) async {
```

В `test/widget_test.dart` найдите строку `await tester.pumpWidget(const ArcadeApp());` и замените строки «-» строками «+»:

```diff
     addTearDown(tester.view.reset);
-    await tester.pumpWidget(const ArcadeApp());
+    await tester.pumpWidget(const EmberKeeperApp());
     await tester.pump();
```

Новый вариант:

```dart
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const EmberKeeperApp());
    await tester.pump();
```

</details>

Игра целиком: остров, хранитель, камера, небо и свет; `main.dart` кладёт её в `Flutter3dFlameWidget`.

#### Шаг 11. `lib/game.dart`

Создайте файл `lib/game.dart` и вставьте в него:

```dart
/// «Хранитель огня»: игра Flame, нарисованная flutter3d.
///
/// Flame ведёт игру: компоненты, шаги, ввод. flutter3d рисует остров под
/// слоем Flame. Точка Flame `(x, y)` на плоскости `BridgePlane.ground`
/// становится точкой сцены `(x, 0, y)`: вид сверху.
library;

import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/events.dart' show KeyboardEvents;
import 'package:flame/game.dart';
import 'package:flame_flutter3d/flame_flutter3d.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/painting.dart' show EdgeInsets;
import 'package:flutter/services.dart' show KeyEvent, LogicalKeyboardKey;
import 'package:flutter/widgets.dart' show Color, KeyEventResult, Paint;
import 'package:flutter3d/flutter3d.dart';
import 'package:flutter3d_game/flutter3d_game.dart'
    show
        ActionMap,
        ActionSet,
        Bindings,
        CatchUp,
        EngineLoop,
        GameAction,
        InputSource,
        InputState,
        WorldTiming;

import 'island.dart';
import 'keeper.dart';

/// Партия на острове: всё, что решает игру, идёт фиксированными шагами
/// (`HasFixedStep`), так что секунда игры одна и та же при любой частоте
/// кадров.
class EmberKeeperGame extends FlameGame
    with HasFlutter3d, HasFixedStep, KeyboardEvents {
  /// [seed] решает всё случайное, так что тест видит одну и ту же партию.
  EmberKeeperGame({this.seed = 1}) : random = math.Random(seed);

  final int seed;

  /// Единственный источник случайностей партии.
  math.Random random;

  /// Flame `(x, y)` — это `(x, 0, y)` сцены, в метрах.
  static final BridgePlane plane = BridgePlane.ground();

  /// Радиус острова, в метрах.
  static const double islandRadius = 9.0;

  /// Что читает каждый шаг: клавиши и джойстик пишут сюда.
  final InputState input = InputState();

  /// Клавиши Flame → действия движка: стрелки и WASD.
  late final FlameInputBridge inputBridge = FlameInputBridge(
    actions: ActionMap(
      actions: ActionSet.common,
      buttons: Bindings(<InputSource, GameAction>{
        for (final (keys, action) in _keys)
          for (final key in keys) InputSource.key(key.keyId): action,
      }),
    ),
    inputState: input,
  );

  static const List<(List<LogicalKeyboardKey>, GameAction)> _keys =
      <(List<LogicalKeyboardKey>, GameAction)>[
        (
          [LogicalKeyboardKey.arrowUp, LogicalKeyboardKey.keyW],
          GameAction.moveForward,
        ),
        (
          [LogicalKeyboardKey.arrowDown, LogicalKeyboardKey.keyS],
          GameAction.moveBack,
        ),
        (
          [LogicalKeyboardKey.arrowLeft, LogicalKeyboardKey.keyA],
          GameAction.moveLeft,
        ),
        (
          [LogicalKeyboardKey.arrowRight, LogicalKeyboardKey.keyD],
          GameAction.moveRight,
        ),
      ];

  late final Keeper keeper;
  late final LightNode sun;
  late final FlameChaseCamera chase;

  /// Экранный джойстик: появляется при первом касании.
  JoystickComponent? joystick;

  @override
  EngineLoop createEngineLoop() => EngineLoop(
    input: input,
    timing: const WorldTiming(),
    catchUp: const CatchUp.announce(),
  );

  @override
  CameraNode createCamera3d() => CameraNode(
    name: 'eye',
    projection: const PerspectiveProjection(fieldOfView: 0.9, far: 1500.0),
  );

  /// От хранителя до камеры, в метрах.
  final Vector3 _behind = Vector3(0.0, 8.0, 15.0);

  /// Телефон в портрете: камера отходит и смотрит шире, чтобы все жаровни
  /// были на экране.
  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    final tall = size.y > size.x;
    camera3d.projection = PerspectiveProjection(
      fieldOfView: tall ? 1.1 : 0.9,
      far: 1500.0,
    );
    _behind
      ..setValues(0.0, 8.0, 15.0)
      ..scale(tall ? 1.3 : 1.0);
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    // Закрывает шаг ввода после каждого фиксированного шага.
    add(inputBridge.stepEnd());
    // На телефоне в браузере стик виден сразу, а не после первого касания.
    if (kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.android)) {
      showJoystick();
    }
  }

  @override
  void onOpen3d() {
    clearColor = LinearColor.fromSrgb(0.55, 0.75, 0.95);
    fog3d = const FogSettings(
      color: _haze,
      density: 0.003,
      heightFalloff: 0.08,
    );
    sun = LightNode(name: 'sun', intensity: 2.0 * LightNode.legacyUnit)
      ..setLocalForward(sunGoes);
    scene
      ..ambientIntensity = 0.6 * LightNode.legacyUnit
      ..add(sun);
    add(Island());
    keeper = Keeper(device: device, scene: scene);
    // Камера едет за хранителем, каким его видно между шагами, — без рывков.
    chase = FlameChaseCamera(
      camera: camera3d,
      target: keeper.shown,
      offset: _behind,
      lookOffset: Vector3(0.0, 0.5, -3.0),
      stiffness: 3.0,
    )..update(0.0);
    addAll(<Component>[keeper, FlameChaseCameraComponent(chase)]);
  }

  /// Куда идёт солнечный свет: солнце невысоко за островом, светит к
  /// камере — так на воде видна его дорожка.
  final Vector3 sunGoes = Vector3(0.25, -0.42, 0.87);

  /// Дымка у горизонта: цвет тумана и низа неба.
  static const LinearColor _haze = LinearColor(0.7, 0.78, 0.88);

  /// Небо проходит экспозицию кадра, туман — нет: без поправки горизонт
  /// светлее моря под ним.
  static const double _skyDim = 0.8;

  /// Небо — градиент от [clearColor] в зените к туману у горизонта, мягкие
  /// тени (радиус солнца в радианах: больше 0,05 рвёт тень на стыке
  /// каскадов) и свечение ярких мест.
  @override
  RenderSettings renderSettings() => RenderSettings(
    fog: fog3d,
    sky: SkySettings(
      enabled: true,
      zenith: clearColor.scaled(_skyDim),
      horizon: fog3d.resolvedColor.scaled(_skyDim),
      nadir: fog3d.resolvedColor.scaled(_skyDim),
      directionToSun: -sunGoes.normalized(),
    ),
    shadows: const ShadowSettings(
      directionalLightRadius: 0.02,
      viewDistance: 45.0,
    ),
    // Второй снимок сцены зеркальной камерой — для отражений в море.
    planarReflections: const PlanarReflectionSettings(enabled: true),
    // Мягкая тень в складках и у камней: GTAO по буферу глубины.
    ambientOcclusion: const AmbientOcclusionSettings(
      enabled: true,
      method: AmbientOcclusionMethod.gtao,
      radius: 0.5,
    ),
    bloom: const BloomSettings(intensity: 0.12),
  );

  /// Ставит джойстик Flame в левый нижний угол: на телефоне клавиш нет.
  void showJoystick() {
    if (joystick != null) return;
    final stick = joystick = JoystickComponent(
      knob: CircleComponent(
        radius: 26.0,
        paint: Paint()..color = const Color(0xCCFFFFFF),
      ),
      background: CircleComponent(
        radius: 66.0,
        paint: Paint()..color = const Color(0x44FFFFFF),
      ),
      margin: const EdgeInsets.only(left: 40.0, bottom: 60.0),
    );
    camera.viewport.add(stick);
    add(inputBridge.followJoystick(stick));
  }

  @override
  KeyEventResult onKeyEvent(
    KeyEvent event,
    Set<LogicalKeyboardKey> keysPressed,
  ) => inputBridge.onGameKeyEvent(event, keysPressed);
}
```

#### Шаг 12. замена в `lib/main.dart`

В `lib/main.dart` найдите строку `/// «Лови шары»: игра Flame, нарисованная flutter3d. Flame сверху,` и замените строки «-» строками «+»:

```diff
-/// «Лови шары»: игра Flame, нарисованная flutter3d. Flame сверху,
-/// flutter3d снизу, один игровой цикл на двоих.
+/// «Хранитель огня»: собери угольки и зажги жаровни, пока не пришла ночь.
+///
+///     flutter run -d macos
 library;
```

Новый вариант:

```dart
/// «Хранитель огня»: собери угольки и зажги жаровни, пока не пришла ночь.
///
///     flutter run -d macos
library;
```

#### Шаг 13. удаление в `lib/main.dart`

В `lib/main.dart` найдите строку `import 'dart:math' as math;` и удалите строки «-»:

```diff
 
-import 'dart:math' as math;
-
-import 'package:flame/components.dart';
-import 'package:flame/events.dart' show KeyboardEvents;
-import 'package:flame/game.dart';
 import 'package:flame_flutter3d/flame_flutter3d.dart';
```

Новый вариант:

```dart

import 'package:flame_flutter3d/flame_flutter3d.dart';
```

#### Шаг 14. замена в `lib/main.dart`

В `lib/main.dart` найдите строку `import 'package:flutter/services.dart';` и замените строки «-» строками «+»:

```diff
 import 'package:flame_flutter3d/flame_flutter3d.dart';
-import 'package:flutter/services.dart';
-import 'package:flutter3d/flutter3d.dart';
-import 'package:material_ui/material_ui.dart';
+import 'package:flutter/gestures.dart' show PointerDeviceKind;
+import 'package:flutter/widgets.dart';
 
```

Новый вариант:

```dart
import 'package:flame_flutter3d/flame_flutter3d.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/widgets.dart';

```

#### Шаг 15. замена в `lib/main.dart`

В `lib/main.dart` найдите строку `import 'looks.dart';` и замените строки «-» строками «+»:

```diff
 
-import 'looks.dart';
+import 'game.dart';
 
```

Новый вариант:

```dart

import 'game.dart';

```

#### Шаг 16. замена в `lib/main.dart`

В `lib/main.dart` найдите строку `void main() => runApp(const ArcadeApp());` и замените строки «-» строками «+»:

```diff
 
-void main() => runApp(const ArcadeApp());
+void main() => runApp(const EmberKeeperApp());
 
```

Новый вариант:

```dart

void main() => runApp(const EmberKeeperApp());

```

#### Шаг 17. замена в `lib/main.dart`

В `lib/main.dart` найдите строку `class ArcadeApp extends StatelessWidget {` и замените строки «-» строками «+»:

```diff
 
-class ArcadeApp extends StatelessWidget {
-  const ArcadeApp({super.key});
+class EmberKeeperApp extends StatelessWidget {
+  const EmberKeeperApp({super.key});
 
```

Новый вариант:

```dart

class EmberKeeperApp extends StatelessWidget {
  const EmberKeeperApp({super.key});

```

#### Шаг 18. замена в `lib/main.dart`

В `lib/main.dart` найдите строку `Widget build(BuildContext context) => const MaterialApp(` и замените строки «-» строками «+»:

```diff
   @override
-  Widget build(BuildContext context) => const MaterialApp(
-    title: 'ember_keeper',
+  Widget build(BuildContext context) => WidgetsApp(
+    title: 'Хранитель огня',
+    color: Color(0xFF14161A),
     debugShowCheckedModeBanner: false,
```

Новый вариант:

```dart
  @override
  Widget build(BuildContext context) => WidgetsApp(
    title: 'Хранитель огня',
    color: Color(0xFF14161A),
    debugShowCheckedModeBanner: false,
```

#### Шаг 19. замена в `lib/main.dart`

В `lib/main.dart` найдите строку `home: ArcadeScreen(),` и замените строки «-» строками «+»:

```diff
     debugShowCheckedModeBanner: false,
-    home: ArcadeScreen(),
+    home: EmberKeeperScreen(),
+    pageRouteBuilder: _route,
+  );
+
+  static PageRoute<T> _route<T>(
+    RouteSettings settings,
+    WidgetBuilder builder,
+  ) => PageRouteBuilder<T>(
+    settings: settings,
+    pageBuilder: (context, _, _) => builder(context),
   );
```

Новый вариант:

```dart
    debugShowCheckedModeBanner: false,
    home: EmberKeeperScreen(),
    pageRouteBuilder: _route,
  );

  static PageRoute<T> _route<T>(
    RouteSettings settings,
    WidgetBuilder builder,
  ) => PageRouteBuilder<T>(
    settings: settings,
    pageBuilder: (context, _, _) => builder(context),
  );
```

#### Шаг 20. замена в `lib/main.dart`

В `lib/main.dart` найдите строку `class ArcadeScreen extends StatefulWidget {` и замените строки «-» строками «+»:

```diff
 
-class ArcadeScreen extends StatefulWidget {
-  const ArcadeScreen({super.key});
+class EmberKeeperScreen extends StatefulWidget {
+  const EmberKeeperScreen({super.key});
 
```

Новый вариант:

```dart

class EmberKeeperScreen extends StatefulWidget {
  const EmberKeeperScreen({super.key});

```

#### Шаг 21. замена в `lib/main.dart`

В `lib/main.dart` найдите строку `State<ArcadeScreen> createState() => _ArcadeScreenState();` и замените строки «-» строками «+»:

```diff
   @override
-  State<ArcadeScreen> createState() => _ArcadeScreenState();
+  State<EmberKeeperScreen> createState() => _EmberKeeperScreenState();
 }
```

Новый вариант:

```dart
  @override
  State<EmberKeeperScreen> createState() => _EmberKeeperScreenState();
}
```

#### Шаг 22. замена в `lib/main.dart`

В `lib/main.dart` найдите строку `class _ArcadeScreenState extends State<ArcadeScreen> {` и замените строки «-» строками «+»:

```diff
 
-class _ArcadeScreenState extends State<ArcadeScreen> {
+class _EmberKeeperScreenState extends State<EmberKeeperScreen> {
   // Одна игра на весь экран: созданная в build, она начиналась бы заново.
```

Новый вариант:

```dart

class _EmberKeeperScreenState extends State<EmberKeeperScreen> {
  // Одна игра на весь экран: созданная в build, она начиналась бы заново.
```

#### Шаг 23. замена в `lib/main.dart`

В `lib/main.dart` найдите строку `final ArcadeGame _game = ArcadeGame();` и замените строки «-» строками «+»:

```diff
   // Одна игра на весь экран: созданная в build, она начиналась бы заново.
-  final ArcadeGame _game = ArcadeGame();
+  final EmberKeeperGame _game = EmberKeeperGame();
 
```

Новый вариант:

```dart
  // Одна игра на весь экран: созданная в build, она начиналась бы заново.
  final EmberKeeperGame _game = EmberKeeperGame();

```

#### Шаг 24. замена в `lib/main.dart`

В `lib/main.dart` найдите строку `Widget build(BuildContext context) => Scaffold(` и замените строки «-» строками «+»:

```diff
   @override
-  Widget build(BuildContext context) => Scaffold(
-    // Listener ничего не отнимает у Flame: тот сверху и слышит каждый палец.
-    body: Listener(
-      onPointerDown: (PointerDownEvent e) => _game.aimAt(e.localPosition),
-      onPointerMove: (PointerMoveEvent e) => _game.aimAt(e.localPosition),
-      child: Flutter3dFlameWidget(game: _game),
-    ),
+  void dispose() {
+    _game.close3d();
+    super.dispose();
+  }
+
+  @override
+  Widget build(BuildContext context) => Listener(
+    // Слушатель ничего не забирает у Flame: первое касание пальцем
+    // показывает джойстик.
+    onPointerDown: (PointerDownEvent event) {
+      if (event.kind == PointerDeviceKind.touch) _game.showJoystick();
+    },
+    child: Flutter3dFlameWidget(game: _game),
   );
```

Новый вариант:

```dart
  @override
  void dispose() {
    _game.close3d();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
    // Слушатель ничего не забирает у Flame: первое касание пальцем
    // показывает джойстик.
    onPointerDown: (PointerDownEvent event) {
      if (event.kind == PointerDeviceKind.touch) _game.showJoystick();
    },
    child: Flutter3dFlameWidget(game: _game),
  );
```

#### Шаг 25. удаление в `lib/main.dart`

В `lib/main.dart` найдите строку `/// Игра. Мир у неё свой: [onOpen3d] строит его на устройстве виджета,` и удалите строки «-»:

```diff
 }
-
-/// Игра. Мир у неё свой: [onOpen3d] строит его на устройстве виджета,
-/// а [update] Flame его играет.
-class ArcadeGame extends FlameGame with HasFlutter3d, KeyboardEvents {
-  /// [seed] решает, где падают шары: тест видит ту же игру дважды.
-  ArcadeGame({int seed = 1}) : _random = math.Random(seed);
-
-  /// (x, y) Flame — это (x, -y, 0) сцены: задник лицом к камере, в метрах.
-  static final BridgePlane plane = BridgePlane.backdrop();
-
-  /// Где бегает ловец и докуда, в метрах.
-  static const double catcherY = 3.0;
-  static const double halfWidth = 4.0;
-
-  late final Object3dComponent _catcher;
-  final TextComponent hud = TextComponent(
-    text: 'Catch the orbs',
-    position: Vector2(16.0, 16.0),
-  );
-  int score = 0;
-  int missed = 0;
-
-  /// -1, 0 или 1 от стрелок.
-  double _steer = 0.0;
-
-  final math.Random _random;
-  late final OrbLook _orbLook;
-  final List<Object3dComponent> orbs = <Object3dComponent>[];
-  double _untilNext = 0.0;
-
-  /// Куда палец или мышь просили ловца, в метрах.
-  double? _aim;
-
-  @override
-  CameraNode createCamera3d() => CameraNode(name: 'eye')
-    ..setPosition(0.0, 0.0, 10.0)
-    ..lookAt(Vector3.zero());
-
-  @override
-  void onOpen3d() {
-    clearColor = LinearColor.fromSrgb(0.04, 0.05, 0.09);
-    scene.add(arcadeLight());
-    // Компонент Flame, нарисованный в 3D: Flame двигает, мост переносит в сцену.
-    _catcher = Object3dComponent(
-      node: catcherNode(device),
-      scene: scene,
-      plane: plane,
-      direction: SyncDirection.flameToScene,
-      position: Vector2(0.0, catcherY),
-    );
-    addAll(<Component>[_catcher, hud]);
-    _orbLook = OrbLook(device);
-  }
-
-  /// Ловец идёт под точку [screen] холста игры.
-  void aimAt(Offset screen) {
-    if (!has3d) return;
-    _aim = projector.onPlane(Vector2(screen.dx, screen.dy), plane)?.x;
-  }
-
-  @override
-  void update(double dt) {
-    if (has3d && isLoaded) _play(dt);
-    super.update(dt);
-  }
-
-  void _play(double dt) {
-    final x = _catcher.position.x;
-    final want = _aim ?? x + _steer;
-    final step = (want - x).clamp(-8.0 * dt, 8.0 * dt);
-    _catcher.position.x = (x + step).clamp(-halfWidth, halfWidth);
-
-    _untilNext -= dt;
-    if (_untilNext <= 0.0) {
-      _untilNext = 0.9;
-      final orb = Object3dComponent(
-        node: _orbLook.node(),
-        scene: scene,
-        plane: plane,
-        direction: SyncDirection.flameToScene,
-        position: Vector2((_random.nextDouble() * 2.0 - 1.0) * 3.5, -4.5),
-      );
-      orbs.add(orb);
-      add(orb);
-    }
-    // Чем больше счёт, тем быстрее падают.
-    final fall = (3.0 + 0.1 * score) * dt;
-    for (final orb in List<Object3dComponent>.of(orbs)) {
-      orb.position.y += fall;
-      final caught =
-          (orb.position.y - catcherY).abs() <= 0.3 &&
-          (orb.position.x - _catcher.position.x).abs() < 1.0;
-      if (caught) score++;
-      if (caught || orb.position.y > catcherY + 1.5) {
-        if (!caught) missed++;
-        orbs.remove(orb);
-        orb.removeFromParent();
-      }
-    }
-    hud.text = 'Score $score    Missed $missed';
-  }
-
-  @override
-  KeyEventResult onKeyEvent(
-    KeyEvent event,
-    Set<LogicalKeyboardKey> keysPressed,
-  ) {
-    final left = keysPressed.contains(LogicalKeyboardKey.arrowLeft);
-    final right = keysPressed.contains(LogicalKeyboardKey.arrowRight);
-    _steer = (right ? 1.0 : 0.0) - (left ? 1.0 : 0.0);
-    if (_steer != 0.0) _aim = null;
-    return KeyEventResult.handled;
-  }
-}
```

Новый вариант:

```dart
}
```

#### Шаг 26. Команда: убрать `lib/looks.dart`

Выполните в корне проекта:

```sh
rm lib/looks.dart
```

Запуск:

```sh
flutter run -d macos
```

Проверить глазами: пока грузятся вода и модели — тёмная заставка «Разжигаем остров…», потом остров в синем море, рябь и дорожка солнца, пена у кромки, каустики на дне у берега, мягкие тени; хранитель бежит стрелками, камера едет следом без рывков; в узком окне (телефон в портрете) камера отходит, и все жаровни видны.
