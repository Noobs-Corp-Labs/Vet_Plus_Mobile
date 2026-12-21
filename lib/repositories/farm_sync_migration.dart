import 'package:cloud_firestore/cloud_firestore.dart';

import '../services/local_store_exception.dart';
import 'farm_sync_store.dart';
import 'firestore_local_document_verifier.dart';

/// Passa para a fazenda o controle que, até a 1.3.0, era do aparelho.
///
/// Um lote só: se o app fechar no meio, a próxima abertura recomeça. Depois de
/// feita, não muda mais nada. Regras em `data-model.md` da spec 012.
Future<void> migrateDeviceSyncToFarm(FirebaseFirestore firestore) async {
  final store = FarmSyncStore(firestore);
  final device = await store.readDevice();
  if (device == null || !device.containsKey('r')) {
    return;
  }

  final batch = firestore.batch();
  final undo = device['undo'];
  final farm = await _only(firestore.collection('farms'));
  if (farm != null) {
    batch.set(store.reference(farm.id), {
      for (final field in _movedFields) field: ?device[field],
    });
    // Quem nunca importou só pode ter criado a própria fazenda.
    final owner = await _only(firestore.collection('profiles'));
    if (owner != null && !device.containsKey('last_import_id')) {
      batch.update(farm.reference, {
        'created_by_id': owner.id,
        'created_by_name': owner.data()['name'],
      });
    }
  }
  store.writeDevice(batch, {
    for (final field in _movedFields) field: FieldValue.delete(),
    if (undo is Map && farm != null) 'undo': {...undo, 'farm_id': farm.id},
  });
  await confirmLocalWrite(
    write: batch.commit(),
    reference: store.deviceReference,
    description: 'farm sync migration',
    isApplied: (data) => !data.containsKey('r'),
  );
}

const _movedFields = ['r', 'first_r', 'known', 'last_export_at'];

Future<QueryDocumentSnapshot<Map<String, dynamic>>?> _only(
  CollectionReference<Map<String, dynamic>> collection,
) async {
  try {
    final snapshot = await collection
        .limit(1)
        .get(const GetOptions(source: Source.cache));
    return snapshot.docs.firstOrNull;
  } on FirebaseException catch (error) {
    throw LocalStoreException(
      'Não foi possível ler a fazenda: ${error.message ?? error.code}',
    );
  }
}
