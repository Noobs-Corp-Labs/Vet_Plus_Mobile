import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vet_plus/models/herd.dart';
import 'package:vet_plus/models/breed.dart';
import 'package:vet_plus/services/herd_export_scope.dart';
import 'package:vet_plus/services/herd_file_codec.dart';

import 'support/breed_fakes.dart';
import 'support/herd_samples.dart';

const _codec = HerdFileCodec(iterations: 10);
const _password = 'senha-do-arquivo';

Matcher _fails(HerdFileError error) =>
    throwsA(isA<HerdFileException>().having((e) => e.error, 'error', error));

/// Cifra um JSON qualquer como o app faria, para testar a validação.
Future<Uint8List> _seal(Object? json) async {
  final header = Uint8List(41)
    ..setAll(0, ascii.encode('VETPLUS'))
    ..[8] = 1
    ..[12] = 10;
  final key =
      await Pbkdf2(
        macAlgorithm: Hmac.sha256(),
        iterations: 10,
        bits: 256,
      ).deriveKey(
        secretKey: SecretKey(utf8.encode(_password)),
        nonce: header.sublist(13, 29),
      );
  final box = await AesGcm.with256bits().encrypt(
    gzip.encode(utf8.encode(jsonEncode(json))),
    secretKey: key,
    nonce: header.sublist(29),
    aad: header,
  );
  return Uint8List.fromList([...header, ...box.cipherText, ...box.mac.bytes]);
}

Map<String, dynamic> _json() {
  Map<String, dynamic> stamp() => {
    'r': 'ra',
    'n': 0,
    'at': null,
    'by_id': 'ana',
    'by_name': 'Ana',
  };
  return {
    'exported_at': '2026-12-19T12:00:00.000Z',
    'farm': {'id': 'f', 'name': 'Fazenda', 'description': null},
    'scope': null,
    'known': {
      'ra': {'max': 0, 'extra': <int>[]},
    },
    'animals': [
      {
        'id': 'x',
        'ear_tag': null,
        'breed_id': 'holandesa',
        'name': 'Estrela',
        'description': '',
        'birth_date': '2021-03-14',
        'status': 'Gravida',
        'stamps': {for (final field in AnimalField.values) field.key: stamp()},
      },
    ],
    'events': [
      {
        'id': 'e',
        'animal_id': 'x',
        'type': 'Geral',
        'description': 'ok',
        'event_date': '2026-12-19T00:00:00.000',
        'created_at': null,
        'author_id': 'ana',
        'author_name': 'Ana',
        'status_from': null,
        'status_to': null,
      },
    ],
  };
}

