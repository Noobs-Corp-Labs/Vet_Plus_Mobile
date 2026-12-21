import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vet_plus/models/animal.dart';
import 'package:vet_plus/models/event.dart';
import 'package:vet_plus/models/herd.dart';
import 'package:vet_plus/repositories/firestore_record_codec.dart';
import 'package:vet_plus/repositories/herd_record_codec.dart';

import 'support/herd_samples.dart';

void main() {
  final sync = FarmSync.first('r1');
  final birth = DateTime(2021, 3, 14);
  final form = AnimalCreate(
    breedId: 'holandesa',
    name: 'Estrela',
    birthDate: birth,
  );

  test('animal gravado pela 1.0.0 é lido sem migração', () {
    final animal = HerdRecordCodec.animalFromDocument(
      'x',
      {...FirestoreRecordCodec.animalData(form), 'farm_id': 'f'},
      sync: sync,
      owner: ana,
    );
    expect(animal.values, HerdRecordCodec.valuesOf(form));
    expect(animal.values[AnimalField.birthDate], '2021-03-14');
    expect(animal.values[AnimalField.status], 'Disponivel');
    expect(animal.earTag, isNull);
    for (final stamp in animal.stamps.values) {
      expect((stamp.replica, stamp.number, stamp.at), ('r1', 0, null));
      expect(stamp.by, ana);
      expect(sync.known.sees(stamp), isTrue);
    }
  });

  test('evento gravado pela 1.0.0 é da pessoa do aparelho', () {
    final data = FirestoreRecordCodec.eventData(
      EventCreate(animalId: 'x', description: 'ok', createdAt: birth),
      birth,
    );
    expect(
      HerdRecordCodec.eventFromDocument('e', data, owner: ana).author,
      ana,
    );
    expect(
      FirestoreRecordCodec.eventFromDocument('e', data, owner: ana).author,
      ana,
    );
  });

  test('cada campo mudado recebe o próprio número', () {
    final stamps = sync.stamp(
      [AnimalField.name, AnimalField.status],
      bia,
      birth,
    );
    expect(stamps[AnimalField.name]!.number, 1);
    expect(stamps[AnimalField.status]!.number, 2);
    expect(sync.known.withStamps(stamps.values).maxOf('r1'), 2);
  });

  test('ida e volta de animal e evento com autoria', () {
    final source = FakeDevice('ra', bia)
      ..create('x', birth, earTag: 'BR-1')
      ..edit('x', AnimalField.earTag, null, birth);
    final data = HerdRecordCodec.animalData(source.animals['x']!, 'f');
    expect(data.containsKey('ear_tag'), isFalse);
    expect(data['farm_id'], 'f');
    final animal = HerdRecordCodec.animalFromDocument(
      'x',
      data,
      sync: sync,
      owner: ana,
    );
    expect(animal.values, source.valuesOf('x'));
    expect(animal.stamps[AnimalField.earTag]!.number, 6);
    expect(animal.stamps[AnimalField.earTag]!.by, bia);

    final event = HerdRecordCodec.eventFromDocument(
      'e',
      HerdRecordCodec.eventData(
        HerdEvent(
          id: 'e',
          animalId: 'x',
          type: statusEventType,
          description: '',
          eventDate: birth,
          createdAt: birth,
          author: bia,
          statusFrom: 'Disponivel',
          statusTo: 'Gravida',
        ),
        'f',
      ),
      owner: ana,
    );
    expect(event.type, statusEventType);
    expect((event.statusFrom, event.statusTo), ('Disponivel', 'Gravida'));
    expect(event.author, bia);
    expect((event.eventDate, event.createdAt), (birth, birth));
  });

  test('estado da cópia de uma fazenda', () {
    final known = SeenNumbers(
      {'r1': 4},
      {
        'r2': {3},
      },
    );
    final state = HerdRecordCodec.farmSyncFromDocument({
      'r': 'r1',
      'first_r': 'r0',
      'known': HerdRecordCodec.knownData(known),
    });
    expect((state.replica, state.firstReplica), ('r1', 'r0'));
    expect(state.known.maxOf('r1'), 4);
    expect(state.known.maxOf('r2'), -1);
    expect(state.known.extraOf('r2'), {3});
    expect(state.lastExportAt, isNull);
  });

  test('a importação a desfazer diz de qual fazenda é', () {
    final undo = {'import_id': 'i', 'imported_at': Timestamp.fromDate(birth)};
    final read = HerdRecordCodec.undoFromDevice({
      'undo': {...undo, 'farm_id': 'f'},
    })!;
    expect((read.importId, read.importedAt, read.farmId), ('i', birth, 'f'));
    expect(HerdRecordCodec.undoFromDevice({'undo': undo}), isNull);
    expect(HerdRecordCodec.undoFromDevice(null), isNull);
  });
}
