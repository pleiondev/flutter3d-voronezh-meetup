/// Parkour: the counter app, turned into a platformer.
///
/// One [Flutter3dView] with the platformer genre in its loop, a follow camera,
/// a box for the runner and the level's fixtures drawn.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter3d_game/flutter3d_game.dart';
import 'package:flutter3d_game_platformer/flutter3d_game_platformer.dart';
import 'package:flutter3d_game_ui/theme.dart';
import 'package:flutter3d_sim/flutter3d_sim.dart';

import 'camera.dart';
import 'frog.dart';
import 'juice.dart';
import 'looks.dart';
import 'props.dart';
import 'scenery.dart';

/// The level this project opens with.
const String levelAsset = String.fromEnvironment(
  'level',
  defaultValue: 'assets/levels/parkour.json',
);

void main() => runApp(const PlatformerApp());

/// The application: [GameScreen] in a [MaterialApp].
class PlatformerApp extends StatelessWidget {
  /// The application; it opens [levelAsset].
  const PlatformerApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Паркур',
    debugShowCheckedModeBanner: false,
    localizationsDelegates: const <LocalizationsDelegate<Object>>[
      Flutter3dGameLocalizations.delegate,
      DefaultMaterialLocalizations.delegate,
      DefaultWidgetsLocalizations.delegate,
    ],
    home: const RestartableGame(),
  );
}

/// [GameScreen], started again from nothing whenever it asks: a new key is a
/// new state, so the level, the runner, the coins and the clock are all new.
class RestartableGame extends StatefulWidget {
  /// The game playing [asset], restartable.
  const RestartableGame({super.key, this.asset = levelAsset});

  /// The level to play.
  final String asset;

  @override
  State<RestartableGame> createState() => _RestartableGameState();
}

class _RestartableGameState extends State<RestartableGame> {
  int _round = 0;

  @override
  Widget build(BuildContext context) => GameScreen(
    key: ValueKey<int>(_round),
    asset: widget.asset,
    onRestart: () => setState(() => _round++),
  );
}

/// A level that is up: what was loaded, the run through it and its fixtures.
final class StagedLevel {
  /// A level up as [loaded], run as [run], its fixtures drawn by [fixtures].
  const StagedLevel(this.loaded, this.run, this.fixtures);

  /// The level as the loader built it.
  final LoadedLevel loaded;

  /// The runner, the simulation and what the level spawned.
  final PlatformerStaged run;

  /// Coins, checkpoints, hazards and lamps, as nodes in the scene.
  final FixtureVisuals fixtures;
}

/// Reads [asset] and stages a platformer run in it on [device].
Future<RunStatus<StagedLevel>> openLevel(
  GraphicsDevice device, {
  required InputState input,
  String asset = levelAsset,
}) async {
  try {
    final level = await loadDressedLevel(asset);
    final kinds = platformerRegistry();
    final loaded = await LevelLoader().build(
      level,
      device: device,
      registry: kinds,
      rules: platformerRules(),
    );
    final fixtures = FixtureVisuals(
      loaded.scene,
      loaded,
      appearance: const PlatformerLooks(),
      device: device,
    )..bindLights();
    final run = stagePlatformer(
      level,
      loaded.collision,
      input: input,
      registry: kinds,
      onFixture: fixtures.add,
    );
    return RunPlaying<StagedLevel>(asset, StagedLevel(loaded, run, fixtures));
  } on Object catch (error) {
    return RunFailed<StagedLevel>(asset, error);
  }
}

/// The game's one screen.
class GameScreen extends StatefulWidget {
  /// The screen; it loads [asset] itself.
  const GameScreen({super.key, this.asset = levelAsset, this.onRestart});

  /// The level to play.
  final String asset;

  /// Called for R: the run starts again from the start.
  final VoidCallback? onRestart;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  final InputState _input = InputState();

  late final DesktopInput _keys = DesktopInput(
    state: _input,
    actions: DesktopInput.defaultActionMap(),
  );

  final PlatformerPlugin _platformer = PlatformerPlugin();
  final CameraNode _eye = CameraNode(name: 'eye');

  late final Juice _juice = Juice(
    runnerAt: () => _level?.run.runner.position ?? Vector3.zero(),
    landingSpeed: () => _level?.run.runner.landingSpeed ?? 0.0,
  );

