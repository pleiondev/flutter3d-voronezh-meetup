import 'package:ember_keeper/main.dart';
import 'package:flame_flutter3d/flame_flutter3d.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('the application opens', (WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(320, 240)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const EmberKeeperApp());
    await tester.pump();
    expect(find.byType(Flutter3dFlameWidget), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
