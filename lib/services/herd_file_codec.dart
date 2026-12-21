import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:cryptography/dart.dart';

import '../models/breed_catalog.dart';
import '../models/event.dart';
import '../models/herd.dart';

/// Por que um arquivo foi recusado, com o texto mostrado à pessoa.
enum HerdFileError {
  notVetPlus('Este arquivo não é do Vet Plus.'),
  newerVersion(
    'Este arquivo é de uma versão mais nova. Atualize o Vet Plus e tente de '
    'novo.',
  ),
  wrongPassword('Senha incorreta ou arquivo alterado.'),
  damaged('O arquivo está danificado. Peça uma nova exportação.');

  const HerdFileError(this.message);

  final String message;
}

class HerdFileException implements Exception {
  const HerdFileException(this.error);

  final HerdFileError error;

  @override
  String toString() => error.message;
}

/// Lê e escreve o arquivo `.vtp`.
///
/// Formato em `contracts/herd-file.md` da spec 009. O trabalho pesado roda fora
/// da thread da interface.
class HerdFileCodec {
  const HerdFileCodec({this.iterations = 600000});

  /// Iterações do PBKDF2 ao gravar e mínimo aceito ao ler. Menor só em testes.
  final int iterations;

  static const int maxFileBytes = 50 * 1024 * 1024;

  /// Recusa, antes de pedir a senha, o que não é do Vet Plus ou é de uma versão
  /// mais nova.
  static void checkSignature(Uint8List bytes) {
    if (bytes.length <= _signature.length ||
        !Iterable<int>.generate(_signature.length)
            .every((i) => bytes[i] == _signature[i])) {
      throw const HerdFileException(HerdFileError.notVetPlus);
    }
    if (bytes[_signature.length] > _version) {
      throw const HerdFileException(HerdFileError.newerVersion);
    }
  }

  Future<Uint8List> encode(
    HerdSnapshot herd,
    String password,
    DateTime exportedAt,
  ) {
    final rounds = iterations;
    return Isolate.run(() => _encode(herd, password, exportedAt, rounds));
  }

  Future<HerdSnapshot> decode(Uint8List bytes, String password) {
    final minimum = iterations;
    return Isolate.run(() => _decode(bytes, password, minimum));
  }
}

const _signature = [0x56, 0x45, 0x54, 0x50, 0x4C, 0x55, 0x53, 0x00];
const _version = 1;
const _saltLength = 16;
const _nonceLength = 12;
const _tagLength = 16;
const _saltOffset = 13;
const _nonceOffset = _saltOffset + _saltLength;
const _headerLength = _nonceOffset + _nonceLength;
const _maxIterations = 5000000;
const _maxContentBytes = 200 * 1024 * 1024;
final _idPattern = RegExp(r'^[A-Za-z0-9_-]{1,128}$');

final _cipher = DartAesGcm(secretKeyLength: 32);

Future<SecretKey> _deriveKey(String password, List<int> salt, int iterations) =>
    DartPbkdf2(
      macAlgorithm: const DartHmac(DartSha256()),
      iterations: iterations,
      bits: 256,
      // Sem pausas: já está fora da thread da interface.
      pauseFrequency: 0,
    ).deriveKey(secretKey: SecretKey(utf8.encode(password)), nonce: salt);

extension<T> on T {
  R let<R>(R Function(T value) block) => block(this);
}

Future<Uint8List> _encode(
  HerdSnapshot herd,
  String password,
  DateTime exportedAt,
  int iterations,
) async {
  final random = Random.secure();
  final header = Uint8List(_headerLength)
    ..setAll(0, _signature)
    ..[_signature.length] = _version;
  ByteData.sublistView(header).setUint32(_signature.length + 1, iterations);
  for (var i = _saltOffset; i < _headerLength; i++) {
    header[i] = random.nextInt(256);
  }

  final content = gzip.encode(
    utf8.encode(jsonEncode(_herdToJson(herd, exportedAt))),
  );
  final box = await _cipher.encrypt(
    content,
    secretKey: await _deriveKey(
      password,
      header.sublist(_saltOffset, _nonceOffset),
      iterations,
    ),
    nonce: header.sublist(_nonceOffset),
    aad: header,
  );
  return (BytesBuilder(copy: false)
        ..add(header)
        ..add(box.cipherText)
        ..add(box.mac.bytes))
      .takeBytes();
}

