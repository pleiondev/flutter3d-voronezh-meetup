import 'package:flame/components.dart';
import 'package:flutter3d/flutter3d.dart' show Registration;

import 'brazier.dart';
import 'game.dart';
import 'keeper.dart';

/// Автопилот для видео и для записи ленты победы: к ближайшему угольку,
/// а с полными руками (или когда угольков нет) — к ближайшей холодной
/// жаровне. Пишет туда же, куда стик, перед каждым шагом.
final class Pilot extends Component with HasGameReference<EmberKeeperGame> {
  /// Зажигает не больше [braziers] жаровен: с тремя пилот дожидается ночи
  /// и огоньков.
  Pilot({this.braziers = EmberKeeperGame.braziers});

  final int braziers;
  Registration? _listening;

  @override
  void onMount() {
    super.onMount();
    _listening = game.beforeEachStep(() {
      final axis = steer(game, braziers: braziers);
      game.input.setStickAxis(axis.x, axis.y);
    });
  }

  @override
  void onRemove() {
    _listening?.cancel();
    super.onRemove();
  }

  /// Куда вести хранителя сейчас: x вправо, y вперёд, длиной не больше 1.
  static Vector2 steer(
    EmberKeeperGame game, {
    int braziers = EmberKeeperGame.braziers,
  }) {
    if (!game.playing) return Vector2.zero();
    final keeper = game.keeper;
    final at = keeper.position;
    final embers = game.embers.embers;
    final cold = game.litBraziers >= braziers
        ? const <Brazier>[]
        : game.braziers3d.where((b) => !b.lit);
    final toBrazier =
        keeper.carried == Keeper.hands ||
        (keeper.carried > 0 && embers.isEmpty);
    final targets = <Vector2>[
      if (toBrazier)
        for (final b in cold) b.position
      else
        for (final e in embers) e.position,
    ];
    // С полными руками и без цели — стоять и ждать огоньков.
    if (targets.isEmpty || (keeper.carried == Keeper.hands && cold.isEmpty)) {
      return Vector2.zero();
    }
    final goal = targets.reduce(
      (a, b) => a.distanceTo(at) <= b.distanceTo(at) ? a : b,
    );
    final toward = goal - at;
    if (toward.length < 0.05) return Vector2.zero();
    toward.normalize();
    return Vector2(toward.x, -toward.y);
  }
}
