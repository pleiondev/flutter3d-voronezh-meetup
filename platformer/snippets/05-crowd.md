<a id="step-05"></a>

## 05 · мультиплеер: комната

Что появится: другие игроки комнаты — лягушки своего цвета с именами, общий старт с отсчётом, таблица.

Ветка `platformer/step-05-crowd` — это `platformer/step-04-controls` плюс правки ниже. Догнать готовое: `tool/goto.sh 05`.

Код вехи: <https://github.com/pleiondev/flutter3d-voronezh-meetup/tree/platformer/step-05-crowd/platformer>

Сравнить с прошлой вехой: <https://github.com/pleiondev/flutter3d-voronezh-meetup/compare/platformer/step-04-controls...platformer/step-05-crowd>

![05 · мультиплеер: комната](docs/steps/05-crowd.png)

Мультиплеер — отдельная веха. Игроки одной комнаты видят друг друга лягушками своего цвета с именами, ведущий даёт общий старт через шесть секунд по своим часам (уровень успевает загрузиться заново, и «3, 2, 1» идут поверх него), таблица собирает результаты. Комната берётся из `?room=` или `?party=` в адресе. Позиции идут через relay 20 раз в секунду; без relay игра одиночная с пометкой «без сети». Имя и цвет, занятые на meetup.pleion.dev/join/, приходят сами (`lib/registration.dart`).

Ассеты: нет. Готовый код: 6 файлов (вставить). Вживую: 17 вставок, 177 строк.

### Сеть в pubspec и в песочнице macOS

#### Шаг 1. вставка в `pubspec.yaml`

В `pubspec.yaml` найдите строку `flutter3d_post: ^1.0.0-rc.4` и вставьте после неё строки «+»:

```diff
   flutter3d_post: ^1.0.0-rc.4
 
+  # The room: the relay's party path, in a browser too.
+  flutter3d_net: ^1.0.0-rc.4
+
+  # The name taken on meetup.pleion.dev/join/, asked of the relay's host.
+  http: ^1.6.0
+
   vector_math: ^2.2.0
```

Новый вариант:

```yaml
  flutter3d_post: ^1.0.0-rc.4

  # The room: the relay's party path, in a browser too.
  flutter3d_net: ^1.0.0-rc.4

  # The name taken on meetup.pleion.dev/join/, asked of the relay's host.
  http: ^1.6.0

  vector_math: ^2.2.0
```

#### Шаг 2. Команда: пакет сети

Выполните в корне проекта:

```sh
flutter pub get
```

#### Шаг 3. вставка в `macos/Runner/DebugProfile.entitlements`

В `macos/Runner/DebugProfile.entitlements` найдите строку `<true/>` и вставьте после неё строки «+»:

```diff
 	<key>com.apple.security.network.server</key>
 	<true/>
+	<key>com.apple.security.network.client</key>
+	<true/>
 </dict>
 </plist>
```

Новый вариант:

```xml
	<key>com.apple.security.network.server</key>
	<true/>
	<key>com.apple.security.network.client</key>
	<true/>
</dict>
</plist>
```

#### Шаг 4. вставка в `macos/Runner/Release.entitlements`

В `macos/Runner/Release.entitlements` найдите строку `<true/>` и вставьте после неё строки «+»:

```diff
 	<key>com.apple.security.app-sandbox</key>
 	<true/>
+	<key>com.apple.security.network.client</key>
+	<true/>
 </dict>
 </plist>
```

Новый вариант:

```xml
	<key>com.apple.security.app-sandbox</key>
	<true/>
	<key>com.apple.security.network.client</key>
	<true/>
</dict>
</plist>
```

### Готовый код: протокол, комната, регистрация

#### Шаг 5. готовый код `lib/protocol.dart`

Создайте файл `lib/protocol.dart` и вставьте в него готовый код:

<details><summary>lib/protocol.dart · готовый код, 275 строк — сообщения комнаты и их байты</summary>

```dart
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
```

</details>

#### Шаг 6. готовый код `lib/registration.dart`

Создайте файл `lib/registration.dart` и вставьте в него готовый код:

<details><summary>lib/registration.dart · готовый код, 78 строк — имя с meetup.pleion.dev/join/</summary>

```dart
/// The name a player took on meetup.pleion.dev/join/ before the talk.
///
/// The page keeps a token where this game's storage looks on the web
/// (localStorage, `flutter3d/splash_run/meetup-token`); the room asks the
/// relay's host whose it is and plays under that name and colour, and the
/// relay, shown the token, writes them over what the others hear. No token,
/// or no answer, is a guest, as before.
library;

import 'dart:convert';

import 'package:flutter3d_app/flutter3d_app.dart' show Storage, defaultStorage;
import 'package:http/http.dart' as http;

/// Where /join/ keeps the token, in the game's own storage.
const String tokenKey = 'meetup-token';

/// [name] in [color] (0xRRGGBB), registered under [token].
final class Registered {
  /// The registration [token] stands for.
  const Registered({
    required this.token,
    required this.name,
    required this.color,
  });

  /// What proves it to the relay.
  final String token;

  /// The name over the player's head.
  final String name;

  /// The figure's colour.
  final int color;

  /// [json], the relay's answer for [token] (`{name, color: "#RRGGBB"}`),
  /// or null for anything else.
  static Registered? fromJson(String token, Object? json) => switch (json) {
    {'name': final String name, 'color': final String color}
        when name.isNotEmpty && color.startsWith('#') =>
      switch (int.tryParse(color.substring(1), radix: 16)) {
        final int rgb => Registered(token: token, name: name, color: rgb),
        null => null,
      },
    _ => null,
  };
}

/// Where [relay] says whose [token] is: the same host, over https for wss.
Uri registrationAddress(Uri relay, String token) => relay.replace(
  scheme: relay.scheme == 'wss' ? 'https' : 'http',
  path: '/register/me',
  queryParameters: <String, String>{'token': token},
);

/// The registration whose token [storage] keeps, as [relay]'s host knows
/// it; null for a guest: no token, an unknown one, or no answer.
Future<Registered?> loadRegistration(
  Uri relay, {
  Storage? storage,
  http.Client? client,
}) async {
  final token = await (storage ?? defaultStorage('splash_run')).read(tokenKey);
  if (token == null || token.isEmpty) return null;
  final address = registrationAddress(relay, token);
  try {
    final answer = await (client?.get(address) ?? http.get(address)).timeout(
      const Duration(seconds: 5),
    );
    if (answer.statusCode != 200) return null;
    return Registered.fromJson(
      token,
      jsonDecode(utf8.decode(answer.bodyBytes)),
    );
  } on Object {
    return null;
  }
}
```