Future<HerdSnapshot> _decode(
  Uint8List bytes,
  String password,
  int minIterations,
) async {
  HerdFileCodec.checkSignature(bytes);
  if (bytes.length < _headerLength + _tagLength ||
      bytes.length > HerdFileCodec.maxFileBytes) {
    throw const HerdFileException(HerdFileError.damaged);
  }
  final header = Uint8List.sublistView(bytes, 0, _headerLength);
  final iterations = ByteData.sublistView(header)
      .getUint32(_signature.length + 1);
  if (iterations < minIterations || iterations > _maxIterations) {
    throw const HerdFileException(HerdFileError.damaged);
  }

  final List<int> content;
  try {
    content = await _cipher.decrypt(
      SecretBox(
        Uint8List.sublistView(bytes, _headerLength, bytes.length - _tagLength),
        nonce: header.sublist(_nonceOffset),
        mac: Mac(bytes.sublist(bytes.length - _tagLength)),
      ),
      secretKey: await _deriveKey(
        password,
        header.sublist(_saltOffset, _nonceOffset),
        iterations,
      ),
      aad: header,
    );
  } on SecretBoxAuthenticationError {
    throw const HerdFileException(HerdFileError.wrongPassword);
  }

  try {
    return _herdFromJson(jsonDecode(utf8.decode(_unzip(content))) as _Json);
  } on FormatException {
    throw const HerdFileException(HerdFileError.damaged);
  } on TypeError {
    throw const HerdFileException(HerdFileError.damaged);
  }
}

/// Descompacta com limite: um arquivo pequeno pode expandir sem fim.
Uint8List _unzip(List<int> content) {
  final output = BytesBuilder(copy: false);
  final input = gzip.decoder.startChunkedConversion(
    _LimitedSink(output, _maxContentBytes),
  );
  const chunk = 64 * 1024;
  for (var start = 0; start < content.length; start += chunk) {
    input.add(content.sublist(start, min(start + chunk, content.length)));
  }
  input.close();
  return output.takeBytes();
}

class _LimitedSink implements Sink<List<int>> {
  _LimitedSink(this._output, this._limit);

  final BytesBuilder _output;
  final int _limit;

  @override
  void add(List<int> data) {
    if (_output.length + data.length > _limit) {
      throw const FormatException('Conteúdo acima do limite.');
    }
    _output.add(data);
  }

  @override
  void close() {}
}

typedef _Json = Map<String, dynamic>;

_Json _herdToJson(HerdSnapshot herd, DateTime exportedAt) => {
  'exported_at': exportedAt.toUtc().toIso8601String(),
  'farm': {
    'id': herd.farm.id,
    'name': herd.farm.name,
    'description': herd.farm.description,
    // Desde a 1.4.0; as versões anteriores ignoram.
    'created_by': switch (herd.farm.createdBy) {
      null => null,
      final author => {'id': author.id, 'name': author.name},
    },
  },
  'scope': switch (herd.scope) {
    null => null,
    final scope => {
      'from': scope.from?.let(_dateOnly),
      'to': scope.to?.let(_dateOnly),
      'animal_ids': scope.animalIds?.toList(),
    },
  },
  'known': {
    for (final replica in herd.known.replicas)
      replica: {
        'max': herd.known.maxOf(replica),
        'extra': herd.known.extraOf(replica).toList(),
      },
  },
  'animals': [
    for (final animal in herd.animals)
      {
        'id': animal.id,
        for (final field in AnimalField.values) field.key: animal.values[field],
        'stamps': {
          for (final field in AnimalField.values)
            field.key: _stampToJson(animal.stamps[field]!),
        },
      },
  ],
  'events': [
    for (final event in herd.events)
      {
        'id': event.id,
        'animal_id': event.animalId,
        'type': event.type,
        'description': event.description,
        'event_date': _localDateTime(event.eventDate),
        'created_at': event.createdAt?.let(_localDateTime),
        'author_id': event.author.id,
        'author_name': event.author.name,
        'status_from': event.statusFrom,
        'status_to': event.statusTo,
      },
  ],
  // Desde a 1.5.0; as versões anteriores ignoram (contracts/vtp-breeds.md).
  if (herd.breeds.isNotEmpty)
    'breeds': [for (final breed in herd.breeds) breed.toJson()],
};

