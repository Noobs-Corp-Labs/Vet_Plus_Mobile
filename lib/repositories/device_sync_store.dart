import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/herd.dart';
import '../services/local_store_exception.dart';
import 'herd_record_codec.dart';

/// Acesso a `sync/device`, dividido entre o repositório que grava animais e
/// eventos e o que junta rebanhos.
class DeviceSyncStore {
  DeviceSyncStore(this._firestore);

  static const _document = 'device';
  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> get reference =>
      _firestore.collection('sync').doc(_document);

  String newId() => reference.parent.doc().id;

  /// Estado atual; na primeira vez, um estado novo, ainda não gravado.
  Future<DeviceSync> read() async {
    // Consulta em vez de `get()`: em cache, ler um documento inexistente lança
    // `unavailable`.
    final QuerySnapshot<Map<String, dynamic>> snapshot;
    try {
      snapshot = await reference.parent
          .where(FieldPath.documentId, isEqualTo: _document)
          .limit(1)
          .get(const GetOptions(source: Source.cache));
    } on FirebaseException catch (error) {
      throw LocalStoreException(
        'Não foi possível ler o estado do rebanho: '
        '${error.message ?? error.code}',
      );
    }
    return snapshot.docs.isEmpty
        ? DeviceSync.first(newId())
        : HerdRecordCodec.deviceFromDocument(snapshot.docs.first.data());
  }

  /// Registra em [batch] os números de [stamps] e encerra o desfazer.
  void addChange(
    WriteBatch batch,
    DeviceSync device, [
    Iterable<FieldStamp> stamps = const [],
  ]) => write(batch, device, {
    'known': HerdRecordCodec.knownData(device.known.withStamps(stamps)),
    'undo': FieldValue.delete(),
  });

  void write(WriteBatch batch, DeviceSync device, Map<String, Object?> data) =>
      batch.set(
        reference,
        {'r': device.replica, 'first_r': device.firstReplica, ...data},
        // Só os campos informados, cada um por inteiro: um `merge` comum
        // manteria chaves antigas dentro de `known`.
        SetOptions(mergeFields: ['r', 'first_r', ...data.keys]),
      );
}
