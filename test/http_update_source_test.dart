import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cryptography/dart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vet_plus/models/app_version.dart';
import 'package:vet_plus/services/app_update/app_update.dart';
import 'package:vet_plus/services/app_update/firestore_update_preferences.dart';
import 'package:vet_plus/services/app_update/http_update_source.dart';

import 'support/update_fakes.dart';

void main() {
  late HttpServer server;
  late Directory folder;
  late FutureOr<void> Function(HttpRequest) respond;
  final requests = <HttpRequest>[];

  Uri address(String path) => Uri.parse('http://127.0.0.1:${server.port}$path');

  setUp(() async {
    requests.clear();
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      requests.add(request);
      await respond(request);
    });
    folder = await Directory.systemTemp.createTemp('vet_plus_update');
  });

  tearDown(() async {
    await server.close(force: true);
    await folder.delete(recursive: true);
  });

  group('version.json', () {
    Future<PublishedVersion?> latest({
      bool officialOnly = false,
      Duration timeout = const Duration(seconds: 5),
    }) => HttpPublishedVersionSource(
      address('/version.json'),
      officialOnly: officialOnly,
      timeout: timeout,
    ).latest();

    test('lê a versão sem identificar o app nem o aparelho', () async {
      respond = (request) async {
        request.response.write(jsonEncode(versionJson()));
        await request.response.close();
      };
      expect((await latest())?.version, const AppVersion(1, 2, 0));
      expect(requests.single.headers.value('user-agent'), isNull);
      expect(requests.single.headers.value('cookie'), isNull);
      expect(requests.single.uri.query, isEmpty);
    });

    test(
      'erro, resposta inválida, grande ou lenta valem como sem internet',
      () async {
        respond = (request) async {
          request.response.statusCode = 404;
          await request.response.close();
        };
        expect(await latest(), isNull);

        respond = (request) async {
          request.response.write('<html>Entre na rede</html>');
          await request.response.close();
        };
        expect(await latest(), isNull);

        respond = (request) async {
          request.response.write(
            jsonEncode({...versionJson(), 'x': 'x' * 70000}),
          );
          await request.response.close();
        };
        expect(await latest(), isNull);

        respond = (_) {};
        expect(
          await latest(timeout: const Duration(milliseconds: 100)),
          isNull,
        );
      },
    );

    test('em produção, não usa endereço sem HTTPS', () async {
      respond = (request) => request.response.close();
      expect(await latest(officialOnly: true), isNull);
      expect(requests, isEmpty);
    });
  });

  group('instalador', () {
    final content = List.generate(300000, (index) => index % 251);

    Future<PublishedVersion> version({
      List<int>? published,
      String? url,
    }) async {
      final hash = await const DartSha256().hash(published ?? content);
      return PublishedVersion(
        version: const AppVersion(1, 2, 0),
        notes: const [],
        minAndroidSdk: 24,
        apkUrl: address(url ?? '/vet-plus.apk'),
        size: content.length,
        sha256: [
          for (final byte in hash.bytes) byte.toRadixString(16).padLeft(2, '0'),
        ].join(),
      );
    }

    HttpUpdateDownloader downloader({
      bool officialOnly = false,
      Duration timeout = const Duration(seconds: 5),
    }) => HttpUpdateDownloader(
      () async => Directory('${folder.path}/app_update'),
      officialOnly: officialOnly,
      timeout: timeout,
    );

    Future<void> send(HttpRequest request, List<int> bytes) async {
      request.response.add(bytes);
      await request.response.close();
    }

    void expectNothingLeft() =>
        expect(folder.listSync(recursive: true).whereType<File>(), isEmpty);

    Matcher throwsUpdate(UpdateError error) =>
        throwsA(isA<UpdateException>().having((e) => e.error, 'error', error));

    test('íntegro: grava, confere e informa o progresso', () async {
      respond = (request) => send(request, content);
      final progress = <double>[];
      final path = await downloader().download(
        await version(),
        onProgress: progress.add,
      );
      expect(File(path).readAsBytesSync(), content);
      expect(progress.last, 1);
    });

    test('segue o redirecionamento do GitHub', () async {
      respond = (request) async {
        if (request.uri.path == '/vet-plus.apk') {
          await request.response.redirect(address('/arquivo'));
        } else {
          await send(request, content);
        }
      };
      final path = await downloader().download(
        await version(),
        onProgress: (_) {},
      );
      expect(File(path).lengthSync(), content.length);
    });

    test('alterado, maior ou cortado é apagado', () async {
      final changed = [...content]..[1000] ^= 1;
      respond = (request) => send(request, changed);
      await expectLater(
        downloader().download(await version(), onProgress: (_) {}),
        throwsUpdate(UpdateError.corrupt),
      );
      expectNothingLeft();

      respond = (request) => send(request, [...content, 0]);
      await expectLater(
        downloader().download(await version(), onProgress: (_) {}),
        throwsUpdate(UpdateError.corrupt),
      );
      expectNothingLeft();

      respond = (request) => send(request, content.sublist(0, 1000));
      await expectLater(
        downloader().download(await version(), onProgress: (_) {}),
        throwsUpdate(UpdateError.network),
      );
      expectNothingLeft();
    });

    test('internet que para no meio', () async {
      respond = (request) async {
        request.response.bufferOutput = false;
        request.response.add(content.sublist(0, 1000));
        await request.response.flush();
      };
      await expectLater(
        downloader(timeout: const Duration(milliseconds: 300))
            .download(await version(), onProgress: (_) {}),
        throwsUpdate(UpdateError.network),
      );
      expectNothingLeft();
    });

    test('cancelar interrompe e apaga', () async {
      final sent = Completer<void>();
      respond = (request) async {
        request.response.bufferOutput = false;
        request.response.add(content.sublist(0, 1000));
        await request.response.flush();
        sent.complete();
      };
      final target = downloader();
      final download = target.download(await version(), onProgress: (_) {});
      final result = expectLater(download, throwsUpdate(UpdateError.cancelled));
      await sent.future;
      target.cancel();
      await result;
      expectNothingLeft();
    });

    test('em produção, não usa endereço sem HTTPS', () async {
      respond = (request) => send(request, content);
      await expectLater(
        downloader(officialOnly: true)
            .download(await version(), onProgress: (_) {}),
        throwsUpdate(UpdateError.network),
      );
      expect(requests, isEmpty);
    });
  });

  test('recusa gravada fora do formato vale como ausente', () {
    const read = FirestoreUpdatePreferences.declinedFromDocument;
    expect(read({'declined_version': '1.2.0', 'declined_on': '2026-12-20'}), (
      version: const AppVersion(1, 2, 0),
      day: '2026-12-20',
    ));
    expect(
      read({'declined_version': 'x', 'declined_on': '2026-12-20'}),
      isNull,
    );
    expect(read({'declined_version': '1.2.0'}), isNull);
  });
}
