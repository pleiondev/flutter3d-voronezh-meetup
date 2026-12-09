/// The name taken on /join/: the relay's answer read, the address it is
/// asked at, and a guest with no token asking nobody.
library;

import 'dart:convert';

import 'package:flutter3d_app/flutter3d_app.dart' show MemoryStorage;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:platformer/registration.dart';

void main() {
  test('the answer reads as a name and a colour', () {
    final read = Registered.fromJson('t', <String, Object?>{
      'name': 'Ира',
      'color': '#4FC3F7',
    });
    expect(read?.name, 'Ира');
    expect(read?.color, 0x4FC3F7);
    expect(read?.token, 't');
    expect(Registered.fromJson('t', <String, Object?>{'name': 'Ира'}), isNull);
    expect(
      Registered.fromJson('t', <String, Object?>{
        'name': '',
        'color': '#4FC3F7',
      }),
      isNull,
    );
    expect(
      Registered.fromJson('t', <String, Object?>{
        'name': 'Ира',
        'color': 'red',
      }),
      isNull,
    );
    expect(Registered.fromJson('t', 'nonsense'), isNull);
  });

  test('asked at the relay\'s host: https for wss, http for ws', () {
    expect(
      registrationAddress(Uri.parse('wss://meetup.pleion.dev/'), 'a b'),
      Uri.parse('https://meetup.pleion.dev/register/me?token=a+b'),
    );
    expect(
      registrationAddress(Uri.parse('ws://127.0.0.1:8199/'), 'x'),
      Uri.parse('http://127.0.0.1:8199/register/me?token=x'),
    );
  });

  test('a guest has no token and asks nobody', () async {
    var asked = 0;
    final client = MockClient((_) async {
      asked++;
      return http.Response('{}', 200);
    });
    final guest = await loadRegistration(
      Uri.parse('ws://127.0.0.1:8199/'),
      storage: MemoryStorage(),
      client: client,
    );
    expect(guest, isNull);
    expect(asked, 0);
  });

  test('a kept token is asked about, and an unknown one is a guest', () async {
    final storage = MemoryStorage(<String, String>{tokenKey: 'abc'});
    final known = MockClient((http.Request request) async {
      expect(request.url.path, '/register/me');
      expect(request.url.queryParameters['token'], 'abc');
      return http.Response.bytes(
        utf8.encode(
          jsonEncode(<String, String>{'name': 'Ира', 'color': '#E57373'}),
        ),
        200,
        headers: <String, String>{'content-type': 'application/json'},
      );
    });
    final relay = Uri.parse('wss://meetup.pleion.dev/');
    final me = await loadRegistration(relay, storage: storage, client: known);
    expect(me?.name, 'Ира');
    expect(me?.color, 0xE57373);
    final unknown = MockClient((_) async => http.Response('{}', 404));
    expect(
      await loadRegistration(relay, storage: storage, client: unknown),
      isNull,
    );
    final down = MockClient((_) async => throw http.ClientException('down'));
    expect(
      await loadRegistration(relay, storage: storage, client: down),
      isNull,
    );
  });
}
