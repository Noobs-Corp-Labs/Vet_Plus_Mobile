import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/herd.dart';
import '../models/merge_plan.dart';
import '../services/herd_merge.dart';
import '../services/local_store_exception.dart';
import 'device_sync_store.dart';
import 'firestore_local_document_verifier.dart';
import 'herd_record_codec.dart';
import 'herd_repository.dart';

typedef _Document = QueryDocumentSnapshot<Map<String, dynamic>>;

class FirestoreHerdRepository implements HerdRepository {
  FirestoreHerdRepository(this._firestore)
    : _device = DeviceSyncStore(_firestore);

  static const _cache = GetOptions(source: Source.cache);

  /// Um rebanho grande leva dezenas de segundos para ser gravado (research D3).
  static const _batchTimeout = Duration(minutes: 5);
  static const _undoSummary = 'summary';

  final FirebaseFirestore _firestore;
  final DeviceSyncStore _device;

  CollectionReference<Map<String, dynamic>> get _farms =>
      _firestore.collection('farms');
  CollectionReference<Map<String, dynamic>> get _animals =>
      _firestore.collection('animals');
  CollectionReference<Map<String, dynamic>> get _events =>
      _firestore.collection('events');
  CollectionReference<Map<String, dynamic>> get _undo =>
      _firestore.collection('import_undo');

  @override
  Future<HerdSnapshot?> readSnapshot() => _guard(() async {
    final owner = await _readOwner();
    final farm = await _readFarm(owner);
    if (farm == null) {
      return null;
    }
    final device = await _device.read();
    final animals = [
      for (final document in await _readOfFarm(_animals, farm.id))
        HerdRecordCodec.animalFromDocument(
          document.id,
          document.data(),
          device: device,
          owner: owner,
        ),
    ];
    final animalIds = {for (final animal in animals) animal.id};
    return HerdSnapshot(
      farm: HerdFarm(
        id: farm.id,
        name: farm.data()['name'] as String,
        description: farm.data()['description'] as String?,
      ),
      // Toda mudança que está aqui já foi vista, mesmo depois de desfazer uma
      // importação.
      known: device.known.withStamps(
        animals.expand((animal) => animal.stamps.values),
      ),
      animals: animals,
      events: [
        for (final document in await _readOfFarm(_events, farm.id))
          if (animalIds.contains(document.data()['animal_id']))
            HerdRecordCodec.eventFromDocument(
              document.id,
              document.data(),
              owner: owner,
            ),
      ],
    );
  });

  @override
  Future<HerdSyncStatus> readStatus() => _guard(() async {
    final device = await _device.read();
    return HerdSyncStatus(
      lastExportAt: device.lastExportAt,
      undoableImportAt: device.undoImportedAt,
    );
  });

  @override
  Future<void> markExported(DateTime at) => _guard(() async {
    final batch = _firestore.batch();
    final device = await _device.read();
    final value = Timestamp.fromDate(at);
    _device.write(batch, device, {
      'known': HerdRecordCodec.knownData(device.known),
      'last_export_at': value,
    });
    await _commit(
      batch,
      'export date',
      (data) => data['last_export_at'] == value,
    );
  });

  @override
  Future<void> applyImport(
    MergePlan plan,
    ConflictChoices choices,
  ) => _guard(() async {
    if (plan.target == MergeTarget.otherHerd) {
      throw StateError('O arquivo é de outro rebanho.');
    }
    final device = await _device.read();
    final owner = await _readOwner();
    final currentFarm = await _readFarm(owner);
    final now = DateTime.now();
    final result = resolveMerge(
      plan,
      choices: choices,
      replica: device.replica,
      now: now,
    );
    final farmId = plan.file.farm.id;
    final importId = _device.newId();
    final batch = _firestore.batch();

    if (plan.hasNews) {
      await _saveUndo(batch, importId, device, result, currentFarm);
    }
    if (plan.target != MergeTarget.sameHerd) {
      if (currentFarm != null) {
        batch.delete(currentFarm.reference);
      }
      batch.set(_farms.doc(farmId), {
        'name': plan.file.farm.name,
        'description': plan.file.farm.description,
        'owner_profile_id': owner.id,
        'created_at': Timestamp.fromDate(now),
        'updated_at': Timestamp.fromDate(now),
      });
    }
    for (final animal in [...plan.newAnimals, ...result.updatedAnimals]) {
      batch.set(
        _animals.doc(animal.id),
        HerdRecordCodec.animalData(animal, farmId),
      );
    }
    for (final event in plan.newEvents) {
      batch.set(
        _events.doc(event.id),
        HerdRecordCodec.eventData(event, farmId),
      );
    }
    _device.write(batch, device, {
      'known': HerdRecordCodec.knownData(device.known.union(result.known)),
      'last_import_id': importId,
      if (plan.hasNews)
        'undo': {
          'import_id': importId,
          'imported_at': Timestamp.fromDate(now),
        },
    });
    await _commit(
      batch,
      'herd import',
      (data) => data['last_import_id'] == importId,
    );
  });

