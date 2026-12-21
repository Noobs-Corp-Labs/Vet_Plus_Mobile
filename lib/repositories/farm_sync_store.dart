import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/herd.dart';
import '../services/local_store_exception.dart';
import 'herd_record_codec.dart';

/// Acesso ao controle de cada fazenda (`farm_sync`) e ao da última importação
/// do aparelho (`sync/device`), dividido entre o repositório que grava animais
/// e eventos e o que junta rebanhos.
///
/// Campos em `data-model.md` da spec 012.
class FarmSyncStore {
  FarmSyncStore(this._firestore);

  static const _device = 'device';
  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _farms =>
      _firestore.collection('farm_sync');

  DocumentReference<Map<String, dynamic>> get deviceReference =>
      _firestore.collection('sync').doc(_device);

  DocumentReference<Map<String, dynamic>> reference(String farmId) =>
      _farms.doc(farmId);

  String newId() => _farms.doc().id;

  /// Estado da fazenda, ou o inicial, se nada foi gravado nela ainda.
  ///
  /// O inicial usa o id da fazenda como cópia: só o aparelho que a cadastrou
  /// chega aqui sem documento, e ler de novo precisa dar o mesmo resultado.
  Future<FarmSync> read(String farmId) async {
    final data = await _find(_farms, farmId);
    return data == null
        ? FarmSync.first(farmId)
        : HerdRecordCodec.farmSyncFromDocument(data);
  }

  Future<Map<String, dynamic>?> readDevice() =>
      _find(deviceReference.parent, _device);

  Future<ImportUndo?> readUndo() async =>
      HerdRecordCodec.undoFromDevice(await readDevice());

  /// Registra em [batch] os números de [stamps] e encerra o desfazer.
  void addChange(
    WriteBatch batch,
    String farmId,
    FarmSync sync, [
    Iterable<FieldStamp> stamps = const [],
  ]) {
    write(batch, farmId, sync, {
      'known': HerdRecordCodec.knownData(sync.known.withStamps(stamps)),
    });
    endUndo(batch);
  }

  void write(
    WriteBatch batch,
    String farmId,
    FarmSync sync,
    Map<String, Object?> data,
  ) => batch.set(
    reference(farmId),
    {'r': sync.replica, 'first_r': sync.firstReplica, ...data},
    // Só os campos informados, cada um por inteiro: um `merge` comum manteria
    // chaves antigas dentro de `known`.
    SetOptions(mergeFields: ['r', 'first_r', ...data.keys]),
  );

  void writeDevice(WriteBatch batch, Map<String, Object?> data) => batch.set(
    deviceReference,
    data,
    SetOptions(mergeFields: data.keys.toList()),
  );

  void endUndo(WriteBatch batch) =>
      writeDevice(batch, {'undo': FieldValue.delete()});

  /// Consulta em vez de `get()`: em cache, ler um documento inexistente lança
  /// `unavailable`.
  Future<Map<String, dynamic>?> _find(
    CollectionReference<Map<String, dynamic>> collection,
    String id,
  ) async {
    try {
      final snapshot = await collection
          .where(FieldPath.documentId, isEqualTo: id)
          .limit(1)
          .get(const GetOptions(source: Source.cache));
      return snapshot.docs.firstOrNull?.data();
    } on FirebaseException catch (error) {
      throw LocalStoreException(
        'Não foi possível ler o estado do rebanho: '
        '${error.message ?? error.code}',
      );
    }
  }
}
