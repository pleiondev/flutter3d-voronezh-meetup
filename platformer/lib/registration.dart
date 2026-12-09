/// The name a player took on meetup.pleion.dev/join/ before the talk.
///
/// The page keeps a token where this game's storage looks on the web
/// (localStorage, `flutter3d/splash_run/meetup-token`); the room asks the
/// relay's host whose it is and plays under that name and colour, and the
/// relay, shown the token, writes them over what the others hear. No token,
/// or no answer, is a guest, as before.
library;

import 'dart:convert';

import 'package:flutter3d_app/flutter3d_app.dart' show Storage, defaultStorage;
import 'package:http/http.dart' as http;

/// Where /join/ keeps the token, in the game's own storage.
const String tokenKey = 'meetup-token';

/// [name] in [color] (0xRRGGBB), registered under [token].
final class Registered {
  /// The registration [token] stands for.
  const Registered({
    required this.token,
    required this.name,
    required this.color,
  });

  /// What proves it to the relay.
  final String token;

  /// The name over the player's head.
  final String name;

  /// The figure's colour.
  final int color;

  /// [json], the relay's answer for [token] (`{name, color: "#RRGGBB"}`),
  /// or null for anything else.
  static Registered? fromJson(String token, Object? json) => switch (json) {
    {'name': final String name, 'color': final String color}
        when name.isNotEmpty && color.startsWith('#') =>
      switch (int.tryParse(color.substring(1), radix: 16)) {
        final int rgb => Registered(token: token, name: name, color: rgb),
        null => null,
      },
    _ => null,
  };
}

/// Where [relay] says whose [token] is: the same host, over https for wss.
Uri registrationAddress(Uri relay, String token) => relay.replace(
  scheme: relay.scheme == 'wss' ? 'https' : 'http',
  path: '/register/me',
  queryParameters: <String, String>{'token': token},
);

/// The registration whose token [storage] keeps, as [relay]'s host knows
/// it; null for a guest: no token, an unknown one, or no answer.
Future<Registered?> loadRegistration(
  Uri relay, {
  Storage? storage,
  http.Client? client,
}) async {
  final token = await (storage ?? defaultStorage('splash_run')).read(tokenKey);
  if (token == null || token.isEmpty) return null;
  final address = registrationAddress(relay, token);
  try {
    final answer = await (client?.get(address) ?? http.get(address)).timeout(
      const Duration(seconds: 5),
    );
    if (answer.statusCode != 200) return null;
    return Registered.fromJson(
      token,
      jsonDecode(utf8.decode(answer.bodyBytes)),
    );
  } on Object {
    return null;
  }
}
