import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:vet_plus/models/app_version.dart';
import 'package:vet_plus/providers/app_update_controller.dart';
import 'package:vet_plus/services/app_update/app_update.dart';

import 'support/update_fakes.dart';

void main() {
  late UpdateTestHarness harness;
  late AppUpdateController controller;

  setUp(() {
    harness = UpdateTestHarness();
    controller = harness.controller;
  });

  group('procura', () {
    test('oferece só uma versão maior que a instalada', () async {
      for (final (version, stage) in [
        ('1.2.0', UpdateStage.available),
        ('1.1.1', UpdateStage.upToDate),
        ('1.0.9', UpdateStage.upToDate),
      ]) {
        harness.source.published = publishedVersion(version);
        await controller.check();
        expect(controller.stage, stage, reason: version);
      }
    });

    test('não oferece versão que o Android do aparelho não aceita', () async {
      harness.source.published = publishedVersion('1.2.0', minAndroidSdk: 35);
      await controller.check();
      expect(controller.stage, UpdateStage.upToDate);
    });

    test('sem resposta', () async {
      harness.source.published = null;
      await controller.check();
      expect(controller.stage, UpdateStage.checkFailed);
    });

    test('faz uma consulta por vez', () async {
      harness.source.gate = Completer();
      final first = controller.check();
      final second = controller.check(asked: true);
      harness.source.gate!.complete();
      await Future.wait([first, second]);
      expect(harness.source.calls, 1);
    });
  });

  group('agora não', () {
    test('a mesma versão volta só no dia seguinte', () async {
      await controller.check();
      await controller.decline();
      expect(controller.stage, UpdateStage.declined);

      await controller.check();
      expect(controller.stage, UpdateStage.declined);

      harness.now = DateTime(2026, 12, 21);
      await controller.check();
      expect(controller.stage, UpdateStage.available);
    });

    test('uma versão mais nova é oferecida no mesmo dia', () async {
      await controller.check();
      await controller.decline();
      harness.source.published = publishedVersion('1.2.1');
      await controller.check();
      expect(controller.stage, UpdateStage.available);
    });

    test(
      'o perfil oferece na hora, mesmo com a consulta já em curso',
      () async {
        harness.preferences.declined = (
          version: const AppVersion(1, 2, 0),
          day: '2026-12-20',
        );
        harness.source.gate = Completer();
        unawaited(controller.check());
        final asked = controller.check(asked: true);
        harness.source.gate!.complete();
        await asked;
        expect(controller.stage, UpdateStage.available);
      },
    );

    test('app aberto de um dia para o outro procura de novo', () async {
      await controller.check();
      await controller.decline();
      controller.resumed();
      expect(harness.source.calls, 1);

      harness.now = DateTime(2026, 12, 21);
      controller.resumed();
      await pumpEventQueue();
      expect(harness.source.calls, 2);
      expect(controller.stage, UpdateStage.available);
    });
  });

  group('atualização', () {
    setUp(() => controller.check());

    test('baixa, informa a porcentagem e instala', () async {
      unawaited(controller.download());
      final seen = <int>[];
      controller.addListener(() => seen.add(controller.progress));
      for (final value in [0.101, 0.105, 0.42]) {
        harness.downloader.onProgress(value);
      }
      expect(seen, [10, 42]);

      harness.downloader.finish();
      await pumpEventQueue();
      expect(controller.stage, UpdateStage.ready);

      unawaited(controller.install());
      await pumpEventQueue();
      expect(controller.stage, UpdateStage.installing);
      expect(harness.installer.installed, ['/cache/vet-plus.apk']);
    });

    test('não baixa duas vezes ao mesmo tempo', () async {
      unawaited(controller.download());
      unawaited(controller.download());
      unawaited(controller.check());
      expect(harness.downloader.downloads, 1);
      expect(harness.source.calls, 1);
      expect(controller.stage, UpdateStage.downloading);
    });

    test('cancelar vale como agora não', () async {
      unawaited(controller.download());
      await controller.decline();
      await pumpEventQueue();
      expect(controller.stage, UpdateStage.declined);
      expect(controller.error, isNull);
      expect(harness.downloader.discards, 1);
      expect(harness.preferences.declined?.day, '2026-12-20');
    });

    test('falha no download permite tentar de novo', () async {
      unawaited(controller.download());
      harness.downloader.fail(UpdateError.corrupt);
      await pumpEventQueue();
      expect(controller.stage, UpdateStage.failed);
      expect(controller.error, UpdateError.corrupt);

      unawaited(controller.retry());
      expect(controller.stage, UpdateStage.downloading);
      expect(controller.error, isNull);
      expect(harness.downloader.downloads, 2);
    });

    test('recusa no Android guarda o arquivo; outra falha apaga', () async {
      unawaited(controller.download());
      harness.downloader.finish();
      await pumpEventQueue();

      harness.installer.error = UpdateError.refused;
      await controller.install();
      expect(controller.error, UpdateError.refused);
      expect(harness.downloader.discards, 0);
      await controller.retry();
      expect(controller.stage, UpdateStage.ready);

      harness.installer.error = UpdateError.installFailed;
      await controller.install();
      expect(harness.downloader.discards, 1);
      unawaited(controller.retry());
      expect(harness.downloader.downloads, 2);
    });
  });
}
