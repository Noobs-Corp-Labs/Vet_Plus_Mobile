import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/herd.dart';
import '../models/merge_plan.dart';
import '../services/herd_file_codec.dart';
import '../services/herd_merge.dart';
import '../services/local_store_exception.dart';
import '../utils/farm_names.dart';
import 'farm_sync_store.dart';
import 'firestore_local_document_verifier.dart';
import 'firestore_record_codec.dart';
import 'herd_record_codec.dart';
import 'herd_repository.dart';

typedef _Document = QueryDocumentSnapshot<Map<String, dynamic>>;

class FirestoreHerdRepository implements HerdRepository {
  FirestoreHerdRepository(this._firestore) : _sync = FarmSyncStore(_firestore);

  static const _cache = GetOptions(source: Source.cache);

  /// Um rebanho grande leva dezenas de segundos para ser gravado (research D3).
  static const _batchTimeout = Duration(minutes: 5);
  static const _undoSummary = 'summary';

  final FirebaseFirestore _firestore;
  final FarmSyncStore _sync;

  CollectionReference<Map<String, dynamic>> get _farms =>
      _firestore.collection('farms');
  CollectionReference<Map<String, dynamic>> get _animals =>
      _firestore.collection('animals');
  CollectionReference<Map<String, dynamic>> get _events =>
      _firestore.collection('events');
  CollectionReference<Map<String, dynamic>> get _undo =>
      _firestore.collection('import_undo');

