/// The game's screen: one Flutter3dView with the platformer genre in its loop,
/// a follow camera, a box for the runner, the level's fixtures, the effects,
/// the HUD, the finish card and the touch controls.
library;

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter3d_game/flutter3d_game.dart';
import 'package:flutter3d_app/flutter3d_app.dart' show defaultStorage;
import 'package:flutter3d_game_platformer/flutter3d_game_platformer.dart';
import 'package:flutter3d_sim/flutter3d_sim.dart';

import 'camera.dart';
import 'controls.dart';
import 'crowd.dart';
import 'elements.dart';
import 'flood.dart';
import 'frog.dart';
import 'juice.dart';
import 'kinds.dart';
import 'looks.dart';
import 'props.dart';
import 'protocol.dart';
import 'scenery.dart';
import 'tape.dart';

/// The level this project opens with.
const String levelAsset = String.fromEnvironment(
  'level',
  defaultValue: 'assets/levels/flood.json',
);

/// A level that is up: what was loaded, the run through it and its fixtures.
final class StagedLevel {
  /// A level up as [loaded], run as [run], its fixtures drawn by [fixtures].
  const StagedLevel(this.level, this.loaded, this.run, this.fixtures);

  /// The document.
  final Level level;

  /// The level as the loader built it.
  final LoadedLevel loaded;

  /// The runner, the simulation and what the level spawned.
  final PlatformerStaged run;

  /// Coins, checkpoints, hazards and lamps, as nodes in the scene.
  final FixtureVisuals fixtures;

  /// How many coins the level has.
  int get coins => level.entities
      .where((EntityDef it) => it.type == PlatformerEntities.collectible)
      .length;
}

/// Reads [asset] and stages a platformer run in it on [device].
Future<RunStatus<StagedLevel>> openLevel(
  GraphicsDevice device, {
  required InputState input,
  required String asset,
}) async {
  try {
    final level = await loadDressedLevel(asset);
    final kinds = gameRegistry();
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
    return RunPlaying<StagedLevel>(
      asset,
      StagedLevel(level, loaded, run, fixtures),
    );
  } on Object catch (error) {
    return RunFailed<StagedLevel>(asset, error);
  }
}

/// The flood of [level]: the water stands at the tower's floor and stops
/// just under the exit. Alone it starts six seconds into the run, time to
/// look round and find the stair; in a room, five after the host's start.
FloodRule floodRuleOf(Level level, {required bool inRoom}) {
  final exit = level.entities.firstWhere(
    (EntityDef it) => it.type == EntityTypes.exit,
  );
  final size = exit.vector('size') ?? Vector3.all(3.0);
  final exitFloor = exit.position.y - size.y / 2;
  return FloodRule(
    base: 0.2,
    top: exitFloor - 0.4,
    // Faster than the 0.35 first planned: the tower is climbed in under
    // thirty seconds, and the water has to be felt on the way up.
    risePerSecond: 0.5,
    delay: inRoom ? 5.0 : 6.0,
  );
}


/// Whether the next run is taped: T asks for it and starts the run again.
bool _tapeNextRun = false;


/// [GameScreen], started again from nothing whenever it asks: a new key is a
/// new state, so the level, the runner, the coins and the clock are all new.
class RestartableGame extends StatefulWidget {
  /// The game [player] plays, restartable, in [crowd]'s room when given.
  const RestartableGame({super.key, required this.player, this.crowd});

  /// Who plays.
  final Player player;

  /// The room, when the player is in one.
  final Crowd? crowd;

  @override
  State<RestartableGame> createState() => _RestartableGameState();
}

class _RestartableGameState extends State<RestartableGame> {
  int _round = 0;
  int? _startsAt;
  bool _watching = false;

  @override
  void initState() {
    super.initState();
    widget.crowd
      ?..onStart = _onStart
      ..open();
  }

  /// The host started a round: everybody to the start, with a countdown to
  /// the same moment; a latecomer watches this one.
  void _onStart(Start start) {
    final at = widget.crowd!.clock.toLocal(start.at);
    setState(() {
      _startsAt = at;
      _watching = DateTime.now().millisecondsSinceEpoch - at > 1000;
      _round++;
    });
  }

  @override
  void dispose() {
    widget.crowd?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GameScreen(
    key: ValueKey<int>(_round),
    player: widget.player,
    crowd: widget.crowd,
    startsAt: _startsAt,
    watching: _watching,
    onRestart: () => setState(() {
      _round++;
      _startsAt = null;
      _watching = false;
    }),
  );
}

/// The game's one screen.
class GameScreen extends StatefulWidget {
  /// The screen for [player]; it loads [levelAsset] itself.
  const GameScreen({
    super.key,
    required this.player,
    this.onRestart,
    this.crowd,
    this.startsAt,
    this.watching = false,
  });

  /// The room, or null alone.
  final Crowd? crowd;

  /// When the round starts by this clock; null starts at once.
  final int? startsAt;

