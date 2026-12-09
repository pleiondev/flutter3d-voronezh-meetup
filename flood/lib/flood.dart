/// The rule of the flood, with no Flutter and no engine in it: how high the
/// water stands at a moment of the round, who has been under it too long, and
/// how the round's results are ordered.
///
/// The water's height is a function of time since the round's start, the
/// same on every client by construction; nothing here is simulated.
library;

import 'dart:math' as math;

/// How the water rises: it stands at [base] for [delay] seconds after the
/// start, then climbs [risePerSecond] metres a second up to [top].
final class FloodRule {
  /// The water of one round.
  const FloodRule({
    required this.base,
    required this.top,
    this.risePerSecond = 0.35,
    this.delay = 5.0,
  }) : assert(top >= base, 'water rises, it does not fall');

  /// Where the water stands before it starts to rise, in metres.
  final double base;

  /// Where it stops: just under the exit.
  final double top;

  /// How fast it climbs, metres a second.
  final double risePerSecond;

  /// How long it waits after the start, in seconds.
  final double delay;

  /// The water's height [seconds] after the round's start.
  double levelAt(double seconds) {
    if (seconds <= delay) return base;
    return math.min(top, base + (seconds - delay) * risePerSecond);
  }

  /// Whether the water has reached [top] by [seconds].
  bool isFullAt(double seconds) => levelAt(seconds) >= top;

  /// When the water reaches [height]: the moment a fire there goes out.
  double reaches(double height) {
    if (height <= base) return 0.0;
    return delay + (height - base) / risePerSecond;
  }
}

/// One player against the water: how long the head has been under, the
/// highest the feet have been, and whether that is the end of it.
final class FloodWatch {
  /// A watch that calls a player drowned after [drownAfter] seconds under.
  FloodWatch({this.drownAfter = 1.5});

  /// How long a head may stay under, in seconds.
  final double drownAfter;

  double _under = 0.0;
  double _highest = double.negativeInfinity;
  bool _drowned = false;

  /// The highest the feet have been this round.
  double get highest => _highest;

  /// How long the head has been under, without coming up.
  double get under => _under;

  /// Whether the player is out.
  bool get drowned => _drowned;

  /// One step of [dt] seconds with the feet at [feet], the head at [head]
  /// and the water at [water]. True on the one step the player drowns.
  bool watch({
    required double feet,
    required double head,
    required double water,
    required double dt,
  }) {
    if (_drowned) return false;
    _highest = math.max(_highest, feet);
    _under = head < water ? _under + dt : 0.0;
    if (_under < drownAfter) return false;
    _drowned = true;
    return true;
  }
}

/// A player's result in a flood round.
final class FloodResult {
  /// [name] reached [height]; [seconds] is the time to the exit for one who
  /// got there, null for one who did not.
  const FloodResult({required this.name, required this.height, this.seconds});

  /// Who.
  final String name;

  /// The highest the player got, in metres.
  final double height;

  /// The time to the exit, or null.
  final double? seconds;

  /// Whether the player reached the exit.
  bool get finished => seconds != null;

  /// Finishers first, fastest first; then the rest, highest first.
  static int compare(FloodResult a, FloodResult b) {
    final at = a.seconds;
    final bt = b.seconds;
    if (at != null && bt != null) return at.compareTo(bt);
    if (at != null) return -1;
    if (bt != null) return 1;
    return b.height.compareTo(a.height);
  }
}
