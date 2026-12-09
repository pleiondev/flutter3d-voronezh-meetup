/// The entry screen and the finish card, with no device: an empty name gets
/// a number, a saved name comes back, the room comes from the address, and
/// "again" starts again.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter3d_app/flutter3d_app.dart' show MemoryStorage;
import 'package:flutter_test/flutter_test.dart';
import 'package:platformer/controls.dart';

void main() {
  Future<Player?> play(
    WidgetTester tester, {
    String? typed,
    MemoryStorage? storage,
    Uri? address,
  }) async {
    Player? chosen;
    await tester.pumpWidget(
      MaterialApp(
        home: EntryScreen(
          storage: storage ?? MemoryStorage(),
          address: address ?? Uri.parse('http://localhost/'),
          random: math.Random(7),
          onPlay: (_, Player player) => chosen = player,
        ),
      ),
    );
    await tester.pump();
    if (typed != null) await tester.enterText(find.byKey(const Key('name')), typed);
    await tester.tap(find.byKey(const Key('play')));
    await tester.pump();
    return chosen;
  }

  testWidgets('an empty name is "Игрок N"', (WidgetTester tester) async {
    final player = await play(tester);
    expect(player, isNotNull);
    expect(player!.name, matches(RegExp(r'^Игрок \d+$')));
  });

  testWidgets('a name is kept and comes back', (WidgetTester tester) async {
    final storage = MemoryStorage();
    expect((await play(tester, typed: 'Ира', storage: storage))!.name, 'Ира');
    await tester.pump();
    expect(storage.documents['player-name'], 'Ира');

    await tester.pumpWidget(const SizedBox());
    final again = await play(tester, storage: storage);
    expect(again!.name, 'Ира');
  });

  testWidgets('alone, a player has no room', (WidgetTester tester) async {
    final player = await play(tester, typed: 'a');
    expect(player!.room, isNull);
  });

  testWidgets('the room comes from the address', (
    WidgetTester tester,
  ) async {
    final player = await play(
      tester,
      typed: 'a',
      address: Uri.parse('https://meetup.pleion.dev/play/?room=MEETUP'),
    );
    expect(player!.room, 'MEETUP');
    expect(find.text('Комната MEETUP'), findsOneWidget);
  });

  testWidgets('the finish says the time and the coins, and "again" works', (
    WidgetTester tester,
  ) async {
    var again = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: FinishCard(
          seconds: 12.64,
          coins: 15,
          coinsInLevel: 16,
          again: () => again++,
        ),
      ),
    );
    expect(find.text('12.6 с · монет 15 из 16'), findsOneWidget);
    await tester.tap(find.text('Ещё раз'));
    expect(again, 1);
  });

  testWidgets('a phone held upright is asked to turn', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: RotateHint()));
    expect(find.text('Поверните телефон'), findsOneWidget);
  });
}
