/// A run's input, step by step: what was held and which way the camera
/// looked, with where the runner was every half second, so a replay can say
/// the step at which it went another way.
///
/// Recorded in the game with T (start, and again to stop), played back by
/// the tests with no device. Plain Dart: the genre's input and nothing that
/// draws.
library;

import 'dart:convert';

import 'package:flutter3d_game_platformer/flutter3d_game_platformer.dart';
import 'package:flutter3d_sim/flutter3d_sim.dart';
import 'package:vector_math/vector_math.dart';

/// The actions a tape keeps, by bit.
const List<GameAction> tapeActions = <GameAction>[
  GameAction.moveForward,
  GameAction.moveBack,
  GameAction.sprint,
  GameAction.moveLeft,
  GameAction.moveRight,
  GameAction.jump,
  PlatformerActions.dash,
];

/// How often a tape writes down where the runner is, in steps.
const int tapeCheckEvery = 30;

/// One step of a tape: the held actions as bits of [tapeActions], and the
/// camera's yaw.
typedef TapeStep = ({int held, double yaw});

/// A recorded run of [level]: [steps] of input and [checks], where the runner
/// was after every [tapeCheckEvery]th step.
final class Tape {
  /// A tape of [steps] on [level] with [checks].
  const Tape({required this.level, required this.steps, required this.checks});

  /// [text] read back.
  factory Tape.decode(String text) {
    final json = jsonDecode(text) as Map<String, Object?>;
    final steps = <TapeStep>[
      for (final run in json['runs']! as List<Object?>)
        if (run case [final num n, final num held, final num yaw])
          for (var i = 0; i < n; i++) (held: held.toInt(), yaw: yaw.toDouble()),
    ];
    final checks = <Vector3>[
      for (final at in json['checks']! as List<Object?>)
        if (at case [final num x, final num y, final num z])
          Vector3(x.toDouble(), y.toDouble(), z.toDouble()),
    ];
    return Tape(level: json['level']! as String, steps: steps, checks: checks);
  }

  /// The level's asset path.
  final String level;

  /// The input, one entry a step.
  final List<TapeStep> steps;

  /// Where the runner was after steps tapeCheckEvery, 2 × tapeCheckEvery, …
  final List<Vector3> checks;

  /// The tape as text: steps as runs of [count, held, yaw].
  String encode() {
    final runs = <List<num>>[];
    for (final step in steps) {
      final last = runs.isEmpty ? null : runs.last;
      if (last != null && last[1] == step.held && last[2] == step.yaw) {
        last[0] = last[0] + 1;
      } else {
        runs.add(<num>[1, step.held, step.yaw]);
      }
    }
    return const JsonEncoder.withIndent(null).convert(<String, Object?>{
      'level': level,
      'runs': runs,
      'checks': <List<double>>[
        for (final at in checks)
          <double>[_mm(at.x), _mm(at.y), _mm(at.z)],
      ],
    });
  }

  static double _mm(double v) => (v * 1000).roundToDouble() / 1000;
}

/// Writes a tape as the run goes: call [step] after every simulation step.
final class TapeRecorder {
  /// A recorder for [level].
  TapeRecorder(this.level);

  /// The level being recorded.
  final String level;

  final List<TapeStep> _steps = <TapeStep>[];
  final List<Vector3> _checks = <Vector3>[];

  /// How many steps so far.
  int get length => _steps.length;

  /// One step: what [input] held, the camera at [yaw], the runner at [at].
  void step(InputState input, double yaw, Vector3 at) {
    var held = 0;
    for (final (bit, action) in tapeActions.indexed) {
      if (input.held(action)) held |= 1 << bit;
    }
    _steps.add((held: held, yaw: (yaw * 10000).roundToDouble() / 10000));
    if (_steps.length % tapeCheckEvery == 0) _checks.add(at.clone());
  }

  /// The tape so far.
  Tape tape() => Tape(level: level, steps: List<TapeStep>.of(_steps), checks: List<Vector3>.of(_checks));
}

/// Plays a tape into an input, pressing and releasing on the edges as a
/// keyboard does.
final class TapePlayer {
  /// [tape] played into [input].
  TapePlayer(this.tape, this.input);

  /// What is played.
  final Tape tape;

  /// Where it goes.
  final InputState input;

  int _at = 0;
  int _held = 0;

  /// The step about to be played.
  int get at => _at;

  /// Whether every step has been played.
  bool get done => _at >= tape.steps.length;

  /// Before a simulation step: begins the input's step and presses and
  /// releases what changed. Answers the camera's yaw for the step.
  double begin() {
    input.beginStep();
    final step = tape.steps[_at];
    for (final (bit, action) in tapeActions.indexed) {
      final want = step.held & (1 << bit) != 0;
      final was = _held & (1 << bit) != 0;
      if (want && !was) input.press(action);
      if (!want && was) input.release(action);
    }
    _held = step.held;
    return step.yaw;
  }

  /// After the step: ends the input's step. Answers the check due now, if
  /// one is, for the caller to compare the runner with.
  Vector3? end() {
    input.endStep();
    _at++;
    if (_at % tapeCheckEvery != 0) return null;
    final index = _at ~/ tapeCheckEvery - 1;
    return index < tape.checks.length ? tape.checks[index] : null;
  }
}
