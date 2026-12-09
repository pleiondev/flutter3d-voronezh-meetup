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
