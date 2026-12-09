/// «Хранитель огня»: собери угольки и зажги жаровни, пока не пришла ночь.
///
///     flutter run -d macos
library;

import 'package:flame_flutter3d/flame_flutter3d.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/widgets.dart';

import 'game.dart';
import 'pilot.dart';

void main() => runApp(const EmberKeeperApp());

class EmberKeeperApp extends StatelessWidget {
  const EmberKeeperApp({super.key});

  @override
  Widget build(BuildContext context) => WidgetsApp(
    title: 'Хранитель огня',
    color: Color(0xFF14161A),
    debugShowCheckedModeBanner: false,
    home: EmberKeeperScreen(),
    pageRouteBuilder: _route,
  );

  static PageRoute<T> _route<T>(
    RouteSettings settings,
    WidgetBuilder builder,
  ) => PageRouteBuilder<T>(
    settings: settings,
    pageBuilder: (context, _, _) => builder(context),
  );
}

class EmberKeeperScreen extends StatefulWidget {
  const EmberKeeperScreen({super.key});

  @override
  State<EmberKeeperScreen> createState() => _EmberKeeperScreenState();
}

class _EmberKeeperScreenState extends State<EmberKeeperScreen> {
  // Одна игра на весь экран: созданная в build, она начиналась бы заново.
  final EmberKeeperGame _game = EmberKeeperGame();

  /// `--dart-define=EMBER_PILOT=5` ведёт хранителя сам: для видео и проверок
  /// без рук. С тремя он зажигает три жаровни и дожидается ночи.
  static const int _pilot = int.fromEnvironment('EMBER_PILOT');

  @override
  void initState() {
    super.initState();
    if (_pilot > 0) _game.add(Pilot(braziers: _pilot));
  }

  @override
  void dispose() {
    _game.close3d();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
    // Слушатель ничего не забирает у Flame: первое касание пальцем
    // показывает джойстик.
    onPointerDown: (PointerDownEvent event) {
      if (event.kind == PointerDeviceKind.touch) _game.showJoystick();
      _game.again();
    },
    child: Flutter3dFlameWidget(game: _game),
  );
}
