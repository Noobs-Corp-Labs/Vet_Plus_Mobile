import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:vet_plus/models/animal.dart';
import 'package:vet_plus/models/herd.dart';
import 'package:vet_plus/models/merge_plan.dart';
import 'package:vet_plus/repositories/farm_sync_migration.dart';
import 'package:vet_plus/repositories/firestore_herd_repository.dart';
import 'package:vet_plus/repositories/firestore_local_document_verifier.dart';
import 'package:vet_plus/repositories/firestore_vet_plus_repository.dart';
import 'package:vet_plus/repositories/herd_record_codec.dart';
import 'package:vet_plus/services/herd_file_codec.dart';
import 'package:vet_plus/services/herd_merge.dart';

import '../test/support/herd_samples.dart';
import 'support/app_robot.dart';

/// A gravação de várias fazendas no Firestore do aparelho, que os testes de
/// `test/` não alcançam.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('migra a 1.3.0 e mantém cada fazenda isolada', (tester) async {
    await startCleanApp(tester);
    final firestore = FirebaseFirestore.instance;
    final herds = FirestoreHerdRepository(firestore);
    final records = FirestoreVetPlusRepository(firestore);

    Future<Map<String, Map<String, dynamic>>> read(String collection) async => {
      for (final document
          in (await firestore
                  .collection(collection)
                  .get(const GetOptions(source: Source.cache)))
              .docs)
        document.id: document.data(),
    };

    // Tudo o que pertence a uma fazenda, para comparar antes e depois.
    Future<Object> recordsOf(String farmId) async => [
      (await read('farms'))[farmId],
      (await read('farm_sync'))[farmId],
      for (final collection in ['animals', 'events'])
        {
          for (final MapEntry(:key, :value) in (await read(collection)).entries)
            if (value['farm_id'] == farmId) key: value,
        },
    ];

    Future<MergePlan> import(HerdSnapshot file) async {
      final plan = mergeHerds(
        local: await herds.readSnapshot(file.farm.id),
        file: file,
      );
      await herds.applyImport(plan, const {});
      return plan;
    }

    Future<void> checkMigration() async {
      // Como a 1.3.0 deixava o aparelho depois de uma importação.
      final device = FakeDevice('ra', bia)
        ..create('estrela', DateTime(2026, 12, 1))
        ..create('lua', DateTime(2026, 12, 2));
      final before = SeenNumbers(const {'ra': 5, 'meu': 0});
      final importedAt = Timestamp.fromDate(DateTime(2026, 12, 3));
      final batch = firestore.batch()
        ..set(firestore.doc('profiles/p1'), {
          'email': 'ana@example.com',
          'name': 'Ana',
          'is_active': true,
          'is_admin': false,
        })
        ..set(firestore.doc('farms/${farm.id}'), {
          'name': farm.name,
          'description': null,
          'owner_profile_id': 'p1',
        })
        ..set(firestore.doc('sync/device'), {
          'r': 'meu',
          'first_r': 'meu',
          'known': HerdRecordCodec.knownData(
            SeenNumbers(const {'ra': 11, 'meu': 0}),
          ),
          'last_export_at': importedAt,
          'last_import_id': 'i1',
          'undo': {'import_id': 'i1', 'imported_at': importedAt},
        })
        ..set(firestore.doc('import_undo/summary'), {
          'import_id': 'i1',
          'created_animal_ids': ['lua'],
          'created_event_ids': <String>[],
          'previous_known': HerdRecordCodec.knownData(before),
        });
      for (final animal in device.animals.values) {
        batch.set(
          firestore.doc('animals/${animal.id}'),
          HerdRecordCodec.animalData(animal, farm.id),
        );
      }
      await confirmLocalWrite(
        write: batch.commit(),
        reference: firestore.doc('sync/device'),
        description: '1.3.0 data',
      );

      final animals = await read('animals');
      await migrateDeviceSyncToFarm(firestore);
      final sync = (await read('farm_sync'))[farm.id]!;
      expect((sync['r'], sync['last_export_at']), ('meu', importedAt));
      expect(
        (await read('farms'))[farm.id]!.containsKey('created_by_id'),
        isFalse,
        reason: 'depois de importar, não dá para saber quem criou',
      );
      expect(await read('animals'), animals);

      // De novo, não muda mais nada.
      await migrateDeviceSyncToFarm(firestore);
      expect((await read('farm_sync'))[farm.id], sync);

      final undoable = (await herds.readUndoable())!;
      expect((undoable.farmId, undoable.addedFarm), (farm.id, false));
      await herds.undoLastImport();
      expect((await read('animals')).keys, ['estrela']);
      final undone = (await read('farm_sync'))[farm.id]!;
      expect(undone['r'], isNot('meu'));
      expect(undone['first_r'], 'meu');
      expect(undone['known'], HerdRecordCodec.knownData(before));
      expect(await herds.readUndoable(), isNull);
    }

    await checkMigration();

    final other = FakeDevice('rx', bia, home: outraFazenda)
      ..create('serena', DateTime(2026, 12, 5))
      ..addEvent('e1', 'serena', DateTime(2026, 12, 6));
    final untouched = await recordsOf(farm.id);

    // Acrescentar e desfazer.
    expect((await import(other.snapshot)).target, MergeTarget.newFarm);
    expect((await herds.readUndoable())!.addedFarm, isTrue);
    await herds.undoLastImport();
    expect((await read('farms')).keys, [farm.id]);
    expect((await read('farm_sync')).keys, [farm.id]);
    expect(await read('events'), isEmpty);

    // Acrescentar, mudar dos dois lados e atualizar.
    await import(other.snapshot);
    await records.updateAnimal(
      'serena',
      AnimalCreate(
        breedId: sampleValues[AnimalField.breedId]!,
        name: 'Sereia',
        birthDate: DateTime(2021, 3, 14),
        status: 'Disponivel',
        earTag: null,
      ),
    );
    expect(await herds.readUndoable(), isNull, reason: 'houve uma mudança');
    other.edit(
      'serena',
      AnimalField.description,
      'Mansa',
      DateTime(2026, 12, 7),
    );
    expect((await import(other.snapshot)).conflictCount, 0);
    final merged = (await herds.readSnapshot(outraFazenda.id))!;
    expect(merged.animals.single.values[AnimalField.name], 'Sereia');
    expect(merged.animals.single.values[AnimalField.description], 'Mansa');
    expect(merged.events.single.author, bia);
    expect(await recordsOf(farm.id), untouched);

    // Um arquivo não alcança os animais de outra fazenda.
    final forged = HerdSnapshot(
      farm: const HerdFarm(id: 'falsa', name: 'Falsa'),
      known: other.known,
      animals: other.animals.values.toList(),
      events: const [],
    );
    await expectLater(import(forged), throwsA(isA<HerdFileException>()));
    expect((await read('farms')).keys.toSet(), {farm.id, outraFazenda.id});

    // Quem registrou e quantos animais em cada fazenda.
    expect(
      (await records.authorshipsByAnimal())['serena']!.map(
        (item) => item.author,
      ),
      contains(bia),
    );
    expect(
      [
        for (final overview in await herds.listOverviews())
          (overview.farm.id, overview.animalCount),
      ],
      [(farm.id, 1), (outraFazenda.id, 1)],
    );

    // Remover não deixa nada da fazenda nem muda a outra, e ela pode voltar.
    await herds.removeFarm(outraFazenda.id);
    expect(await recordsOf(outraFazenda.id), [null, null, {}, {}]);
    expect(await read('import_undo'), isEmpty);
    expect(await recordsOf(farm.id), untouched);
    expect((await import(other.snapshot)).newAnimals, hasLength(1));
  });
}