  final ValueNotifier<RunStatus<StagedLevel>> _status =
      ValueNotifier<RunStatus<StagedLevel>>(
        const RunLoading<StagedLevel>(asset: levelAsset),
      );

  /// What the HUD says: coins, the clock and how the run stands.
  final ValueNotifier<String> _hud = ValueNotifier<String>('');

  StagedLevel? _level;
  FollowCamera? _follow;
  SteadyReach? _steady;
  MeshNode? _runnerNode;
  final InterpolatedVector3 _drawnAt = InterpolatedVector3();
  final Vector3 _scratch = Vector3.zero();
  final Vector3 _aim = Vector3.zero();
  final Vector3 _lead = Vector3.zero();
  double? _ground;
  double? _aimY;
  double _aimRise = 0.0;
  final Vector2 _dragLook = Vector2.zero();
  double _elapsed = 0.0;
  Offset? _dragged;

  Future<void> _created(Flutter3dEngine engine) async {
    _juice.attach(engine);
    final status = await openLevel(
      engine.device,
      input: _input,
      asset: widget.asset,
    );
    if (!mounted) return;
    if (status case RunPlaying<StagedLevel>(:final level)) {
      final runner = level.run.runner;
      final node = MeshNode(
        SharedMeshes(engine.device).box(runner.body.halfExtents * 2.0),
        RenderMaterial(
          name: 'runner',
          baseColor: const LinearColor(0.90, 0.42, 0.28),
          roughness: 0.5,
        ),
        name: 'runner',
      );
      level.loaded.scene.add(node);
      _runnerNode = node;
      dressAsFrog(engine, level.loaded.scene, node, runner).ignore();
      _drawnAt.jumpTo(runner.body.position);
      // The runner and the camera face the way the level's spawn does: up
      // the course, or at the tower rather than the corner behind it.
      final facing = level.loaded.level.entities
          .firstWhere((EntityDef it) => it.type == EntityTypes.playerSpawn)
          .yaw;
      runner.yaw = facing;
      _follow = FollowCamera(world: level.loaded.collision, yaw: facing);
      _steady = SteadyReach(level.loaded.collision);
      _level = level;

      engine.scene = level.loaded.scene;
      _platformer.simulation = level.run.sim;
      engine.loop
        ..onStepEnd((_) => _drawnAt.push(runner.body.position))
        // The camera owns "forward", and the simulation takes it as a number.
        ..addSystem(
          'parkour.aim',
          LoopPhase.input,
          (LoopContext _) => level.run.sim.cameraYaw = _follow!.yaw,
        )
        ..addSystem('parkour.camera', LoopPhase.camera, _frameCamera)
        ..addSystem(
          'parkour.juice',
          LoopPhase.animate,
          (LoopContext frame) => _juice.frame(frame.dt, _follow),
        )
        ..addSystem('parkour.scene', LoopPhase.render, _frameScene)
        ..addSystem('parkour.hud', LoopPhase.ui, _frameHud);
    }
    _status.value = status;
  }

  void _frameCamera(LoopContext frame) {
    final level = _level;
    final camera = _follow;
    final node = _runnerNode;
    if (level == null || camera == null || node == null) return;
    final runner = level.run.runner;

    camera.look(_dragLook);
    _dragLook.setZero();
    _drawnAt.read(frame.alpha, _scratch);
    // The camera follows the ground the runner stands on, not every jump:
    // the height it aims at moves on landing, or when a fall or a spring
    // takes the runner well past it, and gets there eased. A long frame
    // eases no further than one of a thirtieth of a second would.
    final dt = frame.dt < 1.0 / 30.0 ? frame.dt : 1.0 / 30.0;
    final ground = _ground ??= _scratch.y;
    if (runner.isGrounded || (_scratch.y - ground).abs() > 1.5) {
      _ground = _scratch.y;
    }
    // A critically damped spring: the height arrives without overshoot and
    // starts moving without a jolt.
    final y = _aimY ?? _ground!;
    _aimRise += (36.0 * (_ground! - y) - 12.0 * _aimRise) * dt;
    _aimY = y + _aimRise * dt;
    _aim
      ..setFrom(_scratch)
      ..y = _aimY!;
    // Where the runner is heading, eased too: the lead swings, it does not jump.
    final v = runner.body.velocity;
    _lead
      ..x += (v.x - _lead.x) * easeFactor(4.0, dt)
      ..z += (v.z - _lead.z) * easeFactor(4.0, dt);
    camera.follow(_aim, dt, traveling: _lead);

    node
      ..setPosition(_scratch.x, _scratch.y, _scratch.z)
      ..setRotation(Quaternion.axisAngle(Vector3(0.0, 1.0, 0.0), runner.yaw));
    _eye
      ..setPositionFrom(_steady?.place(camera, dt) ?? camera.eye)
      ..lookAt(camera.target);
  }