  /// Whether this round is only watched: it was under way on arrival.
  final bool watching;

  /// Who plays.
  final Player player;

  /// Called for R and for "again": the run starts again from the start.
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

  /// The finish, once there is one: the time and the coins.
  final ValueNotifier<({double seconds, int coins})?> _finish =
      ValueNotifier<({double seconds, int coins})?>(null);

  /// Whether the touch controls are up: a phone, or a finger seen.
  late bool _touch = touchFirst();

  CrowdAvatars? _avatars;
  LevelElements? _elements;
  TapeRecorder? _recording;
  FloodRule? _flood;
  final FloodWatch _watch = FloodWatch();
  double _water = 0.0;
  double _orbit = 0.0;
  bool _drowned = false;
  final ValueNotifier<String?> _drownedSays = ValueNotifier<String?>(null);
  Size _view = Size.zero;
  List<({String name, Offset at})> _labels = const <({String name, Offset at})>[];
  final ValueNotifier<int> _labelsMoved = ValueNotifier<int>(0);
  bool _started = false;
  bool _reported = false;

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
  int? _dragger;
  Offset? _dragged;

  Future<void> _created(Flutter3dEngine engine) async {
    _juice.attach(engine);
    final status = await openLevel(
      engine.device,
      input: _input,
      asset: levelAsset,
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
      _flood = floodRuleOf(level.level, inRoom: widget.startsAt != null);
      if (_tapeNextRun) {
        _tapeNextRun = false;
        _recording = TapeRecorder(levelAsset);
        debugPrint('tape: recording; T again to stop');
      }
      engine.scene = level.loaded.scene;
      // In a room the run waits for the host's start; a latecomer watches.
      if (widget.startsAt == null) _platformer.simulation = level.run.sim;
      if (widget.crowd case final Crowd crowd) {
        _avatars = CrowdAvatars(
          crowd,
          level.loaded.scene,
          engine.device,
          runner.body.halfExtents * 2.0,
        );
      }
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
          'flood.aim',
          LoopPhase.input,
          (LoopContext _) => level.run.sim.cameraYaw = _follow!.yaw,
        )
        ..addSystem('flood.camera', LoopPhase.camera, _frameCamera)
        ..addSystem(
          'flood.juice',
          LoopPhase.animate,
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
        ..addSystem('flood.flood', LoopPhase.animate, _frameFlood)
        ..addSystem('flood.scene', LoopPhase.render, _frameScene)
        ..addSystem('flood.hud', LoopPhase.ui, _frameHud)
        ..addSystem('flood.crowd', LoopPhase.ui, _frameCrowd);
    }
    _status.value = status;
  }

