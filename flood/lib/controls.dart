/// How a player gets into the game and drives it without a keyboard: the
/// entry screen (name, room), the touch controls, the request to turn
/// the phone, and the card at the finish.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter3d_app/flutter3d_app.dart'
    show Flutter3dAppLocalizations, Storage, defaultStorage;
import 'package:flutter3d_game/flutter3d_game.dart' show RunPlaying;
import 'package:flutter3d_game_platformer/flutter3d_game_platformer.dart';
import 'package:flutter3d_game_ui/flutter3d_game_ui.dart';
import 'package:flutter3d_sim/flutter3d_sim.dart';

/// Who is playing, and where.
final class Player {
  /// [name], in [room] when there is one.
  const Player({required this.name, this.room});

  /// What the others see over this player's head.
  final String name;

  /// The room's code, from the page's address or the build; null alone.
  final String? room;
}

/// Whether this device is driven by touch: a phone or a tablet, or anything
/// a finger has touched since.
bool touchFirst() =>
    defaultTargetPlatform == TargetPlatform.iOS ||
    defaultTargetPlatform == TargetPlatform.android;

/// The room's code from the page's address: ?room=, or ?party= as some of
/// the links and QR codes have it.
String? roomIn(Map<String, String> query) => query['room'] ?? query['party'];

/// What the engine's own widgets say, in Russian whatever the browser's
/// language: the banner over a page drawn with WebGL2 instead of WebGPU.
final class GameWords extends Flutter3dAppLocalizations {
  /// The words.
  const GameWords();

  @override
  String drawingWithFallbackInBrowser(String backend) =>
      'Рисуем через $backend: браузер не дал WebGPU, картинка может '
      'идти медленнее.';
}

/// How to play, said for a keyboard or, when [touch], for fingers.
String hintFor({required bool touch}) {
  const goal = 'Вода поднимается: лезьте на башню, пока не накрыло.';
  final keys = touch
      ? 'Стик слева — бег, «прыжок» (ещё раз в воздухе — двойной), «рывок».'
      : 'WASD или стрелки — бег, пробел — прыжок (ещё раз в воздухе — '
            'двойной), Shift — быстрее, мышь — камера, R — заново.';
  return '$goal\n$keys';
}

/// The first screen: a name, remembered on the device, and «Играть».
class EntryScreen extends StatefulWidget {
  /// The screen, calling [onPlay] with the player; [storage] keeps the name,
  /// [address] gives the room (?room=CODE).
  const EntryScreen({
    super.key,
    required this.onPlay,
    this.storage,
    this.address,
    this.random,
  });

  /// Called with who plays.
  final void Function(BuildContext context, Player player) onPlay;

  /// Where the name is kept; the platform's own store when null.
  final Storage? storage;

  /// The page's address; [Uri.base] when null.
  final Uri? address;

  /// Rolls the number of a player with no name.
  final math.Random? random;

  @override
  State<EntryScreen> createState() => _EntryScreenState();
}

class _EntryScreenState extends State<EntryScreen> {
  static const String _nameKey = 'player-name';

  late final Storage _storage = widget.storage ?? defaultStorage('splash_run');
  late final Map<String, String> _query =
      (widget.address ?? Uri.base).queryParameters;
  final TextEditingController _name = TextEditingController();

  @override
  void initState() {
    super.initState();
    _storage.read(_nameKey).then((String? saved) {
      if (mounted && saved != null && _name.text.isEmpty) _name.text = saved;
    }).ignore();
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _play() {
    final typed = _name.text.trim();
    final number = (widget.random ?? math.Random()).nextInt(900) + 100;
    final name = typed.isNotEmpty ? typed : 'Игрок $number';
    _storage.write(_nameKey, name).catchError((Object _) {}).ignore();
    final room = roomIn(_query) ?? const String.fromEnvironment('party');
    widget.onPlay(
      context,
      Player(name: name, room: room.isEmpty ? null : room),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF14161A),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const Text(
                'Потоп',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFFF2E9D0),
                  fontSize: 36,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 24),
              TextField(
                key: const Key('name'),
                controller: _name,
                autofocus: true,
                maxLength: 16,
                textInputAction: TextInputAction.go,
                onSubmitted: (_) => _play(),
                style: const TextStyle(color: Color(0xFFF2E9D0)),
                decoration: const InputDecoration(
                  labelText: 'Имя',
                  hintText: 'как вас показать другим',
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                key: const Key('play'),
                onPressed: _play,
                child: const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text('Играть', style: TextStyle(fontSize: 20)),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(
                  hintFor(touch: touchFirst()),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFF9AA4B2), height: 1.4),
                ),
              ),
              if (roomIn(_query) case final String room)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    'Комната $room',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Color(0xFF9AA4B2)),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// The stick, jump and dash, over the game, writing [state] the way a
