import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:vet_plus/models/herd.dart';
import 'package:vet_plus/models/merge_plan.dart';
import 'package:vet_plus/providers/herd_import_provider.dart';
import 'package:vet_plus/services/herd_file_codec.dart';
import 'package:vet_plus/services/local_store_exception.dart';

import 'support/breed_fakes.dart';
import 'support/herd_fakes.dart';
import 'support/herd_samples.dart';

void main() {
  late FakeDevice device;
  late HerdTestHarness harness;
  late HerdImportProvider provider;

  setUp(() {
    device = FakeDevice('ra', ana)..create('estrela', DateTime(2026, 12, 1));
    harness = HerdTestHarness()..codec.herd = device.snapshot;
    provider = HerdImportProvider(
      harness.services,
      harness.dependencies.breeds,
    );
  });

  Future<void> open([String password = FakeHerdCodec.password]) async {
    await provider.pick();
    await provider.open(password);
  }

  test('senha errada deixa tentar de novo sem gravar nada', () async {
    await open('outra');
    expect(provider.error, HerdFileError.wrongPassword.message);
    expect(provider.hasFile, isTrue);
    expect(provider.plan, isNull);
    await provider.open(FakeHerdCodec.password);
    expect(provider.error, isNull);
    expect(provider.plan!.target, MergeTarget.newFarm);
    expect(harness.repository.imported, isNull);
  });

  test('recusa antes da senha o que não é do Vet Plus', () async {
    harness.files.content = Uint8List.fromList('%PDF-1.7 texto'.codeUnits);
    await provider.pick();
    expect(provider.hasFile, isFalse);
    expect(provider.error, HerdFileError.notVetPlus.message);

    harness.files.content = null;
    await provider.pick();
    expect(provider.error, contains('Não foi possível ler o arquivo'));
  });

  test('cancelar a escolha não é erro', () async {
    harness.files.pickedPath = null;
    await provider.pick();
    expect(provider.hasFile, isFalse);
    expect(provider.error, isNull);
  });

  test('a fazenda que o aparelho não tem é acrescentada', () async {
    harness.repository.snapshot = FakeDevice(
      'rx',
      bia,
      home: outraFazenda,
    ).snapshot;
    await open();
    expect(provider.error, isNull);
    expect(provider.plan!.target, MergeTarget.newFarm);
    expect(provider.plan!.local, isNull);
  });

  test('raça desconhecida pede a atualização do app', () async {
    device.edit(
      'estrela',
      AnimalField.breedId,
      'raca-nova',
      DateTime(2026, 12, 2),
    );
    harness.codec.herd = device.snapshot;
    await open();
    expect(provider.plan, isNull);
    expect(provider.error, HerdFileError.newerVersion.message);
  });

  test('sem novidades', () async {
    harness.repository.snapshot = device.snapshot;
    await open();
    expect(provider.plan!.hasNews, isFalse);
  });

  test('grava as escolhas e não deixa confirmar duas vezes', () async {
    await open();
    provider.choose('estrela', AnimalField.name, takeFile: false);
    expect(await provider.confirm(), isTrue);
    expect(harness.repository.imported, provider.plan);
    expect(harness.repository.choices, {('estrela', AnimalField.name): false});
    expect(provider.saving, isTrue);
  });

  test('falha ao gravar mostra o motivo e permite tentar de novo', () async {
    harness.repository.failure = const LocalStoreException('Sem espaço.');
    await open();
    expect(await provider.confirm(), isFalse);
    expect(provider.error, 'Sem espaço.');
    expect(provider.saving, isFalse);
  });

  test('a cópia do arquivo é apagada ao fechar', () async {
    await provider.pick();
    provider.dispose();
    expect(harness.files.discarded, ['rebanho.vtp']);
  });

  group('raças do arquivo', () {
    void useBreed(String id, String name, {int version = 1}) {
      device
        ..edit('estrela', AnimalField.breedId, id, DateTime(2026, 12, 2))
        ..breeds = [testBreed(id, name: name, version: version)];
      harness.codec.herd = device.snapshot;
    }

    test('raça desconhecida que vem no arquivo é acrescentada', () async {
      useBreed('girolando', 'Girolando');
      await open();
      expect(provider.error, isNull);
      expect(provider.plan!.breedChanges.added.single.id, 'girolando');
      expect(provider.plan!.breedChanges.updated, isEmpty);
      expect(provider.plan!.hasNews, isTrue);
      expect(provider.breedName('girolando'), 'Girolando');
    });

    test(
      'versão maior atualiza; igual ou menor mantém a do aparelho',
      () async {
        // O aparelho de teste tem a Holandesa na versão 1.
        useBreed('holandesa', 'Holandesa', version: 2);
        await open();
        expect(provider.plan!.breedChanges.updated.single.version, 2);

        useBreed('holandesa', 'Holandesa', version: 1);
        await open();
        expect(provider.plan!.breedChanges.added, isEmpty);
        expect(provider.plan!.breedChanges.updated, isEmpty);
      },
    );

    test('nome repetido com outro id recusa o arquivo', () async {
      useBreed('outra-holandesa', 'HOLANDESA');
      await open();
      expect(provider.plan, isNull);
      expect(provider.error, HerdFileError.damaged.message);
    });
  });
}
