/// Партия целиком, без окна и GPU: записанный ввод до победы и пустой ввод
/// до ночи. Лента пишется `flutter test tool/record_win_test.dart`.
library;

import 'dart:convert';
import 'dart:io';

import 'package:ember_keeper/game.dart';
import 'package:ember_keeper/tape.dart';
import 'package:flame_flutter3d/testing.dart';
import 'package:flutter3d/flutter3d.dart' show Registration;
import 'package:flutter3d_cpu/testing.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

Map<String, Object?> _load(String name) =>
    jsonDecode(File('test/tapes/$name.json').readAsStringSync())
        as Map<String, Object?>;

void main() {
  // Всё, что в игре открывает устройство само, открывает программное.
  late final Registration opener;
  setUpAll(
    () => opener = overrideSharedDeviceOpener(
      (request) async => cpuTestDevice().device,
    ),
  );
  tearDownAll(() => opener.cancel());

  for (final (name, ends) in <(String, Phase)>[
    ('win', Phase.won),
    ('lose', Phase.lost),
  ]) {
    test(
      'the $name tape ends the same way at the same step, three times',
      () async {
        final json = _load(name);
        final tape = Tape.fromJson(json);
        final at = <int>[];
        for (var run = 0; run < 3; run++) {
          final game = await play(tape);
          expect(game.phase, ends);
          at.add(game.stepCount);
        }
        expect(at, everyElement(json['endsAtStep']));
      },
    );
  }
}
