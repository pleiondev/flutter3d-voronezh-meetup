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
        CollisionWorld,
        Dynamics,
        EngineLoop,
        GameAction,
        InputSource,
        InputState,
        WorldTiming;

import 'brazier.dart';
import 'ember.dart';
import 'hud.dart';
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

  /// Секунд игры до ночи.
  static const double nightLength = 90.0;

  /// Сколько жаровен на острове.
  static const int braziers = 5;

  /// Секунды игры, прошедшие с начала партии: счёт шагов, не часы.
  double elapsed = 0.0;

  /// Сколько жаровен горит.
  int get litBraziers => braziers3d.where((b) => b.lit).length;

  /// Пять жаровен по кругу.
  final List<Brazier> braziers3d = <Brazier>[];

  /// Огонь и дым всех жаровен.
  late final Fire fire;

  /// Общий мир столкновений моста: датчики хранителя и угольков.
  final CollisionWorld collisionWorld = CollisionWorld();

  /// Какой компонент Flame стоит за каким телом.
  final ColliderRegistry colliders = ColliderRegistry();

  late final EmberField embers;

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
    embers = EmberField(device);
    scene.add(embers.batch);
    // Тела стоят в мире моста; контакты приходят в onCollisionStart.
    colliders
      ..add(keeper.sensor, keeper)
      ..bridge(collider: collisionWorld.add(keeper.sensor), component: keeper);
    add(
      PhysicsStepComponent(
        dynamics: Dynamics(world: collisionWorld),
        world: collisionWorld,
        afterStep: keeper.placeSensor,
      ),
    );
    camera.viewport.add(Hud());
    fire = Fire(device);
    for (var i = 0; i < braziers; i++) {
      final at = Vector2(0.0, -5.6)..rotate(i * 2.0 * math.pi / braziers);
      final brazier = Brazier(device: device, scene: scene, position: at);
      colliders.add(collisionWorld.add(brazier.body), brazier);
      braziers3d.add(brazier);
    }
    addAll(<Component>[...braziers3d, fire.flames, fire.soot]);
    // Камера едет за хранителем, каким его видно между шагами, — без рывков.
    chase = FlameChaseCamera(
      camera: camera3d,
      target: keeper.shown,
      offset: _behind,
      lookOffset: Vector3(0.0, 0.5, -3.0),
      stiffness: 3.0,
    )..update(0.0);
    addAll(<Component>[keeper, embers, FlameChaseCameraComponent(chase)]);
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

  @override
  void onRenderer3d(Renderer renderer) => fire.drawWith(renderer);

  /// Язычки пламени над чашей жаровни в [at].
  void burn(Vector2 at) => fire.flames.burstAt(Fire.flame, at, elevation: 1.0);

  /// Клуб дыма над жаровней в [at].
  void smoke(Vector2 at) => fire.soot.burstAt(Fire.puff, at, elevation: 1.6);

  /// Искра, улетающая из горящей чаши в [at].
  void cinders(Vector2 at) =>
      fire.flames.burstAt(Fire.cinder, at, elevation: 1.1);

  /// Сноп искр при розжиге.
  void sparks(Vector2 at) =>
      fire.flames.burstAt(Fire.spark, at, elevation: 1.0);

  @override
  void fixedUpdate(double step) {
    elapsed += step;
  }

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
