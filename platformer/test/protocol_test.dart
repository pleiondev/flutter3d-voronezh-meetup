/// What the players of a room say, written and read back, and the host's
/// clock read from pings. No network is brought up.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:platformer/protocol.dart';

void main() {
  test('every message reads back as itself', () {
    const messages = <Message>[
      Pos(1.2345, 2.0, 3.0, yaw: 0.5, stand: RunStand.out),
      Hi('Ира', color: 0xff8800),
      Hi('Ира', color: 0x4fc3f7, token: 'abc'),
      Hi('Ведущий', host: true),
      Start(2, 1765200000000),
      Res(round: 2, height: 12.5, coins: 3, out: true, name: 'x'),
      Res(round: 1, time: 12.6, height: 2.4, coins: 15),
      Ping(5),
      Pong(5, 9),
      Pong(5, 9, to: 3),
    ];
    for (final message in messages) {
      final back = Message.decode(message.encode());
      expect(back, isNotNull, reason: message.encode());
      expect(back!.runtimeType, message.runtimeType);
      expect(back.encode(), message.encode());
    }
  });

  test('positions and pings may be lost, the rest may not', () {
    expect(const Pos(0, 0, 0).reliable, isFalse);
    expect(const Ping(0).reliable, isFalse);
    expect(const Start(1, 0).reliable, isTrue);
    expect(const Res(round: 1, height: 0, coins: 0).reliable, isTrue);
  });

  test('what this version does not know is nothing, not a crash', () {
    expect(Message.decode('{"t":"later","x":1}'), isNull);
    expect(Message.decode('not json'), isNull);
    expect(Message.decode('{"t":"pos"}'), isNull);
  });

  group('the clock', () {
    test('with no answer the offset is nought', () {
      final sync = ClockSync();
      expect(sync.offset, 0);
      expect(sync.toLocal(1000), 1000);
    });

    test('the shortest trip is believed', () {
      // The host is a second ahead. The first answer took 80 ms and came back
      // late on its way home; the second took 20 ms.
      final sync = ClockSync()
        ..hear(const Pong(0, 1000 + 60), 80)
        ..hear(const Pong(100, 1100 + 10), 120);
      expect(sync.offset, 1000);
      expect(sync.toLocal(5000), 4000);
      expect(sync.toHost(4000), 5000);
      expect(sync.bestTrip, 20);
    });

    test('a slower answer later does not undo a good one', () {
      final sync = ClockSync()
        ..hear(const Pong(0, 1010), 20)
        ..hear(const Pong(100, 1300), 400);
      expect(sync.offset, 1000);
      expect(sync.samples, 2);
    });
  });
}