  void _frameScene(LoopContext frame) {
    _elapsed += frame.dt;
    _level?.fixtures.sync(_elapsed);
  }

  void _frameHud(LoopContext _) {
    final run = _level?.run;
    if (run == null) return;
    final coins = run.runner.purse['coin'];
    final seconds = run.sim.elapsedSeconds.toStringAsFixed(1);
    final state = run.sim.state == RunState.finished ? ' · finished!' : '';
    _hud.value = 'coins $coins · $seconds s$state';
  }

  /// R starts the run again; everything else is the keyboard's.
  KeyEventResult _onKey(KeyEvent event) {
    if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.keyR) {
      widget.onRestart?.call();
      return KeyEventResult.handled;
    }
    return _keys.handleKeyEvent(event);
  }

  @override
  void dispose() {
    _keys.close().ignore();
    _level?.fixtures.dispose();
    _status.dispose();
    _hud.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _juice.readMotion(context);
    return Scaffold(
      backgroundColor: const Color(0xFF14161A),
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Listener(
            onPointerDown: (PointerDownEvent event) =>
                _dragged = event.localPosition,
            onPointerMove: (PointerMoveEvent event) {
              final from = _dragged;
              if (from == null) return;
              final by = event.localPosition - from;
              _dragged = event.localPosition;
              _dragLook.add(Vector2(by.dx, by.dy));
            },
            onPointerUp: (_) => _dragged = null,
            child: Flutter3dView(
              camera: _eye,
              loop: LoopSettings(input: _input),
              plugins: PluginSettings(
                plugins: <Flutter3dPlugin>[_platformer, ..._juice.plugins],
                registries: <PluginRegistry>[EntityKinds()],
              ),
              autofocus: true,
              onKeyEvent: _onKey,
              onCreated: (Flutter3dEngine engine) => _created(engine).ignore(),
              view: ViewSettings(
                settings: scenery,
                placeholder: const Center(child: CircularProgressIndicator()),
                errorBuilder: (_, Flutter3dViewFailure failure) => DidNotStart(
                  // What to do, not the exception: a player cannot use it.
                  'Этот браузер не дал странице ни WebGPU, ни WebGL2, и 3D не '
                  'запускается. Откройте игру в свежем Chrome, Edge или '
                  'Safari; в Chrome страница chrome://gpu покажет, включено '
                  'ли аппаратное ускорение.',
                  background: const Color(0xFF14161A),
                  foreground: const Color(0xFFFF8A80),
                ),
              ),
            ),
          ),
          ValueListenableBuilder<RunStatus<StagedLevel>>(
            valueListenable: _status,
            builder: (BuildContext context, RunStatus<StagedLevel> status, _) =>
                switch (status) {
                  RunFailed(:final error) => DidNotStart(
                    error,
                    background: const Color(0xFF14161A),
                    foreground: const Color(0xFFFF8A80),
                  ),
                  RunPlaying() => Align(
                    alignment: Alignment.topCenter,
                    child: Padding(
                      // Under the engine's one-line banner, when WebGL2
                      // draws instead of WebGPU.
                      padding: const EdgeInsets.fromLTRB(12, 40, 12, 12),
                      child: ValueListenableBuilder<String>(
                        valueListenable: _hud,
                        builder: (_, String text, _) => DecoratedBox(
                          // A backing and a shadow: cream on the sky or a
                          // sunlit wall was not readable.
                          decoration: BoxDecoration(
                            color: const Color(0x80101216),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            child: Text(
                              text,
                              style: const TextStyle(
                                color: Color(0xFFF2E9D0),
                                fontSize: 20,
                                fontWeight: FontWeight.w600,
                                shadows: <Shadow>[
                                  Shadow(blurRadius: 6, color: Color(0xCC000000)),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  _ => const SizedBox.shrink(),
                },
          ),
        ],
      ),
    );
  }
}