void main() {
  final device = FakeDevice('ra', ana)
    ..create('estrela', DateTime(2026, 12, 1), earTag: 'BR-123')
    ..edit('estrela', AnimalField.earTag, null, DateTime(2026, 12, 2))
    ..addEvent('e1', 'estrela', DateTime(2026, 12, 3, 14, 5));
  final exportedAt = DateTime.utc(2026, 12, 19, 19, 30);
  late Uint8List bytes;

  setUpAll(() async {
    bytes = await _codec.encode(device.snapshot, _password, exportedAt);
  });

  test('ida e volta preserva tudo', () async {
    final herd = await _codec.decode(bytes, _password);
    expect(herd.farm.id, farm.id);
    expect(herd.farm.name, farm.name);
    expect(herd.exportedAt, exportedAt);
    expect(herd.isPartial, isFalse);
    expect(herd.known.maxOf('ra'), 6);
    final animal = herd.animals.single;
    expect(animal.values, device.valuesOf('estrela'));
    final stamp = animal.stamps[AnimalField.earTag]!;
    expect((stamp.number, stamp.by), (6, ana));
    expect(stamp.writtenAt, DateTime(2026, 12, 2));
    final event = herd.events.single;
    expect(event.eventDate, DateTime(2026, 12, 3, 14, 5));
    expect(event.eventDate.isUtc, isFalse);
    expect(event.author, ana);
  });

  test('quem criou a fazenda vai no arquivo e pode faltar', () async {
    expect((await _codec.decode(bytes, _password)).farm.createdBy, isNull);
    final herd = FakeDevice(
      'ra',
      ana,
      home: const HerdFarm(id: 'f', name: 'Vale', createdBy: bia),
    ).snapshot;
    final read = await _codec.decode(
      await _codec.encode(herd, _password, exportedAt),
      _password,
    );
    expect(read.farm.createdBy, bia);
    expect(read.farm.createdBy!.name, 'Bia');
  });

  test('abre um arquivo exportado pela 1.3.0 publicada', () async {
    final herd = await const HerdFileCodec().decode(
      File('test/fixtures/herd-1.3.0.vtp').readAsBytesSync(),
      'arquivo123',
    );
    expect(herd.farm.name, 'Fazenda Boa Vista');
    expect(herd.farm.createdBy, isNull);
    expect((herd.animals.length, herd.events.length), (6, 17));
  });

  test('o recorte vai no arquivo parcial', () async {
    final partial = selectScope(
      device.snapshot,
      ExportScope(
        from: DateTime(2026, 12, 2),
        to: DateTime(2026, 12, 3),
        animalIds: const {'estrela'},
      ),
    );
    final herd = await _codec.decode(
      await _codec.encode(partial, _password, exportedAt),
      _password,
    );
    expect(herd.scope!.from, DateTime(2026, 12, 2));
    expect(herd.scope!.to, DateTime(2026, 12, 3));
    expect(herd.scope!.animalIds, {'estrela'});
  });

  test('nada do rebanho é legível e cada arquivo é diferente', () async {
    final text = latin1.decode(bytes);
    for (final secret in ['estrela', 'BR-123', 'Boa Vista', 'Ana', 'Evento']) {
      expect(text.contains(secret), isFalse, reason: secret);
    }
    final again = await _codec.encode(device.snapshot, _password, exportedAt);
    expect(again.sublist(41), isNot(bytes.sublist(41)));
  });

  test('senha errada ou qualquer byte alterado', () async {
    await expectLater(
      _codec.decode(bytes, 'outra-senha'),
      _fails(HerdFileError.wrongPassword),
    );
    for (final index in [14, 30, 45, bytes.length - 1]) {
      final changed = Uint8List.fromList(bytes)..[index] ^= 1;
      await expectLater(
        _codec.decode(changed, _password),
        _fails(HerdFileError.wrongPassword),
      );
    }
  });

  test('recusa antes de calcular a chave', () async {
    Future<void> expectError(List<int> data, HerdFileError error) =>
        expectLater(
          _codec.decode(Uint8List.fromList(data), _password),
          _fails(error),
        );
    await expectError(const [], HerdFileError.notVetPlus);
    await expectError(
      ascii.encode('%PDF-1.7 conteudo'),
      HerdFileError.notVetPlus,
    );
    await expectError(bytes.sublist(0, 30), HerdFileError.damaged);
    await expectError([...bytes]..[8] = 2, HerdFileError.newerVersion);
    await expectError([...bytes]..[12] = 9, HerdFileError.damaged);
    await expectError([...bytes]..[9] = 255, HerdFileError.damaged);
  });

  test('o padrão usa e exige 600.000 iterações', () async {
    expect(const HerdFileCodec().iterations, 600000);
    await expectLater(
      const HerdFileCodec().decode(bytes, _password),
      _fails(HerdFileError.damaged),
    );
  });

  group('conteúdo inválido', () {
    test('o modelo usado nestes testes é válido', () async {
      final herd = await _codec.decode(await _seal(_json()), _password);
      expect(herd.animals.single.name, 'Estrela');
    });

    final cases = <String, void Function(Map<String, dynamic> json)>{
      'id com barra': (json) => json['animals'][0]['id'] = 'a/b',
      'animal repetido': (json) =>
          (json['animals'] as List).add(json['animals'][0]),
      'evento repetido': (json) =>
          (json['events'] as List).add(json['events'][0]),
      'evento sem animal': (json) => json['events'][0]['animal_id'] = 'y',
      'carimbo desconhecido': (json) =>
          json['animals'][0]['stamps']['name']['n'] = 7,
      'carimbo ausente': (json) =>
          (json['animals'][0]['stamps'] as Map).remove('name'),
      'nome vazio': (json) => json['animals'][0]['name'] = ' ',
      'nascimento inválido': (json) =>
          json['animals'][0]['birth_date'] = '2021-02-31',
      'status incompleto': (json) => json['events'][0]['type'] = 'Status',
      'sem fazenda': (json) => json.remove('farm'),
      'criador sem nome': (json) => json['farm'] = {
        'id': 'f',
        'name': 'Vale',
        'created_by': {'id': 'a'},
      },
      'tipo errado': (json) => json['animals'] = 'texto',
    };
    for (final MapEntry(key: name, value: breakIt) in cases.entries) {
      test(name, () async {
        final json = _json();
        breakIt(json);
        await expectLater(
          _codec.decode(await _seal(json), _password),
          _fails(HerdFileError.damaged),
        );
      });
    }
  });

  test('datas desde 01/01/0001 chegam iguais', () async {
    final old = FakeDevice('ra', ana)
      ..create('antiga', DateTime(2026, 12, 1))
      ..edit(
        'antiga',
        AnimalField.birthDate,
        '0001-01-01',
        DateTime(2026, 12, 2),
      )
      ..addEvent(
        'e0',
        'antiga',
        DateTime(2026, 12, 3),
        date: DateTime(1, 1, 1, 12),
      );
    final herd = await _codec.decode(
      await _codec.encode(old.snapshot, _password, exportedAt),
      _password,
    );
    expect(herd.animals.single.values[AnimalField.birthDate], '0001-01-01');
    expect(herd.events.single.eventDate, DateTime(1, 1, 1, 12));
  });

  group('raças no arquivo', () {
    Map<String, dynamic> breedJson(String id, String name, {int version = 1}) =>
        testBreed(id, name: name, version: version).toJson()
          ..['temperament'] = 'Calmo';

    test('vão no arquivo e voltam completas', () async {
      final withBreeds = FakeDevice('ra', ana)
        ..create('estrela', DateTime(2026, 12, 1))
        ..breeds = [testBreed('girolando', name: 'Girolando', version: 3)];
      final herd = await _codec.decode(
        await _codec.encode(withBreeds.snapshot, _password, exportedAt),
        _password,
      );
      expect(herd.breeds.single.id, 'girolando');
      expect(herd.breeds.single.version, 3);
      expect(herd.breeds.single.name, 'Girolando');
    });

    test('o arquivo sem a seção continua válido', () async {
      expect((await _codec.decode(bytes, _password)).breeds, isEmpty);
      final json = _json();
      expect(json.containsKey('breeds'), isFalse);
    });

    test('arquivo da 1.4.1 com raça desconhecida abre, sem a seção', () async {
      final herd = await const HerdFileCodec().decode(
        File('test/fixtures/herd-1.4.1-unknown-breed.vtp').readAsBytesSync(),
        'arquivo123',
      );
      expect(
        herd.animals.single.values[AnimalField.breedId],
        'raca-desconhecida',
      );
      expect(herd.breeds, isEmpty);
    });

    test('o formato continua na versão 1', () async {
      expect(bytes[8], 1);
    });

    Future<void> refuses(List<Object?> breeds) async => expectLater(
      _codec.decode(await _seal({..._json(), 'breeds': breeds}), _password),
      _fails(HerdFileError.damaged),
    );

    test('recusa raça inválida, ids e nomes repetidos', () async {
      await refuses([breedJson('a', 'A')..remove('version')]);
      await refuses([breedJson('a', 'A', version: 0)]);
      await refuses([breedJson('a', 'A')..['nome'] = 'x']);
      await refuses([breedJson('a b', 'A')]);
      await refuses([breedJson('a', 'A'), breedJson('a', 'B')]);
      await refuses([breedJson('a', 'Guzerá'), breedJson('b', 'GUZERA')]);
    });

    test('aceita um id do arquivo fora do padrão da lista oficial', () async {
      final herd = await _codec.decode(
        await _seal({
          ..._json(),
          'breeds': [breedJson('Gir_Leiteiro', 'Gir')],
        }),
        _password,
      );
      expect(herd.breeds.single.id, 'Gir_Leiteiro');
    });

    test('a exportação parcial leva só as raças dos animais do recorte', () {
      final device2 = FakeDevice('ra', ana)
        ..create('estrela', DateTime(2026, 12, 1))
        ..breeds = [
          testBreed('holandesa', name: 'Holandesa'),
          testBreed('sindi', name: 'Sindi'),
        ];
      final partial = selectScope(
        device2.snapshot,
        const ExportScope(animalIds: {'estrela'}),
      );
      expect(partial.breeds.map((Breed b) => b.id), ['holandesa']);
    });
  });
}
