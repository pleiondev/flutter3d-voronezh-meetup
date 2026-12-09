import 'package:flame/components.dart';
import 'package:flutter/painting.dart' show Shadow, TextStyle;
import 'package:flutter/widgets.dart' show Color, FontWeight;

import 'game.dart';
import 'keeper.dart';

/// Надпись Flame: светлая, с тенью, чтобы читалась и на небе, и на траве.
TextPaint _paint(double size) => TextPaint(
  style: TextStyle(
    color: const Color(0xFFFFF3D6),
    fontSize: size,
    fontWeight: FontWeight.w700,
    shadows: const <Shadow>[Shadow(blurRadius: 6.0, color: Color(0xDD000000))],
  ),
);

/// Счётчики поверх 3D: их рисует Flame, в своём слое. На узком экране —
/// телефон в портрете — в столбик и мельче, иначе строка не влезает.
final class Hud extends TextComponent with HasGameReference<EmberKeeperGame> {
  Hud() : super(position: Vector2(16.0, 14.0), textRenderer: _wide);

  static final TextPaint _wide = _paint(22.0);
  static final TextPaint _small = _paint(18.0);

  @override
  void update(double dt) {
    super.update(dt);
    final left = (EmberKeeperGame.nightLength - game.elapsed).clamp(
      0.0,
      EmberKeeperGame.nightLength,
    );
    final narrow = game.size.x < 600.0;
    textRenderer = narrow ? _small : _wide;
    text = <String>[
      'Угольки ${game.keeper.carried}/${Keeper.hands}',
      'Жаровни ${game.litBraziers}/${EmberKeeperGame.braziers}',
      'До ночи ${left.ceil()} с',
    ].join(narrow ? '\n' : '    ');
  }
}