</details>

#### Шаг 7. готовый код `lib/crowd.dart`

Создайте файл `lib/crowd.dart` и вставьте в него готовый код:

<details><summary>lib/crowd.dart · готовый код, 865 строк — комната: пиры, аватары с именами, отсчёт, таблица, панель ведущего</summary>

```dart
/// The room: everybody playing on one code sees everybody else, starts when
/// the host says and ends up in one table.
///
/// Over the relay's party path (joinParty), which works in a browser through
/// a WebSocket. Nobody simulates anybody else: each client runs its own run
/// and says where it is twenty times a second and how it ended once. When the
/// relay is not there the game is a game for one, and the room is tried again
/// in the background with a growing pause.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter3d_game/flutter3d_game.dart';
import 'package:flutter3d_game_kit/ghost.dart';
import 'package:flutter3d_net/flutter3d_net.dart';
import 'package:vector_math/vector_math.dart' as vm;

import 'controls.dart';
import 'frog.dart';
import 'protocol.dart';
import 'registration.dart';

/// Where the relay is: the page's ?relay= over the build's relay define,
/// over a relay on this machine.
Uri relayAddress([Uri? page]) {
  const built = String.fromEnvironment(
    'relay',
    defaultValue: 'ws://127.0.0.1:8199/',
  );
  return Uri.parse((page ?? Uri.base).queryParameters['relay'] ?? built);
}

/// Whether this is the host's page: --dart-define=host=true, or ?host= with
/// the secret the build was given as hostKey.
bool isHost([Uri? page]) {
  if (const bool.fromEnvironment('host')) return true;
  const key = String.fromEnvironment('hostKey');
  return key.isNotEmpty && (page ?? Uri.base).queryParameters['host'] == key;
}

int _now() => DateTime.now().millisecondsSinceEpoch;

/// How the room stands.
enum Link {
  /// No relay: a game for one, retrying in the background.
  offline,

  /// Asking.
  connecting,

  /// In the room.
  online,
}

/// Somebody else in the room, as last heard.
final class Peer {
  /// The player in [slot] of shard [shard].
  Peer(this.shard, this.slot);

  /// Which of the room's shards, and which seat in it.
  final int shard;
  final int slot;

  /// What Hi said.
  String name = '';
  int color = 0xFFFFFF;
  bool host = false;

  /// How the run stands, and which way the runner faces, as the last pos
  /// said.
  RunStand stand = RunStand.running;
  double yaw = 0.0;

  /// When anything was last heard, by this client's clock.
  int heardAt = 0;

  final Vector3 _from = Vector3.zero();
  final Vector3 _to = Vector3.zero();
  int _fromAt = 0;
  int _toAt = 0;

  /// Whether a position has been heard at all.
  bool get placed => _toAt > 0;

  /// The player at [pos], heard at [at].
  void heard(Pos pos, int at) {
    if (_toAt == 0) {
      _from.setValues(pos.x, pos.y, pos.z);
      _fromAt = at - 50;
    } else {
      _from.setFrom(_to);
      _fromAt = _toAt;
    }
    _to.setValues(pos.x, pos.y, pos.z);
    _toAt = at;
    stand = pos.stand;
    yaw = pos.yaw;
  }

  /// Where to draw the player at [now]: a tenth of a second behind, between
  /// the last two positions heard, so it moves rather than jumps.
  void readAt(int now, Vector3 out) {
    final span = _toAt - _fromAt;
    final t = span <= 0 ? 1.0 : ((now - 100 - _fromAt) / span).clamp(0.0, 1.0);
    out
      ..setFrom(_from)
      ..scale(1.0 - t)
      ..addScaled(_to, t);
  }
}

/// One row of the room's table.
typedef RoomRow = ({String name, Res? result, bool me});

/// The room.
final class Crowd {
  /// [player] in their room on [relay], as the host when [host]; a room of
  /// [size] seats a shard, up to [shards] of them.
  Crowd({
    required this.player,
    Uri? relay,
    this.host = false,
    this.size = 32,
    this.shards = 4,
  }) : relay = relay ?? relayAddress();

  /// Who this is, and the room's code.
  final Player player;

  /// Where the relay is.
  final Uri relay;

  /// Whether this client is the host: it joins every shard and gives the
  /// start.
  final bool host;

  /// Seats a shard, and how many shards.
  final int size;
  final int shards;

  /// How the room stands.
  final ValueNotifier<Link> link = ValueNotifier<Link>(Link.offline);

  /// Bumped whenever somebody arrives, leaves or reports a result.
  final ValueNotifier<int> changes = ValueNotifier<int>(0);

  /// Everybody else, by shard and seat.
  final Map<(int, int), Peer> peers = <(int, int), Peer>{};

  /// The host's clock, as far as pings can tell.
  final ClockSync clock = ClockSync();

  /// The host's latest start.
  Start? start;

  /// Called when a round starts.
  void Function(Start start)? onStart;

  /// This round's results, by shard and seat; this client's under (-1, -1).
  final Map<(int, int), Res> results = <(int, int), Res>{};

  /// The code of the shard this client sits in, once seated.
  String? seatedIn;

  /// The name taken on meetup.pleion.dev/join/, once the relay's host has
  /// said whose the kept token is; null for a guest.
  Registered? registration;

  /// The name the others see: the registered one over the typed one.
  String get name => registration?.name ?? player.name;

  final List<({int shard, PartySeat seat})> _seats =
      <({int shard, PartySeat seat})>[];
  final List<Timer> _timers = <Timer>[];
  bool _closed = false;
  int _backoff = 1;
  int _lastPos = 0;
  int _lastHi = 0;
  int _pings = 0;
  Res? _mine;

  /// How many are playing: the others with a name, not counting the host,
  /// and this client unless it is the host.
  int get count =>
      peers.values.where((Peer it) => it.name.isNotEmpty && !it.host).length +
      (host ? 0 : 1);

  /// Starts trying the room, now and after every loss, in the background.
  void open() => _join().ignore();

  Future<void> _join() async {
    final room = player.room;
    if (_closed || room == null) return;
    link.value = Link.connecting;
    registration ??= await loadRegistration(relay);
    if (_closed) return;
    for (var shard = 1; shard <= shards; shard++) {
      final code = shard == 1 ? room : '$room-$shard';
      try {
        final seat = await joinParty(
          relay,
          code,
          size: size,
          timeout: const Duration(seconds: 5),
          onLeft: (int slot) => _left(shard, slot),
        );
        if (_closed) {
          seat.wire.close().ignore();
          return;
        }
        _seat(shard, seat);
        seatedIn ??= code;
        if (!host) break;
      } on Object catch (error) {
        // A full shard: the next one. Anything else: this shard is lost.
        if ('$error'.contains('already has')) continue;
        debugPrint('room $code: $error');
        if (!host) break;
      }
    }
    if (_seats.isEmpty) {
      link.value = Link.offline;
      _retry();
      return;
    }
    _backoff = 1;
    link.value = Link.online;
    _sayHi();
    if (!host) _ping();
  }

  void _retry() {
    final wait = _backoff;
    _backoff = math.min(_backoff * 2, 30);
    _timers.add(Timer(Duration(seconds: wait), () => _join().ignore()));
  }

  void _seat(int shard, PartySeat seat) {
    _seats.add((shard: shard, seat: seat));
    seat.wire.listenFrom((PeerMessage heard) {
      final message = Message.fromJson(heard.message);
      if (message != null) _hear(shard, heard.from, message);
    });
    seat.socket.closed.then((String? _) {
      _seats.removeWhere((it) => identical(it.seat, seat));
      peers.removeWhere(((int, int) key, Peer _) => key.$1 == shard);
      changes.value++;
      if (_seats.isEmpty && !_closed) {
        link.value = Link.offline;
        seatedIn = null;
        _retry();
      }
    }).ignore();
  }

  void _left(int shard, int slot) {
    if (peers.remove((shard, slot)) != null) changes.value++;
  }

  void _hear(int shard, int from, Message message) {
    final now = _now();
    final key = (shard, from);
    final peer = peers[key] ??= Peer(shard, from);
    peer.heardAt = now;
    switch (message) {
      case Pos():
        peer.heard(message, now);
      case Hi(:final name, :final color, host: final isHost):
        final fresh = peer.name.isEmpty;
        peer
          ..name = name
          ..color = color
          ..host = isHost;
        // Somebody new is answered at once, not in up to five seconds: so
        // the counts agree, and a latecomer hears of the round that is on.
        if (fresh) {
          changes.value++;
          _sayHi();
        }
      case Start():
        if ((start?.round ?? -1) < message.round) {
          start = message;
          results.clear();
          _mine = null;
          changes.value++;
          onStart?.call(message);
        }
      case Res():
        if (message.round == (start?.round ?? 0)) {
          results[key] = message;
          changes.value++;
        }
      case Ping(:final c):
        if (host) _send(Pong(c, _now(), to: from));
      case Pong(:final to):
        if (to == _slot(shard)) clock.hear(message, now);
    }
  }

  int? _slot(int shard) {
    for (final it in _seats) {
      if (it.shard == shard) return it.seat.slot;
    }
    return null;
  }

  void _send(Message message) {
    for (final it in _seats) {
      it.seat.wire.send(
        PeerSend(message: message.toJson(), reliable: message.reliable),
      );
    }
  }

  void _sayHi() {
    _lastHi = _now();
    _send(
      Hi(
        name,
        color: registration?.color ?? _colorOf(player.name),
        host: host,
        token: registration?.token,
      ),
    );
    // A latecomer learns of the round that is on, and watches it.
    if (host && start != null) _send(start!);
    if (_mine case final Res mine) _send(mine);
  }

  void _ping() {
    if (_pings >= 3 || _closed) return;
    _pings++;
    _send(Ping(_now()));
    _timers.add(Timer(const Duration(milliseconds: 400), _ping));
  }

  /// Once a frame: where this player is, twenty times a second; who they
  /// are every five seconds; and the ones not heard for five seconds gone.
  void tick(Vector3 at, double yaw, RunStand stand) {
    if (link.value != Link.online) return;
    final now = _now();
    if (now - _lastPos >= 50) {
      _lastPos = now;
      _send(Pos(at.x, at.y, at.z, yaw: yaw, stand: stand));
    }
    if (now - _lastHi >= 5000) _sayHi();
    final before = peers.length;
    peers.removeWhere((_, Peer peer) => now - peer.heardAt > 5000);
    if (peers.length != before) changes.value++;
  }

  /// This player's result for the round, said now and every five seconds.
  void report(Res result) {
    _mine = result;
    results[(-1, -1)] = result;
    changes.value++;
    _send(result);
  }

  /// The host's start: six seconds from now, said three times. Every client
  /// loads the level again on it, and the three, two, one of the last three
  /// seconds are shown over the level loaded, not over a black screen.
  void go() {
    final round = (start?.round ?? 0) + 1;
    final starting = Start(round, _now() + 6000);
    start = starting;
    results.clear();
    _mine = null;
    changes.value++;
    for (var i = 0; i < 3; i++) {
      _timers.add(
        Timer(Duration(milliseconds: 300 * i), () => _send(starting)),
      );
    }
    onStart?.call(starting);
  }

  /// When the round starts by this client's clock, or null for none.
  int? get startsAt => switch (start) {
    null => null,
    final Start s => clock.toLocal(s.at),
  };

  /// Everybody, best first: finishers by time, then by height, then the
  /// ones with nothing yet.
  List<RoomRow> table() {
    final rows = <RoomRow>[
      if (!host) (name: name, result: results[(-1, -1)], me: true),
      for (final MapEntry(:key, value: peer) in peers.entries)
        if (peer.name.isNotEmpty && !peer.host)
          (name: peer.name, result: results[key], me: false),
    ];
    int rank(RoomRow a, RoomRow b) {
      final ra = a.result;
      final rb = b.result;
      if (ra == null || rb == null) {
        return (ra == null ? 1 : 0) - (rb == null ? 1 : 0);
      }
      final ta = ra.out ? null : ra.time;
      final tb = rb.out ? null : rb.time;
      if (ta != null && tb != null) return ta.compareTo(tb);
      if (ta != null) return -1;
      if (tb != null) return 1;
      return rb.height.compareTo(ra.height);
    }

    return rows..sort(rank);
  }

  /// Lets the room go.
  void close() {
    _closed = true;
    for (final timer in _timers) {
      timer.cancel();
    }
    for (final it in _seats) {
      it.seat.wire.close().ignore();
      it.seat.socket.close().ignore();
    }
    _seats.clear();
    link.dispose();
    changes.dispose();
  }

  static int _colorOf(String name) {
    const palette = <int>[
      0x4FC3F7, 0xFFB74D, 0x81C784, 0xE57373, 0xBA68C8, 0xFFF176,
      0x4DB6AC, 0xF06292, 0x9575CD, 0xAED581, 0xFF8A65, 0x90A4AE,
    ];
    return palette[name.hashCode.abs() % palette.length];
  }
}

/// The others, drawn: a frog each, the model this player runs as, in the
/// colour that player took; a translucent box until the model is in, and
/// for good if it never comes.
final class CrowdAvatars {
  /// The others of [crowd], runners [size] across, in [scene] on [device].
  CrowdAvatars(this.crowd, this.scene, this._device, this._size) {
    _load().ignore();
  }

  /// Whose players.
  final Crowd crowd;

  /// Where they are drawn.
  final Scene scene;

  final GraphicsDevice _device;
  final Vector3 _size;
  late final _mesh = SharedMeshes(_device).box(_size);
  final Map<Peer, _Avatar> _nodes = <Peer, _Avatar>{};
  final Vector3 _at = Vector3.zero();
  ModelAsset? _frog;
  int _last = 0;

  Future<void> _load() async {
    try {
      _frog = await ModelAsset.fromDocument(
        await loadModelByPath(frogModel),
        device: _device,
        name: frogModel,
      );
    } on Object catch (error) {
      debugPrint('crowd: no frog for the others, boxes stay ($error)');
    }
  }

  /// Moves everybody to where they are, adding and removing frogs as
  /// players come and go; a box becomes a frog once the model is in.
  void frame() {
    final now = _now();
    final dt = _last == 0 ? 0.0 : (now - _last) / 1000.0;
    _last = now;
    for (final peer in crowd.peers.values) {
      if (!peer.placed || peer.host) continue;
      var avatar = _nodes[peer];
      if (avatar == null || (avatar.frog == null && _frog != null)) {
        avatar?.remove();
        avatar = _nodes[peer] = _make(peer);
      }
      peer.readAt(now, _at);
      avatar.place(_at, peer.yaw, dt);
    }
    _nodes.removeWhere((Peer peer, _Avatar avatar) {
      // Gone, or heard to be the host only after its first position.
      if (crowd.peers[(peer.shard, peer.slot)] == peer && !peer.host) {
        return false;
      }
      avatar.remove();
      return true;
    });
  }

  _Avatar _make(Peer peer) {
    final r = ((peer.color >> 16) & 0xFF) / 255.0;
    final g = ((peer.color >> 8) & 0xFF) / 255.0;
    final b = (peer.color & 0xFF) / 255.0;
    if (_frog case final ModelAsset asset) {
      // Materials of its own, so the tint is this frog's and nobody else's.
      final frog = asset.instantiate(
        scene,
        name: 'peer ${peer.name}',
        shareMaterials: false,
      );
      for (final mesh in frog.meshes) {
        mesh.material.baseColor = LinearColor.fromSrgb(r, g, b);
      }
      return _Avatar.frog(frog, _size.y / 2 + asset.localBounds.min.y);
    }
    final look = Ghost.look(alpha: 0.45)
      ..baseColor = LinearColor.fromSrgb(r, g, b, 0.45);
    final node = MeshNode(_mesh, look, name: 'peer ${peer.name}');
    scene.add(node);
    return _Avatar.box(node);
  }

  /// The names to draw, nearest [most] first: where each head is in the
  /// picture, through [eye] into a view of [view].
  List<({String name, Offset at})> labels(
    CameraNode eye,
    Size view, {
    int most = 12,
  }) {
    if (view.isEmpty) return const <({String name, Offset at})>[];
    final now = _now();
    final from = eye.readScenePosition();
    final project = eye.viewProjection(view.width / view.height);
    final near = <({String name, Vector3 head, double d})>[
      for (final peer in _nodes.keys)
        if (peer.name.isNotEmpty)
          () {
            final head = Vector3.zero();
            peer.readAt(now, head);
            head.y += 1.3;
            return (name: peer.name, head: head, d: head.distanceTo(from));
          }(),
    ]..sort((a, b) => a.d.compareTo(b.d));
    final placed = <({String name, Offset at})>[];
    for (final it in near.take(most)) {
      if (_onScreen(project, it.head, view) case final Offset seen) {
        // Names that would sit on one another go up a line each: two
        // players at the start are not "АБоба".
        var at = seen;
        while (placed.any(
          (p) => (p.at.dx - at.dx).abs() < 90 && (p.at.dy - at.dy).abs() < 16,
        )) {
          at = at.translate(0.0, -16.0);
        }
        placed.add((name: it.name, at: at));
      }
    }
    return placed;
  }

  static Offset? _onScreen(vm.Matrix4 project, Vector3 point, Size view) {
    final clip = project.transform(vm.Vector4(point.x, point.y, point.z, 1.0));
    if (clip.w <= 0.0) return null;
    final x = clip.x / clip.w;
    final y = clip.y / clip.w;
    if (x.abs() > 1.1 || y.abs() > 1.1) return null;
    return Offset((x * 0.5 + 0.5) * view.width, (0.5 - y * 0.5) * view.height);
  }
}

/// One of the others in the scene: a frog playing the clip its speed
/// asks for, or a box until there is a frog.
final class _Avatar {
  _Avatar.box(this.node) : frog = null, lift = 0.0, _arms = null;

  _Avatar.frog(ModelInstance this.frog, this.lift)
    : node = frog.root,
      _arms = switch (frog.player) {
        null => null,
        final AnimationPlayer clips => armsDown(frog, clips),
      };

  /// What is moved.
  final SceneNode node;

  /// The frog, or null for a box.
  final ModelInstance? frog;

  /// How far under the body's centre the model's origin goes.
  final double lift;

  final Vector3 _was = Vector3.zero();
  final AnimationLayer? _arms;
  bool _seen = false;
  String? _playing;

  /// At [at], facing [yaw], [dt] seconds after the last place.
  void place(Vector3 at, double yaw, double dt) {
    node
      ..setPosition(at.x, at.y - lift, at.z)
      ..setRotation(Quaternion.axisAngle(Vector3(0.0, 1.0, 0.0), yaw));
    final clips = frog?.player;
    if (clips != null && dt > 0.0) {
      final dx = at.x - _was.x;
      final dz = at.z - _was.z;
      final speed = _seen ? math.sqrt(dx * dx + dz * dz) / dt : 0.0;
      final wanted = speed > 3.5 ? 'Run' : (speed > 0.4 ? 'Walk' : 'Idle');
      if (wanted != _playing) {
        clips.crossFadeToNamed(wanted, fade: const Duration(milliseconds: 160));
        _playing = wanted;
        _arms?.fadeTo(wanted == 'Idle' ? 1.0 : 0.0);
      }
      clips.advance(dt);
    }
    _was.setFrom(at);
    _seen = true;
  }

  /// Takes it out of the scene.
  void remove() {
    final frog = this.frog;
    if (frog != null) {
      frog.removeFromScene();
    } else {
      node.removeFromParent();
    }
  }
}

/// The names over the others' heads, painted in one pass.
class NamesPainter extends CustomPainter {
  /// Paints [labels], again whenever [repaint] fires.
  NamesPainter(this.labels, {super.repaint});

  /// What to paint, as the last frame worked it out.
  final List<({String name, Offset at})> Function() labels;

  @override
  void paint(Canvas canvas, Size size) {
    for (final label in labels()) {
      final text = TextPainter(
        text: TextSpan(
          text: label.name,
          style: const TextStyle(
            color: Color(0xFFFFFFFF),
            fontSize: 13,
            fontWeight: FontWeight.w600,
            shadows: <Shadow>[Shadow(blurRadius: 3)],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(canvas, label.at - Offset(text.width / 2, text.height));
    }
  }

  @override
  bool shouldRepaint(NamesPainter oldDelegate) => true;
}

/// The corner of the screen that says how the room stands.
class RoomBadge extends StatelessWidget {
  /// The badge for [crowd].
  const RoomBadge({super.key, required this.crowd});

  /// Whose room.
  final Crowd crowd;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge(<Listenable>[crowd.link, crowd.changes]),
    builder: (BuildContext context, _) => Align(
      alignment: Alignment.topLeft,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: switch (crowd.link.value) {
          // Lost is said loudly: the result will not reach the table.
          Link.offline => const Text(
            'без сети',
            style: TextStyle(
              color: Color(0xFFFF6E6E),
              fontSize: 18,
              fontWeight: FontWeight.w700,
              shadows: <Shadow>[Shadow(blurRadius: 4)],
            ),
          ),
          Link.connecting => const Text(
            'подключаемся…',
            style: TextStyle(color: Color(0xFFF2E9D0), fontSize: 15),
          ),
          Link.online => Text(
            'комната ${crowd.seatedIn ?? ''} · игроков ${crowd.count}',
            style: const TextStyle(
              color: Color(0xFFF2E9D0),
              fontSize: 15,
              shadows: <Shadow>[Shadow(blurRadius: 4)],
            ),
          ),
        },
      ),
    ),
  );
}

/// The room's table, small in a corner for a player and large for the
/// host's projector.
class RoomTable extends StatelessWidget {
  /// [crowd]'s table, [large] for the host.
  const RoomTable({super.key, required this.crowd, this.large = false});

  /// Whose table.
  final Crowd crowd;

  /// Big enough for a projector.
  final bool large;

  static String _result(Res? result) => switch (result) {
    null => '…',
    Res(out: true, :final height) => 'выбыл, ${height.toStringAsFixed(1)} м',
    Res(time: final double time) => '${time.toStringAsFixed(1)} с',
    Res(:final height) => '${height.toStringAsFixed(1)} м',
  };

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: crowd.changes,
    builder: (BuildContext context, _) {
      final rows = crowd.table();
      if (rows.isEmpty) return const SizedBox.shrink();
      final size = large ? 22.0 : 13.0;
      return Container(
        padding: const EdgeInsets.all(10),
        color: const Color(0xB0101216),
        constraints: BoxConstraints(maxWidth: large ? 520 : 220),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (final (index, row) in rows.take(large ? 16 : 6).indexed)
              Row(
                children: <Widget>[
                  SizedBox(
                    width: size * 2,
                    child: Text(
                      (index + 1).toString(),
                      style: TextStyle(color: const Color(0xFF9AA4B2), fontSize: size),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      row.name,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: row.me ? const Color(0xFFFFD54F) : const Color(0xFFF2E9D0),
                        fontSize: size,
                      ),
                    ),
                  ),
                  Text(
                    _result(row.result),
                    style: TextStyle(color: const Color(0xFFF2E9D0), fontSize: size),
                  ),
                ],
              ),
          ],
        ),
      );
    },
  );
}

/// 3, 2, 1 until [startsAt], by this client's clock; nothing after.
class Countdown extends StatefulWidget {
  /// A countdown to [startsAt], milliseconds since the epoch.
  const Countdown({super.key, required this.startsAt});

  /// When the round starts.
  final int startsAt;

  @override
  State<Countdown> createState() => _CountdownState();
}

class _CountdownState extends State<Countdown> {
  late final Timer _timer = Timer.periodic(
    const Duration(milliseconds: 100),
    (_) => setState(() {}),
  );

  @override
  void initState() {
    super.initState();
    _timer.isActive;
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left = widget.startsAt - _now();
    // Before the last three seconds the level is still loading again.
    if (left <= -700 || left > 3000) return const SizedBox.shrink();
    final shown = left <= 0 ? 'Старт!' : (left / 1000).ceil().toString();
    return IgnorePointer(
      child: Center(
        child: Text(
          shown,
          style: const TextStyle(
            color: Color(0xFFFFFFFF),
            fontSize: 96,
            fontWeight: FontWeight.w800,
            shadows: <Shadow>[Shadow(blurRadius: 12)],
          ),
        ),
      ),
    );
  }
}

/// What only the host sees: the start, how many are in, the table for the
/// projector.
class HostPanel extends StatelessWidget {
  /// The panel over [crowd].
  const HostPanel({super.key, required this.crowd});

  /// The host's room.
  final Crowd crowd;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: crowd.changes,
    builder: (BuildContext context, _) {
      return Align(
        alignment: Alignment.topRight,
        child: Container(
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xD0101216),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              FilledButton(
                key: const Key('start'),
                onPressed: crowd.go,
                child: const Text('Старт'),
              ),
              const SizedBox(height: 8),
              Text(
                'игроков: ${crowd.count}',
                style: const TextStyle(color: Color(0xFFF2E9D0), fontSize: 22),
              ),
              const SizedBox(height: 8),
              RoomTable(crowd: crowd, large: true),
            ],
          ),
        ),
      );
    },
  );
}
```

