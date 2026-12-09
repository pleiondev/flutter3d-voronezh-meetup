/// «Лови шары»: игра Flame, нарисованная flutter3d. Flame сверху,
/// flutter3d снизу, один игровой цикл на двоих.
library;

import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/events.dart' show KeyboardEvents;
import 'package:flame/game.dart';
import 'package:flame_flutter3d/flame_flutter3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter3d/flutter3d.dart';
import 'package:material_ui/material_ui.dart';

import 'looks.dart';

void main() => runApp(const ArcadeApp());

class ArcadeApp extends StatelessWidget {
  const ArcadeApp({super.key});

  @override
  Widget build(BuildContext context) => const MaterialApp(
    title: 'ember_keeper',
    debugShowCheckedModeBanner: false,
    home: ArcadeScreen(),
  );
}

class ArcadeScreen extends StatefulWidget {
  const ArcadeScreen({super.key});

  @override
  State<ArcadeScreen> createState() => _ArcadeScreenState();
}

class _ArcadeScreenState extends State<ArcadeScreen> {
  // Одна игра на весь экран: созданная в build, она начиналась бы заново.
  final ArcadeGame _game = ArcadeGame();

  @override
  Widget build(BuildContext context) => Scaffold(
    // Listener ничего не отнимает у Flame: тот сверху и слышит каждый палец.
    body: Listener(
      onPointerDown: (PointerDownEvent e) => _game.aimAt(e.localPosition),
      onPointerMove: (PointerMoveEvent e) => _game.aimAt(e.localPosition),
      child: Flutter3dFlameWidget(game: _game),
    ),
  );
}

/// Игра. Мир у неё свой: [onOpen3d] строит его на устройстве виджета,
/// а [update] Flame его играет.
class ArcadeGame extends FlameGame with HasFlutter3d, KeyboardEvents {
  /// [seed] решает, где падают шары: тест видит ту же игру дважды.
  ArcadeGame({int seed = 1}) : _random = math.Random(seed);

  /// (x, y) Flame — это (x, -y, 0) сцены: задник лицом к камере, в метрах.
  static final BridgePlane plane = BridgePlane.backdrop();

  /// Где бегает ловец и докуда, в метрах.
  static const double catcherY = 3.0;
  static const double halfWidth = 4.0;

  late final Object3dComponent _catcher;
  final TextComponent hud = TextComponent(
    text: 'Catch the orbs',
    position: Vector2(16.0, 16.0),
  );
  int score = 0;
  int missed = 0;

  /// -1, 0 или 1 от стрелок.
  double _steer = 0.0;

  final math.Random _random;
  late final OrbLook _orbLook;
  final List<Object3dComponent> orbs = <Object3dComponent>[];
  double _untilNext = 0.0;

  /// Куда палец или мышь просили ловца, в метрах.
  double? _aim;

  @override
  CameraNode createCamera3d() => CameraNode(name: 'eye')
    ..setPosition(0.0, 0.0, 10.0)
    ..lookAt(Vector3.zero());

  @override
  void onOpen3d() {
    clearColor = LinearColor.fromSrgb(0.04, 0.05, 0.09);
    scene.add(arcadeLight());
    // Компонент Flame, нарисованный в 3D: Flame двигает, мост переносит в сцену.
    _catcher = Object3dComponent(
      node: catcherNode(device),
      scene: scene,
      plane: plane,
      direction: SyncDirection.flameToScene,
      position: Vector2(0.0, catcherY),
    );
    addAll(<Component>[_catcher, hud]);
    _orbLook = OrbLook(device);
  }

  /// Ловец идёт под точку [screen] холста игры.
  void aimAt(Offset screen) {
    if (!has3d) return;
    _aim = projector.onPlane(Vector2(screen.dx, screen.dy), plane)?.x;
  }

  @override
  void update(double dt) {
    if (has3d && isLoaded) _play(dt);
    super.update(dt);
  }

  void _play(double dt) {
    final x = _catcher.position.x;
    final want = _aim ?? x + _steer;
    final step = (want - x).clamp(-8.0 * dt, 8.0 * dt);
    _catcher.position.x = (x + step).clamp(-halfWidth, halfWidth);

    _untilNext -= dt;
    if (_untilNext <= 0.0) {
      _untilNext = 0.9;
      final orb = Object3dComponent(
        node: _orbLook.node(),
        scene: scene,
        plane: plane,
        direction: SyncDirection.flameToScene,
        position: Vector2((_random.nextDouble() * 2.0 - 1.0) * 3.5, -4.5),
      );
      orbs.add(orb);
      add(orb);
    }
    // Чем больше счёт, тем быстрее падают.
    final fall = (3.0 + 0.1 * score) * dt;
    for (final orb in List<Object3dComponent>.of(orbs)) {
      orb.position.y += fall;
      final caught =
          (orb.position.y - catcherY).abs() <= 0.3 &&
          (orb.position.x - _catcher.position.x).abs() < 1.0;
      if (caught) score++;
      if (caught || orb.position.y > catcherY + 1.5) {
        if (!caught) missed++;
        orbs.remove(orb);
        orb.removeFromParent();
      }
    }
    hud.text = 'Score $score    Missed $missed';
  }

  @override
  KeyEventResult onKeyEvent(
    KeyEvent event,
    Set<LogicalKeyboardKey> keysPressed,
  ) {
    final left = keysPressed.contains(LogicalKeyboardKey.arrowLeft);
    final right = keysPressed.contains(LogicalKeyboardKey.arrowRight);
    _steer = (right ? 1.0 : 0.0) - (left ? 1.0 : 0.0);
    if (_steer != 0.0) _aim = null;
    return KeyEventResult.handled;
  }
}
