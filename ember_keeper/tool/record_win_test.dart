/// Пишет ленты для test/playthrough_test.dart:
///
///     flutter test tool/record_win_test.dart
///
/// Победу проходит автопилот, его отклонения по шагам и есть лента; затем
/// лента проигрывается заново, и шаг победы берётся из проигрыша.
library;

import 'dart:convert';
import 'dart:io';

import 'package:ember_keeper/game.dart';
import 'package:ember_keeper/pilot.dart';
import 'package:ember_keeper/tape.dart';
import 'package:flutter3d/flutter3d.dart' show Vector2;
import 'package:flutter_test/flutter_test.dart';

import '../test/support.dart';

void main() {
  test('record the winning and the losing tape', () async {
    final game = await openGame();
    final axes = <Vector2>[];
    while (game.playing) {
      final axis = Pilot.steer(game);
      axes.add(axis);
      game.input.setStickAxis(axis.x, axis.y);
      runSteps(game, 1);
    }
    expect(game.phase, Phase.won);
    final win = Tape.record(game.seed, axes);
    final replay = await play(win);
    expect(replay.phase, Phase.won);
    // С переводом строки в конце: лента — текстовый файл, как любой в репозитории.
    File('test/tapes/win.json').writeAsStringSync(
      '${const JsonEncoder.withIndent(' ').convert(<String, Object?>{
        ...win.toJson(),
        'ends': 'won',
        'endsAtStep': replay.stepCount,
      })}\n',
    );
    const lose = Tape(
      seed: 1,
      moves: <(int, double, double)>[(90 * 60 + 60, 0, 0)],
    );
    final lost = await play(lose);
    expect(lost.phase, Phase.lost);
    File('test/tapes/lose.json').writeAsStringSync(
      '${const JsonEncoder.withIndent(' ').convert(<String, Object?>{
        ...lose.toJson(),
        'ends': 'lost',
        'endsAtStep': lost.stepCount,
      })}\n',
    );
  });
}