</details>

#### Шаг 8. готовый код `tool/bots.dart`

Создайте файл `tool/bots.dart` и вставьте в него готовый код:

<details><summary>tool/bots.dart · готовый код, 68 строк — боты для нагрузки на relay</summary>

```dart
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
```

</details>

### Код игры: `lib/game.dart`

Игра в комнате: перезапуск слушает ведущего, бег ждёт общего старта, позиции уходят в комнату, аватары и имена других игроков.

#### Шаг 9. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `import 'controls.dart';` и вставьте после неё строки «+»:

```diff
 import 'camera.dart';
 import 'controls.dart';
+import 'crowd.dart';
 import 'frog.dart';
 import 'juice.dart';
 import 'looks.dart';
 import 'props.dart';
+import 'protocol.dart';
 import 'scenery.dart';
 
```

Новый вариант:

```dart
import 'camera.dart';
import 'controls.dart';
import 'crowd.dart';
import 'frog.dart';
import 'juice.dart';
import 'looks.dart';
import 'props.dart';
import 'protocol.dart';
import 'scenery.dart';

```

#### Шаг 10. замена в `lib/game.dart`

В `lib/game.dart` найдите строку `class RestartableGame extends StatefulWidget {` и ниже замените строки «-» строками «+»:

```diff
 /// new state, so the level, the runner, the coins and the clock are all new.
 class RestartableGame extends StatefulWidget {
-  /// The game [player] plays, restartable.
-  const RestartableGame({super.key, required this.player});
+  /// The game [player] plays, restartable, in [crowd]'s room when given.
+  const RestartableGame({super.key, required this.player, this.crowd});
 
   /// Who plays.
   final Player player;
 
+  /// The room, when the player is in one.
+  final Crowd? crowd;
+
   @override
   State<RestartableGame> createState() => _RestartableGameState();
```

