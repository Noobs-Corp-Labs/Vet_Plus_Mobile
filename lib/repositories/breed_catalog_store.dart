import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/breed.dart';
import '../models/breed_catalog.dart';
import 'firestore_local_document_verifier.dart';
import 'firestore_record_codec.dart';

/// Onde as raças do aparelho ficam guardadas.
abstract interface class BreedStorage {
  /// A maior versão de lista já aplicada (0 se nenhuma).
  Future<int> listVersion();

  /// Todas as raças do aparelho, inclusive as que não são mais oferecidas.
  Future<List<Breed>> breeds();

  /// Grava [writes] e [listVersion] numa operação só.
  Future<void> save(List<Breed> writes, int listVersion);
}

/// Aplica uma lista de raças (a do APK ou a baixada) ao aparelho, pela regra
/// única de versão: raça nova ou de versão maior entra; a que a lista deixou
/// de trazer deixa de ser oferecida (spec 013, research D2).
class BreedCatalogStore {
  const BreedCatalogStore(this._storage);

  final BreedStorage _storage;

  /// Devolve `true` se a lista foi aplicada, `false` se não era mais nova que a
  /// já aplicada.
  Future<bool> apply(BreedCatalog catalog) async {
    if (catalog.version <= await _storage.listVersion()) return false;
    final result = BreedMerge.apply(
      await _storage.breeds(),
      catalog.breeds,
      source: BreedSource.list,
      retireMissing: true,
    );
    await _storage.save(result.writes, catalog.version);
    return true;
  }
}

class FirestoreBreedStorage implements BreedStorage {
  FirestoreBreedStorage(this._firestore);

  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> get _marker =>
      _firestore.collection('_metadata').doc('reference_data');

  @override
  Future<int> listVersion() async {
    final snapshot = await _marker.get(const GetOptions(source: Source.cache));
    return snapshot.data()?['breed_list_version'] as int? ?? 0;
  }

  @override
  Future<List<Breed>> breeds() async {
    final snapshot = await _firestore
        .collection('breeds')
        .get(const GetOptions(source: Source.cache));
    return [
      for (final document in snapshot.docs)
        FirestoreRecordCodec.breedFromDocument(document.id, document.data()),
    ];
  }

  @override
  Future<void> save(List<Breed> writes, int listVersion) async {
    final batch = _firestore.batch();
    for (final breed in writes) {
      batch.set(
        _firestore.collection('breeds').doc(breed.id),
        FirestoreRecordCodec.breedData(breed),
      );
    }
    batch.set(_marker, {
      'breed_list_version': listVersion,
    }, SetOptions(merge: true));
    // Com a rede desligada o futuro do lote nunca completa: confere pelo
    // snapshot local.
    await confirmLocalWrite(
      write: batch.commit(),
      reference: _marker,
      description: 'breed list $listVersion',
      isApplied: (data) => data['breed_list_version'] == listVersion,
    );
  }
}