/// keyboard does.
class TouchRunner extends StatelessWidget {
  /// Controls writing [state].
  const TouchRunner({super.key, required this.state});

  /// What the controls write and the runner reads.
  final InputState state;

  @override
  Widget build(BuildContext context) => TouchControls(
    state: state,
    buttons: const <TouchAction>[
      TouchAction(PlatformerActions.dash, 'рывок'),
      // Nearest the thumb, because it is the one pressed most.
      TouchAction(GameAction.jump, 'прыжок'),
    ],
  );
}

/// The goal and the controls over the first seconds of a run, then gone.
class StartHint extends StatefulWidget {
  /// The hint, for fingers when [touch], once [status] says the level is
  /// up.
  const StartHint({super.key, required this.touch, required this.status});

  /// Whether the touch controls are up.
  final bool touch;

  /// How the run stands: nothing is said over a level still loading, or
  /// over a screen that says the 3D did not start.
  final ValueListenable<Object?> status;

  @override
  State<StartHint> createState() => _StartHintState();
}

class _StartHintState extends State<StartHint> {
  bool _shown = true;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Object?>(
    valueListenable: widget.status,
    builder: (BuildContext context, Object? status, _) {
      if (status is! RunPlaying) return const SizedBox.shrink();
      // Seven seconds from the level being up, not from the screen.
      _timer ??= Timer(
        const Duration(seconds: 7),
        () => setState(() => _shown = false),
      );
      return _hint();
    },
  );

  Widget _hint() => IgnorePointer(
    child: Align(
      alignment: const Alignment(0.0, 0.55),
      child: AnimatedOpacity(
        opacity: _shown ? 1.0 : 0.0,
        duration: const Duration(milliseconds: 600),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 24),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xC0101216),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            hintFor(touch: widget.touch),
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFFF2E9D0),
              fontSize: 17,
              height: 1.4,
            ),
          ),
        ),
      ),
    ),
  );
}

/// What a phone held upright shows over the game.
class RotateHint extends StatelessWidget {
  /// The hint.
  const RotateHint({super.key});

  @override
  Widget build(BuildContext context) => const ColoredBox(
    color: Color(0xE614161A),
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.screen_rotation, size: 64, color: Color(0xFFF2E9D0)),
          SizedBox(height: 16),
          Text(
            'Поверните телефон',
            style: TextStyle(color: Color(0xFFF2E9D0), fontSize: 22),
          ),
        ],
      ),
    ),
  );
}

/// The card at the exit: the time, the coins and "again".
class FinishCard extends StatelessWidget {
  /// A finish in [seconds] with [coins] of [coinsInLevel], and [again] to
  /// run it once more. [place] is the place in the room, when there is one.
  const FinishCard({
    super.key,
    required this.seconds,
    required this.coins,
    required this.coinsInLevel,
    required this.again,
    this.title = 'Финиш!',
    this.place,
  });

  /// The run's time.
  final double seconds;

  /// What was collected, and what there was.
  final int coins;
  final int coinsInLevel;

  /// Starts the run again.
  final VoidCallback again;

  /// What the card says first.
  final String title;

  /// The place among the room's players, or null alone.
  final String? place;

  @override
  Widget build(BuildContext context) {
    final time = seconds.toStringAsFixed(1);
    return Center(
    child: Card(
      color: const Color(0xF0202329),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              title,
              style: const TextStyle(
                color: Color(0xFFF2E9D0),
                fontSize: 30,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '$time с · монет $coins из $coinsInLevel',
              style: const TextStyle(color: Color(0xFFF2E9D0), fontSize: 20),
            ),
            if (place case final String place)
              Text(place, style: const TextStyle(color: Color(0xFF9AA4B2))),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: again,
              style: FilledButton.styleFrom(minimumSize: const Size(160, 48)),
              child: const Text('Ещё раз', style: TextStyle(fontSize: 18)),
            ),
          ],
        ),
      ),
    ),
  );
  }
}
