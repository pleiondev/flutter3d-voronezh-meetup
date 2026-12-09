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