Новый вариант:

```dart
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
```

#### Шаг 11. замена в `lib/game.dart`

В `lib/game.dart` найдите строку `int _round = 0;` и ниже замените строки «-» строками «+»:

```diff
 class _RestartableGameState extends State<RestartableGame> {
   int _round = 0;
+  int? _startsAt;
+  bool _watching = false;
+
+  @override
+  void initState() {
+    super.initState();
+    widget.crowd
+      ?..onStart = _onStart
+      ..open();
+  }
+
+  /// The host started a round: everybody to the start, with a countdown to
+  /// the same moment; a latecomer watches this one.
+  void _onStart(Start start) {
+    final at = widget.crowd!.clock.toLocal(start.at);
+    setState(() {
+      _startsAt = at;
+      _watching = DateTime.now().millisecondsSinceEpoch - at > 1000;
+      _round++;
+    });
+  }
+
+  @override
+  void dispose() {
+    widget.crowd?.close();
+    super.dispose();
+  }
 
   @override
   Widget build(BuildContext context) => GameScreen(
     key: ValueKey<int>(_round),
     player: widget.player,
-    onRestart: () => setState(() => _round++),
+    crowd: widget.crowd,
+    startsAt: _startsAt,
+    watching: _watching,
+    onRestart: () => setState(() {
+      _round++;
+      _startsAt = null;
+      _watching = false;
+    }),
   );
 }
```

