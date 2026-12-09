/// Bots for the load check: N clients in one room on a relay, each running in
/// a circle and saying where it is twenty times a second.
///
///     dart run tool/bots.dart [count] [relay] [room] [seconds]
///     dart run tool/bots.dart 30 ws://127.0.0.1:8199/ MEETUP 300
///
/// Each says hi every five seconds, as a player does; a bot whose socket
/// closes is reported, and the run ends with how many stayed connected.
library;

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter3d_net/flutter3d_net.dart';
import 'package:platformer/protocol.dart';

Future<void> main(List<String> args) async {
  final count = args.isNotEmpty ? int.parse(args[0]) : 30;
  final relay = Uri.parse(args.length > 1 ? args[1] : 'ws://127.0.0.1:8199/');
  final room = args.length > 2 ? args[2] : 'MEETUP';
  final seconds = args.length > 3 ? int.parse(args[3]) : 300;

  final seats = <PartySeat>[];
  var lost = 0;
  var closing = false;
  var heard = 0;
  for (var i = 0; i < count; i++) {
    final seat = await joinParty(relay, room, size: 32);
    seat.wire.listen((_) => heard++);
    seat.socket.closed.then((String? why) {
      if (closing) return;
      lost++;
      stderr.writeln('bot $i lost: $why');
    }).ignore();
    seats.add(seat);
  }
  stdout.writeln('$count bots in $room on $relay, for $seconds s');

  final started = DateTime.now();
  var tick = 0;
  final timer = Timer.periodic(const Duration(milliseconds: 50), (_) {
    tick++;
    final t = DateTime.now().difference(started).inMilliseconds / 1000.0;
    for (final (i, seat) in seats.indexed) {
      final angle = t * 0.6 + i * 2 * math.pi / count;
      final pos = Pos(
        math.sin(angle) * 5.0,
        0.9,
        8.0 + math.cos(angle) * 5.0,
        yaw: angle + math.pi / 2,
      );
      seat.wire.send(PeerSend(message: pos.toJson(), reliable: false));
      if (tick % 100 == i % 100) {
        seat.wire.send(PeerSend(message: Hi('бот $i', color: 0x90A4AE).toJson()));
      }
    }
  });
  await Future<void>.delayed(Duration(seconds: seconds));
  timer.cancel();
  final stayed = count - lost;
  stdout.writeln('done: $stayed of $count still connected, $heard heard');
  closing = true;
  for (final seat in seats) {
    await seat.socket.close();
  }
  exit(stayed == count ? 0 : 1);
}
