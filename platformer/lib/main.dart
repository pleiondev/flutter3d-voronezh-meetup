/// Parkour: a run to the exit on flutter3d. The entry screen asks who is
/// playing; the game is in game.dart.
library;

import 'package:flutter/material.dart';
import 'package:flutter3d_app/flutter3d_app.dart' show Flutter3dAppLocalizations;
import 'package:flutter3d_game_ui/theme.dart';

import 'controls.dart';
import 'crowd.dart';
import 'game.dart';

void main() => runApp(const PlatformerApp());

/// The application: [EntryScreen], then [RestartableGame].
class PlatformerApp extends StatelessWidget {
  /// The application.
  const PlatformerApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Паркур',
    debugShowCheckedModeBanner: false,
    theme: ThemeData.dark(useMaterial3: true),
    localizationsDelegates: <LocalizationsDelegate<Object>>[
      Flutter3dGameLocalizations.delegate,
      // The engine's banners in Russian: the app's one language.
      Flutter3dAppLocalizations.delegateFor(
        const <String, Flutter3dAppLocalizations>{'en': GameWords()},
      ),
      DefaultMaterialLocalizations.delegate,
      DefaultWidgetsLocalizations.delegate,
    ],
    home: EntryScreen(
      onPlay: (BuildContext context, Player player) => Navigator.of(context)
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
    ),
  );
}