  void _frameCamera(LoopContext frame) {
    final level = _level;
    final camera = _follow;
    final node = _runnerNode;
    if (level == null || camera == null || node == null) return;
    if (_drowned) {
      // Out: the camera circles the tower above the water.
      _orbit += frame.dt * 0.3;
      _eye
        ..setPosition(
          math.sin(_orbit) * 4.0,
          _water + 7.0,
          math.cos(_orbit) * 4.0,
        )
        ..lookAt(Vector3(0.0, _water + 2.0, 0.0));
      return;
    }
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

  /// The flood, once a frame: the water where the rule says for this moment
  /// of the round, the fires under it out, and the runner out after a second
  /// and a half with the head under.
  void _frameFlood(LoopContext frame) {
    final rule = _flood;
    final level = _level;
    if (rule == null || level == null) return;
    final startsAt = widget.startsAt;
    final seconds = startsAt == null
        ? level.run.sim.elapsedSeconds
        : (DateTime.now().millisecondsSinceEpoch - startsAt) / 1000.0;
    _water = rule.levelAt(seconds);
    final elements = _elements;
    if (elements != null) {
      elements.setLevel(_water);
      for (final (i, fire) in elements.fires.indexed) {
        if (elements.burning(i) && _water > fire.y) elements.putOut(i);
      }
    }
    final run = level.run;
    if (_drowned || widget.watching || run.sim.state == RunState.finished) {
      return;
    }
    if (startsAt != null && !_started) return;
    final body = run.runner.body;
    final y = body.position.y;
    final half = body.halfExtents.y;
    if (!_watch.watch(feet: y - half, head: y + half, water: _water, dt: frame.dt)) {
      return;
    }
    _drowned = true;
    _platformer.simulation = null;
    final height = _watch.highest.toStringAsFixed(1);
    _drownedSays.value = 'Вы утонули на высоте $height м';
    widget.crowd?.report(
      Res(
        round: widget.crowd?.start?.round ?? 0,
        height: _watch.highest,
        coins: run.runner.purse['coin'],
        out: true,
        name: widget.player.name,
      ),
    );
  }

  void _frameScene(LoopContext frame) {
    _elapsed += frame.dt;
    _level?.fixtures.sync(_elapsed);
  }

  void _frameHud(LoopContext _) {
    final run = _level?.run;
    if (run == null) return;
    final coins = run.runner.purse['coin'];
    final seconds = run.sim.elapsedSeconds;
    final time = seconds.toStringAsFixed(1);
    _hud.value = _flood == null
        ? 'монеты $coins из ${_level?.coins ?? 0} · $time с'
        // From the feet, as the card at the end counts it.
        : 'высота ${(run.runner.position.y - run.runner.body.halfExtents.y).toStringAsFixed(1)} м · '
              'вода ${_water.toStringAsFixed(1)} м · $time с';
    if (run.sim.state == RunState.finished && _finish.value == null) {
      _finish.value = (seconds: seconds, coins: coins);
    }
  }

  /// Once a frame in a room: the start when it comes, where this player is,
  /// the result once, and the others drawn where they are.
  void _frameCrowd(LoopContext _) {
    final level = _level;
    final crowd = widget.crowd;
    if (level == null || crowd == null) return;
    final run = level.run;
    final startsAt = widget.startsAt;
    if (startsAt != null &&
        !_started &&
        !widget.watching &&
        DateTime.now().millisecondsSinceEpoch >= startsAt) {
      _started = true;
      _platformer.simulation = run.sim;
    }
    final finished = run.sim.state == RunState.finished;
    crowd.tick(
      run.runner.position,
      run.runner.yaw,
      _drowned
          ? RunStand.out
          : finished
          ? RunStand.finished
          : RunStand.running,
    );
    if (finished && !_reported && !widget.watching) {
      _reported = true;
      crowd.report(
        Res(
          round: crowd.start?.round ?? 0,
          time: run.sim.elapsedSeconds,
          height: run.runner.position.y,
          coins: run.runner.purse['coin'],
          name: widget.player.name,
        ),
      );
    }
    final avatars = _avatars;
    if (avatars == null) return;
    avatars.frame();
    _labels = avatars.labels(_eye, _view);
    _labelsMoved.value++;
  }

  /// This player's place in the room's table, or null alone.
  String? _place() {
    final rows = widget.crowd?.table();
    if (rows == null) return null;
    final at = rows.indexWhere((RoomRow row) => row.me);
    return at < 0 ? null : 'место ${at + 1} из ${rows.length}';
  }

  /// R starts the run again; everything else is the keyboard's.
  KeyEventResult _onKey(KeyEvent event) {
    if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.keyR) {
      widget.onRestart?.call();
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
  /// tape-flood.json — for test/tapes/.
  void _tapeKey() {
    final recording = _recording;
    if (recording == null) {
      _tapeNextRun = true;
      widget.onRestart?.call();
      return;
    }
    _recording = null;
    final text = recording.tape().encode();
    const name = 'tape-flood.json';
    debugPrint('tape: ${recording.length} steps, kept as $name');
    debugPrint(text);
    defaultStorage('splash_run').write(name, text).ignore();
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
    _keys.close().ignore();
    _level?.fixtures.dispose();
    _elements?.dispose();
    _status.dispose();
    _hud.dispose();
    _finish.dispose();
    _labelsMoved.dispose();
    _drownedSays.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _juice.readMotion(context);
    _view = MediaQuery.sizeOf(context);
    final upright =
        _touch && MediaQuery.orientationOf(context) == Orientation.portrait;
    return Scaffold(
      backgroundColor: const Color(0xFF14161A),
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Listener(
            onPointerDown: _down,
            onPointerMove: _move,
            onPointerUp: _up,
            onPointerCancel: _up,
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
          if (widget.crowd case final Crowd crowd) ...<Widget>[
            IgnorePointer(
              child: CustomPaint(
                painter: NamesPainter(() => _labels, repaint: _labelsMoved),
              ),
            ),
            RoomBadge(crowd: crowd),
            if (crowd.host)
              HostPanel(crowd: crowd)
            else
              Align(
                alignment: Alignment.topRight,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: RoomTable(crowd: crowd),
                ),
              ),
            if (widget.startsAt case final int at when !widget.watching)
              Countdown(startsAt: at),
            if (widget.watching)
              const Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Раунд уже идёт: вы смотрите, играете со следующего старта',
                    style: TextStyle(color: Color(0xFFF2E9D0), fontSize: 18),
                  ),
                ),
              ),
          ],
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
                    place: _place(),
                  ),
                },
          ),
          ValueListenableBuilder<String?>(
            valueListenable: _drownedSays,
            builder: (_, String? says, _) => switch (says) {
              null => const SizedBox.shrink(),
              final String says => FinishCard(
                title: says,
                seconds: _level?.run.sim.elapsedSeconds ?? 0.0,
                coins: _level?.run.runner.purse['coin'] ?? 0,
                coinsInLevel: _level?.coins ?? 0,
                again: () => widget.onRestart?.call(),
                place: _place(),
              ),
            },
          ),
          if (upright) const RotateHint(),
        ],
      ),
    );
  }
}
