/// What the players of one room say to each other, as JSON objects whose
/// field t is the kind, and how a client reads the host's clock.
///
/// No network here: crowd.dart sends and hears these, a test reads them.
library;

import 'dart:convert';
import 'dart:math' as math;

/// How a player's run stands, as pos.s says it.
enum RunStand {
  /// Still going.
  running,

  /// Reached the exit.
  finished,

  /// Out of the round.
  out,
}

/// One message between the players of a room.
sealed class Message {
  const Message();

  /// The message's JSON object.
  Map<String, Object?> toJson();

  /// The message as text on the wire.
  String encode() => jsonEncode(toJson());

  /// Whether it must arrive: everything but positions and pings.
  bool get reliable => true;

  /// [text] read back, or null for anything this version does not know.
  static Message? decode(String text) {
    try {
      return fromJson(jsonDecode(text));
    } on FormatException {
      return null;
    }
  }

  /// [json] read back, or null.
  static Message? fromJson(Object? json) => switch (json) {
    {'t': 'pos', 'x': final num x, 'y': final num y, 'z': final num z} =>
      Pos(
        x.toDouble(),
        y.toDouble(),
        z.toDouble(),
        yaw: (json['yaw'] as num? ?? 0).toDouble(),
        stand: RunStand.values[((json['s'] as num?) ?? 0).toInt().clamp(0, 2)],
      ),
    {'t': 'hi', 'name': final String name} => Hi(
      name,
      color: (json['color'] as num? ?? 0).toInt(),
      host: json['host'] == true,
      token: json['token'] as String?,
    ),
    {'t': 'start', 'round': final num round, 'at': final num at} =>
      Start(round.toInt(), at.toInt()),
    {'t': 'res', 'round': final num round} => Res(
      round: round.toInt(),
      time: (json['time'] as num?)?.toDouble(),
      height: (json['height'] as num? ?? 0).toDouble(),
      coins: (json['coins'] as num? ?? 0).toInt(),
      out: json['out'] == true,
      name: json['name'] as String? ?? '',
    ),
    {'t': 'ping', 'c': final num c} => Ping(c.toInt()),
    {'t': 'pong', 'c': final num c, 'h': final num h} => Pong(
      c.toInt(),
      h.toInt(),
      to: (json['to'] as num?)?.toInt(),
    ),
    _ => null,
  };
}

/// Where a player is, twenty times a second. Unreliable: the next one is
/// already on its way.
final class Pos extends Message {
  /// At ([x], [y], [z]) facing [yaw], running as [stand].
  const Pos(this.x, this.y, this.z, {this.yaw = 0.0, this.stand = RunStand.running});

  /// The body's centre.
  final double x, y, z;

  /// Which way it faces, radians.
  final double yaw;

  /// How the run stands.
  final RunStand stand;

  @override
  bool get reliable => false;

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    't': 'pos',
    'x': _short(x),
    'y': _short(y),
    'z': _short(z),
    'yaw': _short(yaw),
    's': stand.index,
  };
}

/// Who a player is: on joining and every five seconds.
final class Hi extends Message {
  /// [name] in [color] (0xRRGGBB); [host] for the host's page.
  const Hi(this.name, {this.color = 0, this.host = false, this.token});

  /// The name over the player's head.
  final String name;

  /// The figure's colour.
  final int color;

  /// Whether this is the host, whose start the room follows.
  final bool host;

  /// The token of a name taken on /join/ (registration.dart): the relay
  /// writes that name and colour over these and drops the token, so
  /// nobody else hears it.
  final String? token;

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    't': 'hi',
    'name': name,
    'color': color,
    if (host) 'host': true,
    'token': ?token,
  };
}

/// The host's go: [round] starts at [at], milliseconds of the host's clock.
final class Start extends Message {
  /// The start of [round] at [at] on the host's clock.
  const Start(this.round, this.at);

  /// Which round.
  final int round;

  /// When, in milliseconds since the epoch, by the host's clock.
  final int at;

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    't': 'start',
    'round': round,
    'at': at,
  };
}

/// A player's result: sent once at the finish or the end, and again every
/// five seconds until the round is over.
final class Res extends Message {
  /// What [name] did in [round].
  const Res({
    required this.round,
    required this.height,
    required this.coins,
    this.time,
    this.out = false,
    this.name = '',
  });

  /// Which round.
  final int round;

  /// Seconds to the exit, or null for one who did not get there.
  final double? time;

  /// The highest the player got.
  final double height;

  /// Coins collected.
  final int coins;

  /// Whether the player is out of the round.
  final bool out;

  /// Who, as Hi said.
  final String name;

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    't': 'res',
    'round': round,
    'time': ?time,
    'height': _short(height),
    'coins': coins,
    'out': out,
    'name': name,
  };
}

/// A player asks the host the time: [c] is the asker's clock.
final class Ping extends Message {
  /// Sent at [c] by the sender's clock.
  const Ping(this.c);

  /// The sender's clock, milliseconds.
  final int c;

  @override
  bool get reliable => false;

  @override
  Map<String, Object?> toJson() => <String, Object?>{'t': 'ping', 'c': c};
}

/// The host's answer: [c] echoed, [h] the host's clock when it answered.
final class Pong extends Message {
  /// The answer to a ping sent at [c], given at [h], for slot [to].
  const Pong(this.c, this.h, {this.to});

  /// The asker's clock, echoed.
  final int c;

  /// The host's clock.
  final int h;

  /// The slot that asked; everybody hears the answer, only it reads it.
  final int? to;

  @override
  bool get reliable => false;

  @override
  Map<String, Object?> toJson() => <String, Object?>{
    't': 'pong',
    'c': c,
    'h': h,
    'to': ?to,
  };
}

double _short(double v) => (v * 1000).roundToDouble() / 1000;

/// How far this client's clock is from the host's, from ping and pong.
///
/// Each exchange gives the host's clock at the middle of the round trip; the
/// one with the shortest trip is trusted. With no answer the offset is nought.
final class ClockSync {
  int _bestTrip = 1 << 62;
  int _offset = 0;
  int _samples = 0;

  /// The host's clock minus this one's, in milliseconds.
  int get offset => _offset;

  /// How many answers came back.
  int get samples => _samples;

  /// The shortest round trip seen, or null before any.
  int? get bestTrip => _samples == 0 ? null : _bestTrip;

  /// An answer [pong] heard at [receivedAt] by this client's clock.
  void hear(Pong pong, int receivedAt) {
    final trip = math.max(0, receivedAt - pong.c);
    _samples++;
    if (trip > _bestTrip) return;
    _bestTrip = trip;
    _offset = pong.h + trip ~/ 2 - receivedAt;
  }

  /// [hostMillis] on the host's clock, as this client's.
  int toLocal(int hostMillis) => hostMillis - _offset;

  /// [localMillis] on this client's clock, as the host's.
  int toHost(int localMillis) => localMillis + _offset;
}
