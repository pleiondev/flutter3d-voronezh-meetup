import 'package:flame/components.dart';
import 'package:flutter/painting.dart' show Shadow, TextStyle;
import 'package:flutter/widgets.dart' show Color, FontWeight;

import 'brazier.dart';
import 'game.dart';
import 'keeper.dart';

/// Надпись Flame: светлая, с тенью, чтобы читалась и на небе, и на траве.
TextPaint _paint(double size, {Color color = const Color(0xFFFFF3D6)}) =>
    TextPaint(
      style: TextStyle(
        color: color,
        fontSize: size,
        fontWeight: FontWeight.w700,
        shadows: const <Shadow>[
          Shadow(blurRadius: 6.0, color: Color(0xDD000000)),
        ],
      ),
    );

/// Телефон в портрете: строки короче, шрифт мельче.
bool _narrow(EmberKeeperGame game) => game.size.x < 600.0;

/// Счётчики поверх 3D: их рисует Flame, в своём слое.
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
    final narrow = _narrow(game);
    textRenderer = narrow ? _small : _wide;
    // Огонёк только что отнял уголёк: счётчик говорит об этом.
    final robbed = game.elapsed - game.wisps.stolenAt < 1.5;
    // Хранитель у холодной жаровни: сколько в ней уже угольков.
    final near = game.braziers3d.where(
      (b) => !b.lit && b.position.distanceTo(game.keeper.position) < 2.2,
    );
    text = <String>[
      'Угольки ${game.keeper.carried}/${Keeper.hands}'
          '${robbed ? ' · огонёк украл!' : ''}',
      'Жаровни ${game.litBraziers}/${EmberKeeperGame.braziers}'
          '${near.isEmpty ? '' : ' · здесь ${near.first.fed}/${Brazier.needs}'}',
      'До ночи ${(left - 1e-6).ceil()} с',
    ].join(narrow ? '\n' : '    ');
  }
}

/// Подсказка на первые секунды: цель и управление.
final class Hint extends TextComponent with HasGameReference<EmberKeeperGame> {
  Hint() : super(anchor: Anchor.bottomCenter, textRenderer: _wide);

  static final TextPaint _wide = _paint(20.0);
  static final TextPaint _small = _paint(15.0);

  /// Сколько секунд партии она видна.
  static const double shown = 8.0;

  static const String _wideSay =
      'Собери угольки (в руках до трёх) и неси к жаровням\n'
      'Три уголька зажигают жаровню, до ночи нужно все пять\n'
      'Огоньки крадут угольки, а света жаровен боятся\n'
      'WASD или стрелки, на телефоне стик · Esc или P — пауза';

  static const String _narrowSay =
      'Собери угольки (в руках до трёх)\n'
      'и неси к жаровням: три уголька —\n'
      'и жаровня горит. Зажги все пять.\n'
      'Огоньки крадут угольки,\n'
      'а света жаровен боятся.\n'
      'Стик — слева внизу';

  @override
  void update(double dt) {
    super.update(dt);
    final narrow = _narrow(game);
    textRenderer = narrow ? _small : _wide;
    position = Vector2(game.size.x / 2, game.size.y - (narrow ? 230.0 : 40.0));
    text = game.playing && game.elapsed < shown
        ? (narrow ? _narrowSay : _wideSay)
        : '';
  }
}

/// Итог партии посреди экрана: его тоже рисует Flame.
final class ResultBanner extends TextComponent
    with HasGameReference<EmberKeeperGame> {
  ResultBanner() : super(anchor: Anchor.center, textRenderer: _wide);

  static final TextPaint _wide = _paint(34.0, color: const Color(0xFFFFE2A8));
  static final TextPaint _small = _paint(24.0, color: const Color(0xFFFFE2A8));

  /// Что сказать, когда партия кончилась: [Phase.playing] — ничего.
  static String say(EmberKeeperGame game) => switch (game.phase) {
    Phase.playing => '',
    Phase.won => 'Остров светится · ${game.elapsed.round()} с',
    Phase.lost =>
      'Ночь наступила: ${game.litBraziers} из ${EmberKeeperGame.braziers}',
  };

  @override
  void update(double dt) {
    super.update(dt);
    position = game.size / 2;
    textRenderer = _narrow(game) ? _small : _wide;
    final said = say(game);
    text = switch ((game.held, said, game.canAgain)) {
      (true, _, _) => 'Пауза\nEsc или P — дальше',
      (_, '', _) => '',
      (_, _, false) => said,
      _ => '$said\nПробел или касание — ещё раз',
    };
    // Пауза: движок встаёт, когда надпись уже выставлена, и этот кадр
    // её покажет.
    if (game.held && !game.paused) game.pauseEngine();
  }
}