Новый вариант:

```dart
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
```

#### Шаг 12. замена в `lib/game.dart`

В `lib/game.dart` найдите строку `/// The screen for [player]; it loads [levelAsset] itself.` и ниже замените строки «-» строками «+»:

```diff
 class GameScreen extends StatefulWidget {
   /// The screen for [player]; it loads [levelAsset] itself.
-  const GameScreen({super.key, required this.player, this.onRestart});
+  const GameScreen({
+    super.key,
+    required this.player,
+    this.onRestart,
+    this.crowd,
+    this.startsAt,
+    this.watching = false,
+  });
+
+  /// The room, or null alone.
+  final Crowd? crowd;
+
+  /// When the round starts by this clock; null starts at once.
+  final int? startsAt;
+
+  /// Whether this round is only watched: it was under way on arrival.
+  final bool watching;
 
   /// Who plays.
```

Новый вариант:

```dart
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
```

#### Шаг 13. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `late bool _touch = touchFirst();` и вставьте после неё строки «+»:

```diff
   late bool _touch = touchFirst();
 
+  CrowdAvatars? _avatars;
+  Size _view = Size.zero;
+  List<({String name, Offset at})> _labels = const <({String name, Offset at})>[];
+  final ValueNotifier<int> _labelsMoved = ValueNotifier<int>(0);
+  bool _started = false;
+  bool _reported = false;
+
   StagedLevel? _level;
   FollowCamera? _follow;
```