  @override
  Future<HerdSnapshot?> readSnapshot(String farmId) => _guard(() async {
    final owner = await _readOwner();
    final farm = await _readFarm(farmId);
    if (farm == null) {
      return null;
    }
    final sync = await _sync.read(farmId);
    final animals = [
      for (final document in await _readOfFarm(_animals, farm.id))
        HerdRecordCodec.animalFromDocument(
          document.id,
          document.data(),
          sync: sync,
          owner: owner,
        ),
    ];
    final animalIds = {for (final animal in animals) animal.id};
    final usedBreeds = {
      for (final animal in animals) animal.values[AnimalField.breedId],
    };
    return HerdSnapshot(
      farm: HerdFarm(
        id: farm.id,
        name: farm.data()['name'] as String,
        description: farm.data()['description'] as String?,
        createdBy: FirestoreRecordCodec.createdByFromData(farm.data()),
      ),
      // Toda mudança que está aqui já foi vista, mesmo depois de desfazer uma
      // importação.
      known: sync.known.withStamps(
        animals.expand((animal) => animal.stamps.values),
      ),
      animals: animals,
      breeds: [
        for (final document
            in (await _firestore.collection('breeds').get(_cache)).docs)
          if (usedBreeds.contains(document.id))
            FirestoreRecordCodec.breedFromDocument(
              document.id,
              document.data(),
            ),
      ],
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
  Future<List<FarmOverview>> listOverviews() => _guard(() async {
    final owner = await _readOwner();
    final documents = await _farms
        .where('owner_profile_id', isEqualTo: owner.id)
        .get(_cache);
    final counts = <Object?, int>{};
    for (final animal in (await _animals.get(_cache)).docs) {
      counts.update(animal.data()['farm_id'], (n) => n + 1, ifAbsent: () => 1);
    }
    return [
      for (final farm in sortedFarms([
        for (final document in documents.docs)
          FirestoreRecordCodec.farmFromDocument(document.id, document.data()),
      ]))
        FarmOverview(
          farm: farm,
          animalCount: counts[farm.id] ?? 0,
          lastExportAt: (await _sync.read(farm.id)).lastExportAt,
        ),
    ];
  });

  @override
  Future<UndoableImport?> readUndoable() => _guard(() async {
    final undo = await _sync.readUndo();
    if (undo == null) {
      return null;
    }
    final summary = (await _readUndoDocuments(undo))[_undoSummary];
    return UndoableImport(
      farmId: undo.farmId,
      importedAt: undo.importedAt,
      addedFarm: summary?['created_farm_id'] != null,
    );
  });

  @override
  Future<void> markExported(String farmId, DateTime at) => _guard(() async {
    final batch = _firestore.batch();
    final sync = await _sync.read(farmId);
    final value = Timestamp.fromDate(at);
    _sync.write(batch, farmId, sync, {
      'known': HerdRecordCodec.knownData(sync.known),
      'last_export_at': value,
    });
    await _commit(
      batch,
      _sync.reference(farmId),
      'export date',
      (data) => data['last_export_at'] == value,
    );
  });

  @override
  Future<void> applyImport(
    MergePlan plan,
    ConflictChoices choices,
  ) => _guard(() async {
    final farmId = plan.file.farm.id;
    final addsFarm = plan.target == MergeTarget.newFarm;
    final owner = await _readOwner();
    await _refuseRecordsOfOtherFarms(plan);
    // Cópia nova a cada entrada da fazenda no aparelho: ela pode já ter estado
    // aqui, e os números daquela vez não podem ser reutilizados.
    final sync = addsFarm
        ? FarmSync.first(_sync.newId())
        : await _sync.read(farmId);
    final now = DateTime.now();
    final result = resolveMerge(
      plan,
      choices: choices,
      replica: sync.replica,
      now: now,
    );
    final importId = _sync.newId();
    final batch = _firestore.batch();

    if (plan.hasNews) {
      await _saveUndo(batch, importId, sync, result);
    }
    final farm = plan.file.farm;
    if (addsFarm) {
      batch.set(_farms.doc(farmId), {
        'name': farm.name,
        'description': farm.description,
        'owner_profile_id': owner.id,
        ...FirestoreRecordCodec.createdByData(farm.createdBy),
        'created_at': Timestamp.fromDate(now),
        'updated_at': Timestamp.fromDate(now),
      });
    } else if (farm.createdBy != null && plan.local?.farm.createdBy == null) {
      batch.update(
        _farms.doc(farmId),
        FirestoreRecordCodec.createdByData(farm.createdBy),
      );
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
    // Raças são dados de referência: o desfazer não as retira.
    for (final breed in plan.breedChanges.writes) {
      batch.set(
        _firestore.collection('breeds').doc(breed.id),
        FirestoreRecordCodec.breedData(breed),
      );
    }
    _sync
      ..write(batch, farmId, sync, {
        'known': HerdRecordCodec.knownData(sync.known.union(result.known)),
      })
      ..writeDevice(batch, {
        'last_import_id': importId,
        if (plan.hasNews)
          'undo': {
            'import_id': importId,
            'imported_at': Timestamp.fromDate(now),
            'farm_id': farmId,
          },
      });
    await _commit(
      batch,
      _sync.deviceReference,
      'herd import',
      (data) => data['last_import_id'] == importId,
    );
  });

  /// Os registros são gravados pelo id que vem no arquivo: sem isto, um arquivo
  /// alterado trocaria animais de outra fazenda (research D5 da spec 012).
  Future<void> _refuseRecordsOfOtherFarms(MergePlan plan) async {
    final farmId = plan.file.farm.id;
    if ((await _farms.get(_cache)).docs.every((farm) => farm.id == farmId)) {
      return;
    }
    for (final (collection, ids) in [
      (_animals, {for (final animal in plan.newAnimals) animal.id}),
      (_events, {for (final event in plan.newEvents) event.id}),
    ]) {
      if (ids.isEmpty) continue;
      final documents = (await collection.get(_cache)).docs;
      if (documents.any(
        (document) =>
            ids.contains(document.id) && document.data()['farm_id'] != farmId,
      )) {
        throw const HerdFileException(HerdFileError.damaged);
      }
    }
  }

  @override
  Future<void> undoLastImport() => _guard(() async {
    final undo = await _sync.readUndo();
    final documents = undo == null
        ? <String, Map<String, dynamic>>{}
        : await _readUndoDocuments(undo);
    final summary = documents.remove(_undoSummary);
    if (undo == null || summary == null) {
      throw const LocalStoreException(
        'A última importação não pode mais ser desfeita.',
      );
    }
    final farmId = undo.farmId;
    final sync = await _sync.read(farmId);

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
    // Cópia nova: os números usados na importação podem já ter saído em um
    // arquivo e não podem ser reutilizados.
    void restoreSync(String id) => _sync.write(
      batch,
      id,
      FarmSync(
        replica: _sync.newId(),
        firstReplica: sync.firstReplica,
        known: sync.known,
      ),
      {'known': summary['previous_known']},
    );
    if (summary['created_farm_id'] case final String id) {
      batch
        ..delete(_farms.doc(id))
        ..delete(_sync.reference(id));
    } else {
      restoreSync(farmId);
    }
    // Só nas importações feitas até a 1.3.0.
    if (summary['replaced_farm'] case {
      'id': final String id,
      'data': final Map<Object?, Object?> data,
    }) {
      batch.set(_farms.doc(id), Map<String, dynamic>.from(data));
      restoreSync(id);
    }
    _sync.endUndo(batch);
    await _commit(
      batch,
      _sync.deviceReference,
      'import undo',
      (data) => !data.containsKey('undo'),
    );
  });

  @override
  Future<void> removeFarm(String farmId) => _guard(() async {
    final batch = _firestore.batch();
    for (final document in [
      ...await _readOfFarm(_animals, farmId),
      ...await _readOfFarm(_events, farmId),
      // Pode guardar animais desta fazenda, e o desfazer deixa de valer.
      ...(await _undo.get(_cache)).docs,
    ]) {
      batch.delete(document.reference);
    }
    batch
      ..delete(_sync.reference(farmId))
      ..delete(_farms.doc(farmId));
    _sync.endUndo(batch);
    await confirmLocalDelete(
      write: batch.commit(),
      reference: _farms.doc(farmId),
      description: 'farm removal',
      timeout: _batchTimeout,
    );
  });

  Future<Map<String, Map<String, dynamic>>> _readUndoDocuments(
    ImportUndo undo,
  ) async => {
    for (final document in (await _undo.get(_cache)).docs)
      if (document.data()['import_id'] == undo.importId)
        document.id: document.data(),
  };

  /// Guarda em `import_undo` o necessário para voltar ao estado atual.
  Future<void> _saveUndo(
    WriteBatch batch,
    String importId,
    FarmSync sync,
    HerdImport result,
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
    batch.set(_undo.doc(_undoSummary), {
      'import_id': importId,
      'created_animal_ids': [for (final animal in plan.newAnimals) animal.id],
      'created_event_ids': [for (final event in plan.newEvents) event.id],
      'previous_known': HerdRecordCodec.knownData(sync.known),
      if (plan.target == MergeTarget.newFarm)
        'created_farm_id': plan.file.farm.id,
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

  Future<_Document?> _readFarm(String farmId) async {
    final farms = await _farms
        .where(FieldPath.documentId, isEqualTo: farmId)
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
    DocumentReference<Map<String, dynamic>> reference,
    String description,
    bool Function(Map<String, dynamic> data) isApplied,
  ) => confirmLocalWrite(
    write: batch.commit(),
    reference: reference,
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
