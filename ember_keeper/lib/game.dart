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
import 'package:flutter/services.dart'
    show KeyDownEvent, KeyEvent, LogicalKeyboardKey;
import 'package:flutter/widgets.dart'
    show AppLifecycleState, Color, KeyEventResult, Paint;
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
import 'tape.dart';
import 'wisp.dart';

/// Чем кончилась партия, или что она ещё идёт.
enum Phase { playing, won, lost }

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

  /// Шагов партии: по нему тест сверяет, когда она кончилась.
  int stepCount = 0;

  /// F8 — записать ленту ввода (отладка).
  final TapeRecorder recorder = TapeRecorder();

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
    addAll(<Component>[inputBridge.stepEnd(), recorder]);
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
    // День за 90 секунд игры: время ставят шаги, не часы.
    atmosphere = AtmosphereComponent(cycle: _day, sun: sun, rate: 0.0);
    wisps = WispSwarm(device);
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
        afterStep: () {
          keeper.placeSensor();
          wisps.placeBodies();
        },
      ),
    );
    camera.viewport.addAll(<Component>[Hud(), Hint(), ResultBanner()]);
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
    addAll(<Component>[
      atmosphere,
      keeper,
      embers,
      wisps,
      FlameChaseCameraComponent(chase),
    ]);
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
      // Ореол солнца у горизонта гаснет к ночи, иначе небо над морем светлое.
      glowStrength: 0.3 * (1.0 - dusk),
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
    if (_againAsked) {
      _againAsked = false;
      _restart();
    }
    if (!playing) {
      _over += step;
      return;
    }
    elapsed += step;
    stepCount++;
    atmosphere.time = elapsed;
    // Солнце клонится: к ночи тени длиннее, а свет — косой лунный.
    sun.setLocalForward(sunGoes..y = -0.42 + 0.3 * dusk);
    if (litBraziers == braziers) {
      phase = Phase.won;
    } else if (elapsed >= nightLength) {
      phase = Phase.lost;
    }
  }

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
    stepCount = 0;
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
  ) {
    if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.space) {
      again();
    }
    if (event is KeyDownEvent &&
        (event.logicalKey == LogicalKeyboardKey.escape ||
            event.logicalKey == LogicalKeyboardKey.keyP)) {
      hold();
    }
    if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.f8) {
      recorder.toggle();
    }
    return inputBridge.onGameKeyEvent(event, keysPressed);
  }
}
