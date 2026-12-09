import 'dart:convert';

import 'package:flame/components.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter3d/flutter3d.dart' show Registration;

import 'game.dart';

/// Записанный ввод партии: отклонение стика на каждом шаге, сжатое в
/// отрезки одинаковых значений. Зерно — часть ленты.
final class Tape {
  const Tape({required this.seed, required this.moves});

  factory Tape.fromJson(Map<String, Object?> json) => Tape(
    seed: json['seed']! as int,
    moves: <(int, double, double)>[
      for (final move in json['moves']! as List<Object?>)
        if (move case [final int count, final num x, final num y])
          (count, x.toDouble(), y.toDouble()),
    ],
  );

  final int seed;

  /// (сколько шагов, x, y): x вправо, y вперёд, как `InputState.moveAxis`.
  final List<(int, double, double)> moves;

  int get steps => moves.fold(0, (sum, move) => sum + move.$1);

  /// Отклонение на шаге [step] по порядку; после конца ленты — ноль.
  Vector2 at(int step) {
    var left = step;
    for (final (count, x, y) in moves) {
      if (left < count) return Vector2(x, y);
      left -= count;
    }
    return Vector2.zero();
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'seed': seed,
    'moves': <Object?>[
      for (final (count, x, y) in moves) <Object?>[count, x, y],
    ],
  };

  /// Лента из отклонений по шагам, округлённых до тысячных.
  static Tape record(int seed, Iterable<Vector2> axes) => Tape(
    seed: seed,
    moves: axes.fold(<(int, double, double)>[], (moves, axis) {
      final x = (axis.x * 1000).round() / 1000;
      final y = (axis.y * 1000).round() / 1000;
      final last = moves.isEmpty ? null : moves.last;
      if (last != null && last.$2 == x && last.$3 == y) {
        moves.last = (last.$1 + 1, x, y);
      } else {
        moves.add((1, x, y));
      }
      return moves;
    }),
  );
}

/// Отладочная запись: F8 начинает, второе F8 кладёт ленту в буфер обмена.
/// Пишет то, что прочтёт шаг, до шага.
final class TapeRecorder extends Component
    with HasGameReference<EmberKeeperGame> {
  final List<Vector2> _axes = <Vector2>[];
  Registration? _listening;

  bool get recording => _listening != null;

  void toggle() {
    final listening = _listening;
    if (listening == null) {
      _axes.clear();
      _listening = game.beforeEachStep(() => _axes.add(game.input.moveAxis));
      return;
    }
    listening.cancel();
    _listening = null;
    final tape = jsonEncode(Tape.record(game.seed, _axes).toJson());
    Clipboard.setData(ClipboardData(text: tape));
  }
}

/// Ведёт хранителя по ленте: перед каждым шагом ставит её отклонение
/// туда, куда пишет стик.
final class TapePlayer extends Component
    with HasGameReference<EmberKeeperGame> {
  TapePlayer(this.tape);

  final Tape tape;
  int step = 0;
  Registration? _listening;

  @override
  void onMount() {
    super.onMount();
    _listening = game.beforeEachStep(() {
      final axis = tape.at(step++);
      game.input.setStickAxis(axis.x, axis.y);
    });
  }

  @override
  void onRemove() {
    _listening?.cancel();
    super.onRemove();
  }
}