Новый вариант:

```dart
  late bool _touch = touchFirst();

  CrowdAvatars? _avatars;
  Size _view = Size.zero;
  List<({String name, Offset at})> _labels = const <({String name, Offset at})>[];
  final ValueNotifier<int> _labelsMoved = ValueNotifier<int>(0);
  bool _started = false;
  bool _reported = false;

  StagedLevel? _level;
  FollowCamera? _follow;
```

#### Шаг 14. замена в `lib/game.dart`

В `lib/game.dart` найдите строку `engine.scene = level.loaded.scene;` и ниже замените строки «-» строками «+»:

```diff
 
       engine.scene = level.loaded.scene;
-      _platformer.simulation = level.run.sim;
+      // In a room the run waits for the host's start; a latecomer watches.
+      if (widget.startsAt == null) _platformer.simulation = level.run.sim;
+      if (widget.crowd case final Crowd crowd) {
+        _avatars = CrowdAvatars(
+          crowd,
+          level.loaded.scene,
+          engine.device,
+          runner.body.halfExtents * 2.0,
+        );
+      }
       engine.loop
         ..onStepEnd((_) => _drawnAt.push(runner.body.position))
```

Новый вариант:

```dart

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
```

#### Шаг 15. замена в `lib/game.dart`

В `lib/game.dart` найдите строку `..addSystem('parkour.scene', LoopPhase.render, _frameScene)` и ниже замените строки «-» строками «+»:

```diff
         )
         ..addSystem('parkour.scene', LoopPhase.render, _frameScene)
-        ..addSystem('parkour.hud', LoopPhase.ui, _frameHud);
+        ..addSystem('parkour.hud', LoopPhase.ui, _frameHud)
+        ..addSystem('parkour.crowd', LoopPhase.ui, _frameCrowd);
     }
     _status.value = status;
```

Новый вариант:

```dart
        )
        ..addSystem('parkour.scene', LoopPhase.render, _frameScene)
        ..addSystem('parkour.hud', LoopPhase.ui, _frameHud)
        ..addSystem('parkour.crowd', LoopPhase.ui, _frameCrowd);
    }
    _status.value = status;
```

#### Шаг 16. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `/// R starts the run again; everything else is the keyboard's.` и вставьте перед ней строки «+»:

```diff
   }
 
+  /// Once a frame in a room: the start when it comes, where this player is,
+  /// the result once, and the others drawn where they are.
+  void _frameCrowd(LoopContext _) {
+    final level = _level;
+    final crowd = widget.crowd;
+    if (level == null || crowd == null) return;
+    final run = level.run;
+    final startsAt = widget.startsAt;
+    if (startsAt != null &&
+        !_started &&
+        !widget.watching &&
+        DateTime.now().millisecondsSinceEpoch >= startsAt) {
+      _started = true;
+      _platformer.simulation = run.sim;
+    }
+    final finished = run.sim.state == RunState.finished;
+    crowd.tick(
+      run.runner.position,
+      run.runner.yaw,
+      finished ? RunStand.finished : RunStand.running,
+    );
+    if (finished && !_reported && !widget.watching) {
+      _reported = true;
+      crowd.report(
+        Res(
+          round: crowd.start?.round ?? 0,
+          time: run.sim.elapsedSeconds,
+          height: run.runner.position.y,
+          coins: run.runner.purse['coin'],
+          name: widget.player.name,
+        ),
+      );
+    }
+    final avatars = _avatars;
+    if (avatars == null) return;
+    avatars.frame();
+    _labels = avatars.labels(_eye, _view);
+    _labelsMoved.value++;
+  }
+
+  /// This player's place in the room's table, or null alone.
+  String? _place() {
+    final rows = widget.crowd?.table();
+    if (rows == null) return null;
+    final at = rows.indexWhere((RoomRow row) => row.me);
+    return at < 0 ? null : 'место ${at + 1} из ${rows.length}';
+  }
+
   /// R starts the run again; everything else is the keyboard's.
   KeyEventResult _onKey(KeyEvent event) {
```

Новый вариант:

```dart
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
      finished ? RunStand.finished : RunStand.running,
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
```

#### Шаг 17. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `_finish.dispose();` и вставьте после неё строки «+»:

```diff
     _hud.dispose();
     _finish.dispose();
+    _labelsMoved.dispose();
     super.dispose();
   }
```

Новый вариант:

```dart
    _hud.dispose();
    _finish.dispose();
    _labelsMoved.dispose();
    super.dispose();
  }
```

#### Шаг 18. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `_juice.readMotion(context);` и вставьте после неё строки «+»:

```diff
   Widget build(BuildContext context) {
     _juice.readMotion(context);
+    _view = MediaQuery.sizeOf(context);
     final upright =
         _touch && MediaQuery.orientationOf(context) == Orientation.portrait;
```

Новый вариант:

```dart
  Widget build(BuildContext context) {
    _juice.readMotion(context);
    _view = MediaQuery.sizeOf(context);
    final upright =
        _touch && MediaQuery.orientationOf(context) == Orientation.portrait;
```

#### Шаг 19. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `ValueListenableBuilder<RunStatus<StagedLevel>>(` и вставьте перед ней строки «+»:

```diff
             ),
           ),
+          if (widget.crowd case final Crowd crowd) ...<Widget>[
+            IgnorePointer(
+              child: CustomPaint(
+                painter: NamesPainter(() => _labels, repaint: _labelsMoved),
+              ),
+            ),
+            RoomBadge(crowd: crowd),
+            if (crowd.host)
+              HostPanel(crowd: crowd)
+            else
+              Align(
+                alignment: Alignment.topRight,
+                child: Padding(
+                  padding: const EdgeInsets.all(12),
+                  child: RoomTable(crowd: crowd),
+                ),
+              ),
+            if (widget.startsAt case final int at when !widget.watching)
+              Countdown(startsAt: at),
+            if (widget.watching)
+              const Align(
+                alignment: Alignment.bottomCenter,
+                child: Padding(
+                  padding: EdgeInsets.all(24),
+                  child: Text(
+                    'Раунд уже идёт: вы смотрите, играете со следующего старта',
+                    style: TextStyle(color: Color(0xFFF2E9D0), fontSize: 18),
+                  ),
+                ),
+              ),
+          ],
           ValueListenableBuilder<RunStatus<StagedLevel>>(
             valueListenable: _status,
```