HerdSnapshot _herdFromJson(_Json json) {
  final knownJson = json['known'] as _Json;
  final known = SeenNumbers(
    {
      for (final MapEntry(key: replica, :value) in knownJson.entries)
        _id(replica): (value as _Json)['max'] as int,
    },
    {
      for (final MapEntry(key: replica, :value) in knownJson.entries)
        replica: {...((value as _Json)['extra'] as List).cast<int>()},
    },
  );

  final animals = [
    for (final item in (json['animals'] as List).cast<_Json>())
      _animalFromJson(item, known),
  ];
  final animalIds = {for (final animal in animals) animal.id};
  final events = [
    for (final item in (json['events'] as List).cast<_Json>())
      _eventFromJson(item),
  ];
  final eventIds = {for (final event in events) event.id};
  _check(animalIds.length == animals.length, 'animal repetido');
  _check(eventIds.length == events.length, 'evento repetido');
  _check(
    events.every((event) => animalIds.contains(event.animalId)),
    'evento sem animal',
  );

  final breeds = [
    for (final item in (json['breeds'] as List? ?? const []))
      parseBreedStrict(item, idPattern: fileBreedId),
  ];
  checkUniqueBreeds(breeds);

  final farm = json['farm'] as _Json;
  final scope = json['scope'] as _Json?;
  return HerdSnapshot(
    farm: HerdFarm(
      id: _id(farm['id']),
      name: _text(farm['name']),
      description: farm['description'] as String?,
      createdBy: (farm['created_by'] as _Json?)?.let(
        (author) => Author(id: _id(author['id']), name: _text(author['name'])),
      ),
    ),
    known: known,
    animals: animals,
    events: events,
    breeds: breeds,
    exportedAt: DateTime.parse(json['exported_at'] as String),
    scope: scope == null
        ? null
        : ExportScope(
            from: (scope['from'] as String?)?.let(DateTime.parse),
            to: (scope['to'] as String?)?.let(DateTime.parse),
            animalIds: (scope['animal_ids'] as List?)?.cast<String>().toSet(),
          ),
  );
}

_Json _stampToJson(FieldStamp stamp) => {
  'r': stamp.replica,
  'n': stamp.number,
  'at': stamp.at,
  'by_id': stamp.by.id,
  'by_name': stamp.by.name,
  if (stamp.resolvedAt != null) 'resolved_at': stamp.resolvedAt,
};

HerdAnimal _animalFromJson(_Json json, SeenNumbers known) {
  final stamps = json['stamps'] as _Json;
  final animal = HerdAnimal(
    id: _id(json['id']),
    values: {
      for (final field in AnimalField.values) field: json[field.key] as String?,
    },
    stamps: {
      for (final field in AnimalField.values)
        field: (stamps[field.key] as _Json).let(
          (stamp) => FieldStamp(
            replica: _id(stamp['r']),
            number: stamp['n'] as int,
            at: stamp['at'] as int?,
            by: Author(
              id: _id(stamp['by_id']),
              name: stamp['by_name'] as String,
            ),
            resolvedAt: stamp['resolved_at'] as int?,
          ),
        ),
    },
  );
  _text(animal.values[AnimalField.name]);
  _text(animal.values[AnimalField.status]);
  _id(animal.values[AnimalField.breedId]);
  _check(animal.values[AnimalField.description] != null, 'sem descrição');
  final birthDate = animal.values[AnimalField.birthDate]!;
  _check(_dateOnly(DateTime.parse(birthDate)) == birthDate, 'nascimento');
  _check(
    animal.stamps.values.every(
      (stamp) => stamp.number >= 0 && known.sees(stamp),
    ),
    'carimbo desconhecido',
  );
  return animal;
}

HerdEvent _eventFromJson(_Json json) {
  final event = HerdEvent(
    id: _id(json['id']),
    animalId: _id(json['animal_id']),
    type: _text(json['type']),
    description: json['description'] as String,
    eventDate: DateTime.parse(json['event_date'] as String),
    createdAt: (json['created_at'] as String?)?.let(DateTime.parse),
    author: Author(
      id: _id(json['author_id']),
      name: json['author_name'] as String,
    ),
    statusFrom: json['status_from'] as String?,
    statusTo: json['status_to'] as String?,
  );
  _check(
    event.type != statusEventType ||
        (event.statusFrom != null && event.statusTo != null),
    'mudança de status incompleta',
  );
  return event;
}

String _id(Object? value) {
  _check(value is String && _idPattern.hasMatch(value), 'id inválido');
  return value! as String;
}

String _text(Object? value) {
  _check(value is String && value.trim().isNotEmpty, 'texto ausente');
  return value! as String;
}

void _check(bool condition, String problem) {
  if (!condition) {
    throw FormatException(problem);
  }
}

String _dateOnly(DateTime value) =>
    value.toIso8601String().substring(0, 'aaaa-mm-dd'.length);

/// Sem fuso: o dia do evento não muda em outro estado (research D10).
String _localDateTime(DateTime value) {
  final local = value.toLocal();
  return DateTime.utc(
    local.year,
    local.month,
    local.day,
    local.hour,
    local.minute,
    local.second,
    local.millisecond,
    local.microsecond,
  ).toIso8601String().replaceFirst('Z', '');
}
