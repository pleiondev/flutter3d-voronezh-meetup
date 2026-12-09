/// The game played with no window, and the application opened on the
/// software device `flutter test` has.
///
///     flutter test
library;

import 'package:flame_flutter3d/flame_flutter3d.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ember_keeper/main.dart';

void main() {
  testWidgets('orbs fall, and the score or the misses count them', (
    WidgetTester tester,
  ) async {
    tester.view
      ..physicalSize = const Size(320, 240)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final game = ArcadeGame();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Flutter3dFlameWidget(game: game),
      ),
    );

    // The device opens and Flame loads the game asynchronously.
    for (var i = 0; i < 100 && !(game.has3d && game.isLoaded); i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(microseconds: 16667));
    }
    expect(game.has3d, isTrue, reason: 'the 3D layer never opened');
    expect(game.scene.meshes, isNotEmpty);

    // Five seconds of play, a sixtieth at a time.
    for (var i = 0; i < 300; i++) {
      game.update(1 / 60);
    }
    expect(game.score + game.missed, greaterThan(0));
    expect(game.hud.text, contains('Score'));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('the application opens', (WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(320, 240)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const ArcadeApp());
    await tester.pump();
    expect(find.byType(Flutter3dFlameWidget), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