  @override
  Future<void> undoLastImport() => _guard(() async {
    final device = await _device.read();
    final importId = device.undoImportId;
    final documents = {
      for (final document in (await _undo.get(_cache)).docs)
        if (document.data()['import_id'] == importId)
          document.id: document.data(),
    };
    final summary = documents.remove(_undoSummary);
    if (importId == null || summary == null) {
      throw const LocalStoreException(
        'A última importação não pode mais ser desfeita.',
      );
    }

    final batch = _firestore.batch();
    for (final document in documents.values) {
      batch.set(
        _animals.doc(document['animal_id'] as String),
        Map<String, dynamic>.from(document['previous'] as Map),
      );
    }
    for (final id in (summary['created_animal_ids'] as List).cast<String>()) {
      batch.delete(_animals.doc(id));
    }
    for (final id in (summary['created_event_ids'] as List).cast<String>()) {
      batch.delete(_events.doc(id));
    }
    if (summary['created_farm_id'] case final String id) {
      batch.delete(_farms.doc(id));
    }
    if (summary['replaced_farm'] case {
      'id': final String id,
      'data': final Map<Object?, Object?> data,
    }) {
      batch.set(_farms.doc(id), Map<String, dynamic>.from(data));
    }
    // Cópia nova: os números usados na importação podem já ter saído em um
    // arquivo e não podem ser reutilizados.
    final replica = _device.newId();
    _device.write(
      batch,
      DeviceSync(
        replica: replica,
        firstReplica: device.firstReplica,
        known: device.known,
      ),
      {'known': summary['previous_known'], 'undo': FieldValue.delete()},
    );
    await _commit(batch, 'import undo', (data) => data['r'] == replica);
  });

  /// Guarda em `import_undo` o necessário para voltar ao estado atual.
  Future<void> _saveUndo(
    WriteBatch batch,
    String importId,
    DeviceSync device,
    HerdImport result,
    _Document? currentFarm,
  ) async {
    final plan = result.plan;
    for (final document in (await _undo.get(_cache)).docs) {
      batch.delete(document.reference);
    }
    final updated = {for (final animal in result.updatedAnimals) animal.id};
    if (updated.isNotEmpty) {
      for (final document in await _readOfFarm(_animals, plan.file.farm.id)) {
        if (updated.contains(document.id)) {
          batch.set(_undo.doc('animal_${document.id}'), {
            'import_id': importId,
            'animal_id': document.id,
            'previous': document.data(),
          });
        }
      }
    }
    final replacesFarm = plan.target != MergeTarget.sameHerd;
    batch.set(_undo.doc(_undoSummary), {
      'import_id': importId,
      'created_animal_ids': [for (final animal in plan.newAnimals) animal.id],
      'created_event_ids': [for (final event in plan.newEvents) event.id],
      'previous_known': HerdRecordCodec.knownData(device.known),
      if (replacesFarm) 'created_farm_id': plan.file.farm.id,
      if (replacesFarm && currentFarm != null)
        'replaced_farm': {'id': currentFarm.id, 'data': currentFarm.data()},
    });
  }

  Future<Author> _readOwner() async {
    final profiles = await _firestore
        .collection('profiles')
        .limit(1)
        .get(_cache);
    if (profiles.docs.isEmpty) {
      throw const LocalStoreException('Nenhum usuário neste dispositivo.');
    }
    final profile = profiles.docs.first;
    return Author(id: profile.id, name: profile.data()['name'] as String);
  }

  Future<_Document?> _readFarm(Author owner) async {
    final farms = await _farms
        .where('owner_profile_id', isEqualTo: owner.id)
        .limit(1)
        .get(_cache);
    return farms.docs.firstOrNull;
  }

  Future<List<_Document>> _readOfFarm(
    CollectionReference<Map<String, dynamic>> collection,
    String farmId,
  ) async =>
      (await collection.where('farm_id', isEqualTo: farmId).get(_cache)).docs;

  Future<void> _commit(
    WriteBatch batch,
    String description,
    bool Function(Map<String, dynamic> data) isApplied,
  ) => confirmLocalWrite(
    write: batch.commit(),
    reference: _device.reference,
    description: description,
    isApplied: isApplied,
    timeout: _batchTimeout,
  );

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FirebaseException catch (error) {
      throw LocalStoreException(
        'Falha ao acessar o rebanho: ${error.message ?? error.code}',
      );
    } on TypeError catch (error) {
      throw LocalStoreException('Registro inválido no rebanho: $error');
    }
  }
}
