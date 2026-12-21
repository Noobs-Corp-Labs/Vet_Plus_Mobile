import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vet_plus/services/breed_update/http_breed_source.dart';

const _valid = {
  'schema': 1,
  'version': 4,
  'updated_at': '2026-12-21',
  'breeds': [
    {
      '_id': 'a',
      'name': 'A',
      'type': 'Taurina',
      'version': 1,
      'predominant_colors': <String>[],
      'temperament': 'Calmo',
      'morphology': {},
      'production': {},
      'reproduction': {},
      'adaptation': {},
      'health': {},
      'efficiency': {},
    },
  ],
};

void main() {
  late HttpServer server;
  late HttpHeaders? seenHeaders;
  late int status;
  late List<int> body;

  setUp(() async {
    status = 200;
    body = utf8.encode(jsonEncode(_valid));
    seenHeaders = null;
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) {
      seenHeaders = request.headers;
      request.response
        ..statusCode = status
        ..add(body);
      request.response.close();
    });
  });

  tearDown(() => server.close(force: true));

  HttpBreedSource source({bool officialOnly = false, Duration? timeout}) =>
      HttpBreedSource(
        Uri.parse('http://127.0.0.1:${server.port}/breeds.json'),
        officialOnly: officialOnly,
        timeout: timeout ?? const Duration(seconds: 5),
      );

  test('downloads and validates the published list', () async {
    final catalog = await source().latest();
    expect(catalog?.version, 4);
    expect(catalog?.breeds.single.id, 'a');
  });

  test('sends no identifying header', () async {
    await source().latest();
    expect(seenHeaders?.value(HttpHeaders.userAgentHeader), isNull);
    expect(seenHeaders?.value(HttpHeaders.cookieHeader), isNull);
    expect(seenHeaders?.value(HttpHeaders.authorizationHeader), isNull);
  });

  test('refuses plain HTTP outside the development build', () async {
    expect(await source(officialOnly: true).latest(), isNull);
  });

  test('ignores a non-200 answer', () async {
    status = 404;
    expect(await source().latest(), isNull);
  });

  test('ignores a body above 512 KB', () async {
    body = utf8.encode(' ' * (HttpBreedSource.maxBytes + 10));
    expect(await source().latest(), isNull);
  });

  test('ignores invalid JSON and a different schema', () async {
    body = utf8.encode('{"schema": 1');
    expect(await source().latest(), isNull);
    body = utf8.encode(jsonEncode({..._valid, 'schema': 2}));
    expect(await source().latest(), isNull);
  });

  test('ignores an unreachable server', () async {
    final unreachable = source();
    await server.close(force: true);
    expect(await unreachable.latest(), isNull);
  });
}