Новый вариант:

```dart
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
```

#### Шаг 20. вставка в `lib/game.dart`

В `lib/game.dart` найдите строку `again: () => widget.onRestart?.call(),` и вставьте после неё строки «+»:

```diff
                     coinsInLevel: _level?.coins ?? coins,
                     again: () => widget.onRestart?.call(),
+                    place: _place(),
                   ),
                 },
```

Новый вариант:

```dart
                    coinsInLevel: _level?.coins ?? coins,
                    again: () => widget.onRestart?.call(),
                    place: _place(),
                  ),
                },
```

### Приложение открывает комнату

Комната из адреса или `--dart-define=party=…`, relay и регистрация.

#### Шаг 21. вставка в `lib/main.dart`

В `lib/main.dart` найдите строку `import 'controls.dart';` и вставьте после неё строки «+»:

```diff
 
 import 'controls.dart';
+import 'crowd.dart';
 import 'game.dart';
 
```

Новый вариант:

```dart

import 'controls.dart';
import 'crowd.dart';
import 'game.dart';

```

#### Шаг 22. замена в `lib/main.dart`

В `lib/main.dart` найдите строку `MaterialPageRoute<void>(` и ниже замените строки «-» строками «+»:

```diff
           .push(
             MaterialPageRoute<void>(
-              builder: (_) => RestartableGame(player: player),
+              builder: (_) => RestartableGame(
+                player: player,
+                crowd: player.room == null
+                    ? null
+                    : Crowd(player: player, host: isHost()),
+              ),
             ),
           ),
```

Новый вариант:

```dart
          .push(
            MaterialPageRoute<void>(
              builder: (_) => RestartableGame(
                player: player,
                crowd: player.room == null
                    ? null
                    : Crowd(player: player, host: isHost()),
              ),
            ),
          ),
```

### Готовые тесты

#### Шаг 23. готовый код `test/protocol_test.dart`

Создайте файл `test/protocol_test.dart` и вставьте в него готовый код:

<details><summary>test/protocol_test.dart · готовый код, 70 строк — тест протокола и часов</summary>

```dart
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
```

</details>

#### Шаг 24. готовый код `test/registration_test.dart`

Создайте файл `test/registration_test.dart` и вставьте в него готовый код:

<details><summary>test/registration_test.dart · готовый код, 94 строки — тест регистрации</summary>

```dart
/// The name taken on /join/: the relay's answer read, the address it is
/// asked at, and a guest with no token asking nobody.
library;

import 'dart:convert';

import 'package:flutter3d_app/flutter3d_app.dart' show MemoryStorage;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:platformer/registration.dart';

void main() {
  test('the answer reads as a name and a colour', () {
    final read = Registered.fromJson('t', <String, Object?>{
      'name': 'Ира',
      'color': '#4FC3F7',
    });
    expect(read?.name, 'Ира');
    expect(read?.color, 0x4FC3F7);
    expect(read?.token, 't');
    expect(Registered.fromJson('t', <String, Object?>{'name': 'Ира'}), isNull);
    expect(
      Registered.fromJson('t', <String, Object?>{
        'name': '',
        'color': '#4FC3F7',
      }),
      isNull,
    );
    expect(
      Registered.fromJson('t', <String, Object?>{
        'name': 'Ира',
        'color': 'red',
      }),
      isNull,
    );
    expect(Registered.fromJson('t', 'nonsense'), isNull);
  });

  test('asked at the relay\'s host: https for wss, http for ws', () {
    expect(
      registrationAddress(Uri.parse('wss://meetup.pleion.dev/'), 'a b'),
      Uri.parse('https://meetup.pleion.dev/register/me?token=a+b'),
    );
    expect(
      registrationAddress(Uri.parse('ws://127.0.0.1:8199/'), 'x'),
      Uri.parse('http://127.0.0.1:8199/register/me?token=x'),
    );
  });

  test('a guest has no token and asks nobody', () async {
    var asked = 0;
    final client = MockClient((_) async {
      asked++;
      return http.Response('{}', 200);
    });
    final guest = await loadRegistration(
      Uri.parse('ws://127.0.0.1:8199/'),
      storage: MemoryStorage(),
      client: client,
    );
    expect(guest, isNull);
    expect(asked, 0);
  });

  test('a kept token is asked about, and an unknown one is a guest', () async {
    final storage = MemoryStorage(<String, String>{tokenKey: 'abc'});
    final known = MockClient((http.Request request) async {
      expect(request.url.path, '/register/me');
      expect(request.url.queryParameters['token'], 'abc');
      return http.Response.bytes(
        utf8.encode(
          jsonEncode(<String, String>{'name': 'Ира', 'color': '#E57373'}),
        ),
        200,
        headers: <String, String>{'content-type': 'application/json'},
      );
    });
    final relay = Uri.parse('wss://meetup.pleion.dev/');
    final me = await loadRegistration(relay, storage: storage, client: known);
    expect(me?.name, 'Ира');
    expect(me?.color, 0xE57373);
    final unknown = MockClient((_) async => http.Response('{}', 404));
    expect(
      await loadRegistration(relay, storage: storage, client: unknown),
      isNull,
    );
    final down = MockClient((_) async => throw http.ClientException('down'));
    expect(
      await loadRegistration(relay, storage: storage, client: down),
      isNull,
    );
  });
}
```

</details>

Запуск:

```sh
mise exec flutter@3.50.2 -- flutter test test/protocol_test.dart
# терминал 1: relay из пакета flutter3d_net
mise exec flutter@3.50.2 -- dart run flutter3d_net:relay 8199
# терминалы 2 и 3: два окна одной комнаты, во втором можно host=true
mise exec flutter@3.50.2 -- flutter run -d macos --dart-define=party=MEETUP
# по желанию: толпа ботов
mise exec flutter@3.50.2 -- dart run tool/bots.dart 8 ws://127.0.0.1:8199/ MEETUP 300
```

Проверить глазами: у обоих окон «комната MEETUP · игроков N», лягушки других игроков своего цвета с именами двигаются; без relay — пометка «без сети».
