import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vet_plus/services/api_client.dart';

Future<void> _sendResponse(
  HttpServer server, {
  required int statusCode,
  required String body,
  required String expectedPath,
}) async {
  final request = await server.first;
  expect(request.uri.path, expectedPath);
  expect(
    request.headers.value(HttpHeaders.acceptHeader),
    contains('application/json'),
  );
  request.response
    ..statusCode = statusCode
    ..headers.contentType = ContentType.json
    ..write(body);
  await request.response.close();
}

void main() {
  late HttpServer server;

  setUp(() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  });

  tearDown(() async {
    await server.close(force: true);
  });

  test('returns a decoded JSON success response', () async {
    final client = ApiClient(baseUrl: 'http://127.0.0.1:${server.port}');
    addTearDown(client.close);

    final response = client.getJson('/success');
    await _sendResponse(
      server,
      statusCode: HttpStatus.ok,
      body: '{"ok":true}',
      expectedPath: '/success',
    );

    expect(await response, {'ok': true});
  });

  test(
    'throws an explicit error with the Backend detail for non-2xx',
    () async {
      final client = ApiClient(baseUrl: 'http://127.0.0.1:${server.port}');
      addTearDown(client.close);

      final response = client.getJson('/conflict');
      final expectation = expectLater(
        response,
        throwsA(
          isA<ApiClientException>()
              .having((error) => error.statusCode, 'statusCode', 400)
              .having(
                (error) => error.message,
                'message',
                contains('Email already registered'),
              ),
        ),
      );
      await _sendResponse(
        server,
        statusCode: HttpStatus.badRequest,
        body: '{"detail":"Email already registered"}',
        expectedPath: '/conflict',
      );
      await expectation;
    },
  );

  test('rejects malformed JSON explicitly', () async {
    final client = ApiClient(baseUrl: 'http://127.0.0.1:${server.port}');
    addTearDown(client.close);

    final response = client.getJson('/malformed');
    final expectation = expectLater(
      response,
      throwsA(isA<ApiClientException>()),
    );
    await _sendResponse(
      server,
      statusCode: HttpStatus.ok,
      body: 'not-json',
      expectedPath: '/malformed',
    );
    await expectation;
  });

  test('rejects missing and invalid base URLs', () {
    expect(() => ApiClient(baseUrl: ''), throwsArgumentError);
    expect(() => ApiClient(baseUrl: 'not a URL'), throwsArgumentError);
  });
}
